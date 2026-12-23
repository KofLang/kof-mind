#!/usr/bin/env bash
# Manutenção e retenção do estado do Kof-Mind (e logs temporários do HEXRA).
#
# Seguro por padrão: DRY-RUN. Nada é alterado sem --apply.
# - Rotação de JSONL/logs grandes mantendo as últimas N linhas (configurável).
# - Limpeza de diretórios temporários antigos de avaliação/benchmark/testes.
# - Verificação de processos JVM do Kof-Mind (apenas relata; nunca mata).
# Nunca remove histórico sem política explícita: só trunca arquivos listados
# quando excedem KOFMIND_ROTATE_MAX_LINES; relatórios e snapshots são mantidos.
set -uo pipefail

APPLY=0
DAYS="${KOFMIND_RETENTION_DAYS:-7}"
MAX_LINES="${KOFMIND_ROTATE_MAX_LINES:-5000}"
HOME_DIR="${KOFMIND_HOME:-$HOME/.kofmind}"
TMP_ROOT="${TMPDIR:-/tmp}"
JSON=0

while [ $# -gt 0 ]; do
  case "$1" in
    --apply) APPLY=1; shift ;;
    --dry-run) APPLY=0; shift ;;
    --days) DAYS="${2:-7}"; shift 2 ;;
    --max-lines) MAX_LINES="${2:-5000}"; shift 2 ;;
    --home) HOME_DIR="${2:-}"; shift 2 ;;
    --tmp-root) TMP_ROOT="${2:-/tmp}"; shift 2 ;;
    --json) JSON=1; shift ;;
    -h|--help)
      echo "uso: maintenance.sh [--apply|--dry-run] [--days N] [--max-lines N] [--home DIR] [--tmp-root DIR] [--json]"
      exit 0 ;;
    *) echo "maintenance: argumento desconhecido: $1" >&2; exit 2 ;;
  esac
done
case "$DAYS" in ''|*[!0-9]*) echo "maintenance: --days inválido" >&2; exit 2 ;; esac
case "$MAX_LINES" in ''|*[!0-9]*) echo "maintenance: --max-lines inválido" >&2; exit 2 ;; esac

MODE="dry-run"
[ "$APPLY" -eq 1 ] && MODE="apply"
ROTATED=0
TMP_CANDIDATES=0
TMP_REMOVED=0
FREED_LINES=0
ITEMS=()

rotate_file() {
  local f="$1"
  [ -f "$f" ] || return 0
  local lines
  lines="$(wc -l < "$f" 2>/dev/null | tr -d ' ')"
  [ -n "$lines" ] || lines=0
  if [ "$lines" -le "$MAX_LINES" ]; then
    return 0
  fi
  local keep="$MAX_LINES"
  local removed=$((lines - keep))
  ROTATED=$((ROTATED + 1))
  FREED_LINES=$((FREED_LINES + removed))
  ITEMS+=("rotate $f lines=$lines->$keep (remove $removed)")
  if [ "$APPLY" -eq 1 ]; then
    local tmpf="${f}.rotate.$$"
    if tail -n "$keep" "$f" > "$tmpf" 2>/dev/null; then
      # preserva permissões e troca atomicamente no mesmo diretório
      chmod --reference="$f" "$tmpf" 2>/dev/null || true
      mv -f "$tmpf" "$f" 2>/dev/null || rm -f "$tmpf"
    else
      rm -f "$tmpf"
    fi
  fi
}

# Arquivos de estado com crescimento append-only / logs.
if [ -d "$HOME_DIR" ]; then
  rotate_file "$HOME_DIR/security/self/usage.jsonl"
  rotate_file "$HOME_DIR/security/model/history.jsonl"
  rotate_file "$HOME_DIR/security/reports/eval-history.jsonl"
  rotate_file "$HOME_DIR/security/kb/learned.jsonl"
  rotate_file "$HOME_DIR/hexra-kofmind.log"
  while IFS= read -r extra; do
    [ -n "$extra" ] || continue
    rotate_file "$extra"
  done < <(find "$HOME_DIR/security/calibration" "$HOME_DIR/security/reports" -maxdepth 2 -type f \( -name '*.jsonl' -o -name '*.log' \) 2>/dev/null | sort -u)
fi

# Diretórios temporários antigos (somente padrões conhecidos, mtime > DAYS).
if [ -d "$TMP_ROOT" ]; then
  while IFS= read -r d; do
    [ -n "$d" ] || continue
    TMP_CANDIDATES=$((TMP_CANDIDATES + 1))
    ITEMS+=("tmp-old $d")
    if [ "$APPLY" -eq 1 ]; then
      rm -rf -- "$d" 2>/dev/null && TMP_REMOVED=$((TMP_REMOVED + 1))
    fi
  done < <(find "$TMP_ROOT" -maxdepth 1 -mindepth 1 -type d -mtime +"$DAYS" \
    \( -name 'kofmind-eval-*' -o -name 'kofmind-secbench-*' -o -name 'kofmind-eval-gate-*' \
       -o -name 'kofmind-policytest-*' -o -name 'kofmind-policyroll-*' \
       -o -name 'kofmind-learnedtest-*' -o -name 'hexra-e2e.*' \) 2>/dev/null | sort)
fi

# Processos JVM do Kof-Mind (apenas relata; nunca encerra automaticamente).
ORPHANS=0
if command -v ps >/dev/null 2>&1; then
  ORPHANS="$(ps -eo args= 2>/dev/null | grep -E 'KofJvmMain.*(kofmind/http|Default\.Main --serve)|kof run .*src/kofmind/http' | grep -v grep | wc -l | tr -d ' ')"
fi

if [ "$JSON" -eq 1 ]; then
  printf '{"mode":"%s","home":"%s","tmp_root":"%s","days":%s,"max_lines":%s,"rotated":%s,"freed_lines":%s,"tmp_candidates":%s,"tmp_removed":%s,"kofmind_processes":%s}\n' \
    "$MODE" "$HOME_DIR" "$TMP_ROOT" "$DAYS" "$MAX_LINES" "$ROTATED" "$FREED_LINES" "$TMP_CANDIDATES" "$TMP_REMOVED" "$ORPHANS"
else
  echo "Kof-Mind maintenance ($MODE)"
  echo "  home=$HOME_DIR tmp_root=$TMP_ROOT days=$DAYS max_lines=$MAX_LINES"
  echo "  arquivos rotacionados=$ROTATED linhas_removidas=$FREED_LINES temporarios_antigos=$TMP_CANDIDATES removidos=$TMP_REMOVED"
  echo "  processos JVM Kof-Mind detectados=$ORPHANS (nenhum é encerrado automaticamente)"
  if [ "$APPLY" -eq 0 ]; then
    echo "  DRY-RUN: use --apply para executar as alterações acima."
  fi
  for it in "${ITEMS[@]}"; do
    echo "  - $it"
  done
fi
exit 0

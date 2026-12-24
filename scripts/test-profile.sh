#!/usr/bin/env bash
# Perfis de teste do kof-mind (Fase 7).
#
#   offline     (padrão) — só testes determinísticos, sem rede. É o gate de CI.
#   slow        — benchmarks pesados (150 perguntas, learning com oráculo), opt-in.
#   live        — testes que falam com a rede de verdade (Wikipédia/MDN, instável).
#   sandbox     — teste que compila um .kf real dentro do sandbox (opt-in).
#   all         — tudo, inclusive rede.
#
# Implementação: o runner do Kof filtra por TAG POR INCLUSÃO (--tag a,b = união).
# Cada teste declarado carrega uma tag: "unit" (offline), "network" (rede),
# "slow" (benchmark pesado) ou "sandboxcompile" (compilação real no sandbox).
# Então:
#   offline -> --tag unit        (exclui network/slow por construção)
#   live    -> --tag network
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
if [ -n "${KOF_BIN:-}" ]; then
  KOF="$KOF_BIN"
elif command -v kof >/dev/null 2>&1; then
  KOF="$(command -v kof)"
elif [ -x "$HOME/Kof4j/bin/kof" ]; then
  KOF="$HOME/Kof4j/bin/kof"
else
  echo "kof não encontrado no PATH nem em ~/Kof4j/bin/kof (defina KOF_BIN)" >&2
  exit 1
fi
PROFILE="${1:-offline}"
cd "$ROOT"

case "$PROFILE" in
  offline)
    echo "[profile] offline: rodando só a tag unit (sem rede, rápido)"
    exec "$KOF" test src --tests-only --module-root src --tag unit
    ;;
  slow)
    echo "[profile] slow: benchmarks pesados (150 perguntas, learning) — opt-in"
    exec "$KOF" test src --tests-only --module-root src --tag slow
    ;;
  network|live)
    echo "[profile] live: rodando só a tag network (rede real, pode flutuar)"
    exec "$KOF" test src --tests-only --module-root src --tag network
    ;;
  sandbox)
    echo "[profile] sandbox: compilacao real .kf dentro do sandbox (opt-in)"
    exec "$KOF" test src --tests-only --module-root src --tag sandboxcompile
    ;;
  all)
    echo "[profile] all: tudo, inclusive rede"
    exec "$KOF" test src --tests-only --module-root src
    ;;
  *)
    echo "uso: scripts/test-profile.sh [offline|slow|live|sandbox|all]" >&2
    exit 2
    ;;
esac

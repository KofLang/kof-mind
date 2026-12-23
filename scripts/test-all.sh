#!/usr/bin/env bash
# Kof-Mind + HEXRA Recon — bateria unificada de testes/regressão.
#
# Uso:
#   scripts/test-all.sh                 # tudo (inclui suíte Kof, CLI, eval, bench, Go, frontend, E2E, smoke)
#   scripts/test-all.sh --skip-e2e      # sem Playwright E2E (ex.: sem Chromium)
#   scripts/test-all.sh --quick         # sem suíte Kof completa (cobre CLI/eval/bench/Go/frontend)
#   scripts/test-all.sh --skip-smoke    # sem smoke integrado HEXRA+Kof-Mind
#
# Isola estado em diretório temporário (KOFMIND_HOME), desliga pesquisa externa
# nos testes determinísticos e nunca toca no laboratório original.
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HEXRA_DIR="${HEXRA_DIR:-$ROOT/../HEXRA TOOL}"
GO_BIN="${GO_BIN:-$(command -v go || true)}"
[ -z "$GO_BIN" ] && [ -x "$HOME/.local/go/bin/go" ] && GO_BIN="$HOME/.local/go/bin/go"
RT_BIN="${KOF_RUNTIME_BIN:-$HOME/.local/share/kof/current/bin/kof}"
[ -x "$RT_BIN" ] || RT_BIN="$(command -v kof || true)"

SKIP_E2E=0
QUICK=0
SKIP_SMOKE=0
for arg in "$@"; do
  case "$arg" in
    --skip-e2e) SKIP_E2E=1 ;;
    --quick) QUICK=1; SKIP_E2E="${SKIP_E2E:-0}" ;;
    --skip-smoke) SKIP_SMOKE=1 ;;
    -h|--help)
      sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'
      exit 0 ;;
    *) echo "test-all: argumento desconhecido: $arg" >&2; exit 2 ;;
  esac
done

TMP="$(mktemp -d "${TMPDIR:-/tmp}/kofmind-test-all.XXXXXX")"
cleanup() {
  # encerra apenas processos iniciados por este script
  for pid in ${SMOKE_LAB_PID:-} ${SMOKE_EXTRA_PID:-}; do
    kill "$pid" 2>/dev/null || true
    wait "$pid" 2>/dev/null || true
  done
  rm -rf "$TMP"
}
trap cleanup EXIT

PASS=0
FAIL=0
FAILED_NAMES=()
run_step() {
  local name="$1"; shift
  echo
  echo "==> $name"
  if "$@"; then
    PASS=$((PASS + 1))
    echo "PASS step: $name"
  else
    FAIL=$((FAIL + 1))
    FAILED_NAMES+=("$name")
    echo "FAIL step: $name"
  fi
}

BASE_ENV=(PATH="$HOME/.local/go/bin:$ROOT/bin:$PATH" KOFMIND_RESEARCH=0 KOFMIND_DIALOGOS=0 KOFMIND_CORPUS=0 KOFMIND_BOOK=0 HEXRA_KOFMIND_AUTOSTART=0)

if [ "$QUICK" -eq 0 ]; then
  run_step "Kof-Mind full test suite (450+)" bash -c '
    if ! env PATH="'"$ROOT"'/bin:$PATH" KOFMIND_RESEARCH=0 KOFMIND_DIALOGOS=0 KOFMIND_CORPUS=0 KOFMIND_BOOK=0 \
      KOFMIND_HOME="'"$TMP"'/kof-home" KOFMIND_TEST_ROOT="'"$ROOT"'" \
      "'"$ROOT"'/bin/kof" test > "'"$TMP"'/kof-test.log" 2>&1; then
      tail -30 "'"$TMP"'/kof-test.log"; exit 1
    fi
  '
fi

run_step "Kof-Mind CLI integration tests" bash -c '
  if ! env PATH="'"$ROOT"'/bin:$PATH" KOFMIND_RESEARCH=0 KOFMIND_DIALOGOS=0 KOFMIND_CORPUS=0 KOFMIND_BOOK=0 \
    "'"$ROOT"'/scripts/test-cli.sh" > "'"$TMP"'/cli-tests.log" 2>&1; then
    tail -40 "'"$TMP"'/cli-tests.log"; exit 1
  fi
'

run_step "Kof-Mind evaluation regression gates" bash -c '
  set -euo pipefail
  env PATH="'"$ROOT"'/bin:$PATH" KOFMIND_HOME="'"$TMP"'/eval-home" KOFMIND_RESEARCH=0 KOFMIND_DIALOGOS=0 KOFMIND_CORPUS=0 KOFMIND_BOOK=0 \
    "'"$ROOT"'/bin/kof" eval --json > "'"$TMP"'/eval.json"
  python3 - "'"$TMP"'/eval.json" <<"PY"
import json, sys
d = json.load(open(sys.argv[1]))
r = d["reasoning"]; kb = d["knowledge_base"]; l = d["learning"]; s = d["secret_intel"]; m = d["memory"]
assert r["cases"] >= 51 and r["f1"] >= 0.9 and r["recall"] >= 0.9, r
assert r["holdout"]["f1"] >= 0.85 and r["benign_cases"] >= 10, r
assert kb["cases"] >= 59 and kb["top1"] >= 0.9 and kb["recall_at_3"] >= 0.9, kb
assert l["after"]["f1"] > l["before"]["f1"] and l["after"]["brier"] < l["before"]["brier"], l
assert l["after"]["fpr"] < l["before"]["fpr"], l
assert l.get("lab_holdout", {}).get("after", {}).get("f1", 0) > l.get("lab_holdout", {}).get("before", {}).get("f1", 0), l.get("lab_holdout")
assert s["cases"] >= 10 and s["f1"] >= 0.9 and s["redaction_ok"] == s["redaction_checks"], s
assert m["passed"] == m["checks"], m
assert d["comparison"]["regression"] is False, d["comparison"]
cal = d["calibration"]
assert cal["leakage_free"] is True and cal["fit_cases"] == 20 and cal["fit_exact"] == 20, cal
assert cal["lab_holdout"]["cases"] == 14 and cal["lab_holdout"]["passed"] == 14, cal
assert cal["authored"]["calibrated_ece"] < cal["authored"]["raw_ece"], cal["authored"]
assert cal["lab_holdout"]["calibrated_ece"] < cal["lab_holdout"]["raw_ece"], cal["lab_holdout"]
print("eval gates OK", {"reasoning_f1": r["f1"], "kb_top1": kb["top1"], "learning_f1": l["after"]["f1"], "secret_f1": s["f1"], "cal_ece": cal["lab_holdout"]["calibrated_ece"]})
PY
'

run_step "Kof-Mind SecurityBenchmark (disposable copy)" bash -c '
  set -euo pipefail
  env PATH="'"$ROOT"'/bin:$PATH" KOFMIND_HOME="'"$TMP"'/bench-home" KOFMIND_RESEARCH=0 KOFMIND_DIALOGOS=0 KOFMIND_CORPUS=0 KOFMIND_BOOK=0 \
    timeout 240 "'"$ROOT"'/bin/kof" sec benchmark > "'"$TMP"'/benchmark.log" 2>&1
  grep -q "RESULTADO: PASS" "'"$TMP"'/benchmark.log"
  grep -q "Auto-treinamento:" "'"$TMP"'/benchmark.log"
  grep -q "Avaliacao:" "'"$TMP"'/benchmark.log"
'

run_step "State maintenance dry-run" bash -c '
  set -euo pipefail
  mkdir -p "'"$TMP"'/maint-home/security/self"
  seq 1 20 > "'"$TMP"'/maint-home/security/self/usage.jsonl"
  "'"$ROOT"'/scripts/maintenance.sh" --home "'"$TMP"'/maint-home" --max-lines 5 --tmp-root "'"$TMP"'/empty-tmp" --json > "'"$TMP"'/maint.json"
  python3 -c "import json; d=json.load(open(\"'"$TMP"'/maint.json\")); assert d[\"mode\"]==\"dry-run\" and d[\"rotated\"]==1 and d[\"freed_lines\"]==15, d"
  test "$(wc -l < "'"$TMP"'/maint-home/security/self/usage.jsonl")" -eq 20
'

if [ -d "$HEXRA_DIR" ]; then
  if [ -z "$GO_BIN" ]; then
    echo "FAIL: go toolchain não encontrado para testes HEXRA" >&2
    FAIL=$((FAIL + 1)); FAILED_NAMES+=("HEXRA go toolchain ausente")
  else
    run_step "HEXRA Go tests (./...)" bash -c '
      cd "'"$HEXRA_DIR"'" && env -u HEXRA_KOFMIND_AUTOSTART PATH="'"$(dirname "$GO_BIN")"':$PATH" "'"$GO_BIN"'" test ./... > "'"$TMP"'/hexra-go-test.log" 2>&1 || { tail -40 "'"$TMP"'/hexra-go-test.log"; exit 1; }
    '
    run_step "HEXRA Go vet (./...)" bash -c '
      cd "'"$HEXRA_DIR"'" && env -u HEXRA_KOFMIND_AUTOSTART PATH="'"$(dirname "$GO_BIN")"':$PATH" "'"$GO_BIN"'" vet ./... > "'"$TMP"'/hexra-go-vet.log" 2>&1 || { tail -40 "'"$TMP"'/hexra-go-vet.log"; exit 1; }
    '
    run_step "HEXRA frontend unit tests + typecheck + build" bash -c '
      set -euo pipefail
      cd "'"$HEXRA_DIR"'/gui/frontend"
      npm test -- --run > "'"$TMP"'/hexra-frontend-test.log" 2>&1 || { tail -40 "'"$TMP"'/hexra-frontend-test.log"; exit 1; }
      npm run typecheck > "'"$TMP"'/hexra-typecheck.log" 2>&1 || { tail -40 "'"$TMP"'/hexra-typecheck.log"; exit 1; }
      npm run build > "'"$TMP"'/hexra-build.log" 2>&1 || { tail -40 "'"$TMP"'/hexra-build.log"; exit 1; }
    '
    if [ "$SKIP_E2E" -eq 0 ]; then
      run_step "HEXRA GUI E2E (Playwright + real backend/labapp)" bash -c '
        cd "'"$HEXRA_DIR"'" && env PATH="'"$(dirname "$GO_BIN")"':$PATH" HEXRA_KOFMIND_DIR="'"$ROOT"'" HEXRA_KOFMIND_HOME="'"$TMP"'/e2e-kofmind" GO_BIN="'"$GO_BIN"'" timeout 420 ./tests/e2e/run.sh > "'"$TMP"'/hexra-e2e.log" 2>&1 || { tail -60 "'"$TMP"'/hexra-e2e.log"; exit 1; }
      '
    fi
    if [ "$SKIP_SMOKE" -eq 0 ] && [ -n "$RT_BIN" ] && [ -x "$RT_BIN" ]; then
      run_step "Integrated smoke: HEXRA recon auto-starts Kof-Mind" bash -c '
        set -euo pipefail
        SMOKE_LAB_PID=""
        trap "kill $SMOKE_LAB_PID 2>/dev/null || true; wait $SMOKE_LAB_PID 2>/dev/null || true" EXIT
        cd "'"$HEXRA_DIR"'"
        '"$GO_BIN"' build -o "'"$TMP"'/hexra" ./cmd/hexra
        '"$GO_BIN"' build -o "'"$TMP"'/labapp" ./tests/labapp
        PORT=$(python3 -c "import socket; s=socket.socket(); s.bind((\"127.0.0.1\",0)); print(s.getsockname()[1]); s.close()")
        "'"$TMP"'/labapp" --listen "127.0.0.1:${PORT}" > "'"$TMP"'/smoke-lab.log" 2>&1 &
        SMOKE_LAB_PID=$!
        for _ in $(seq 1 40); do curl -fsS "http://127.0.0.1:${PORT}/" >/dev/null 2>&1 && break; sleep 0.2; done
        mkdir -p "'"$TMP"'/smoke-home"
        env HOME="'"$TMP"'/smoke-home" PATH="'"$ROOT"'/bin:'"$(dirname "$GO_BIN")"':$PATH" HEXRA_KOFMIND_DIR="'"$ROOT"'" HEXRA_KOFMIND_HOME="'"$TMP"'/smoke-kof" \
          KOF_RUNTIME_BIN="'"$RT_BIN"'" KOFMIND_HOME="'"$TMP"'/smoke-kof-home" KOFMIND_RESEARCH=0 \
          timeout 180 "'"$TMP"'/hexra" recon -u "http://127.0.0.1:${PORT}" --allow-private --rate-limit 0 --profile normal --plain --no-color --db "'"$TMP"'/smoke.db" > "'"$TMP"'/smoke.log" 2>&1
        grep -Eiq "campaign|recon|endpoints" "'"$TMP"'/smoke.log"
        env HOME="'"$TMP"'/smoke-home" PATH="'"$ROOT"'/bin:$PATH" HEXRA_KOFMIND_DIR="'"$ROOT"'" HEXRA_KOFMIND_HOME="'"$TMP"'/smoke-kof" \
          KOF_RUNTIME_BIN="'"$RT_BIN"'" KOFMIND_HOME="'"$TMP"'/smoke-kof-home" KOFMIND_RESEARCH=0 \
          timeout 120 "'"$TMP"'/hexra" intelligence status --json --db "'"$TMP"'/smoke.db" > "'"$TMP"'/smoke-intel.json" 2>&1
        python3 -c "import json,sys; d=json.load(open(sys.argv[1])); k=d.get(\"kofmind\") or {}; assert d.get(\"active_provider\")==\"kofmind\" and k.get(\"ok\") is True, d" "'"$TMP"'/smoke-intel.json"
        printf "%s\n" "db_password = \"smokeDemoSecret123\"" > "'"$TMP"'/smoke-secret.env"
        env HOME="'"$TMP"'/smoke-home" PATH="'"$ROOT"'/bin:$PATH" HEXRA_KOFMIND_DIR="'"$ROOT"'" HEXRA_KOFMIND_HOME="'"$TMP"'/smoke-kof" \
          KOF_RUNTIME_BIN="'"$RT_BIN"'" KOFMIND_HOME="'"$TMP"'/smoke-kof-home" KOFMIND_RESEARCH=0 \
          timeout 120 "'"$TMP"'/hexra" intelligence secrets "'"$TMP"'/smoke-secret.env" --asset smoke.env --json --db "'"$TMP"'/smoke.db" > "'"$TMP"'/smoke-secrets.json" 2>&1
        python3 -c "import json,sys; raw=open(sys.argv[1]).read(); d=json.loads(raw); assert d.get(\"ok\") is True and len(d.get(\"findings\",[]))>=1 and d[\"findings\"][0].get(\"status\")==\"CANDIDATE\" and d[\"findings\"][0].get(\"validated\") is False and \"smokeDemoSecret123\" not in raw and \"banco de dados\" in d[\"findings\"][0].get(\"description\",\"\")" "'"$TMP"'/smoke-secrets.json"
        env HOME="'"$TMP"'/smoke-home" PATH="'"$ROOT"'/bin:$PATH" HEXRA_KOFMIND_DIR="'"$ROOT"'" HEXRA_KOFMIND_HOME="'"$TMP"'/smoke-kof" \
          KOF_RUNTIME_BIN="'"$RT_BIN"'" KOFMIND_HOME="'"$TMP"'/smoke-kof-home" KOFMIND_RESEARCH=0 \
          timeout 120 "'"$TMP"'/hexra" intelligence history --limit 2 --json --db "'"$TMP"'/smoke.db" > "'"$TMP"'/smoke-history.json" 2>&1
        python3 -c "import json,sys; d=json.load(open(sys.argv[1])); assert d.get(\"ok\") is True, d" "'"$TMP"'/smoke-history.json"
        kill $SMOKE_LAB_PID 2>/dev/null || true; wait $SMOKE_LAB_PID 2>/dev/null || true
        SMOKE_LAB_PID=""
      '
    fi
  fi
else
  echo "AVISO: HEXRA não encontrado em $HEXRA_DIR (defina HEXRA_DIR); etapas HEXRA ignoradas."
fi

echo
echo "==================== TEST-ALL SUMMARY ===================="
echo "PASS steps: $PASS"
echo "FAIL steps: $FAIL"
if [ "$FAIL" -gt 0 ]; then
  printf ' - %s\n' "${FAILED_NAMES[@]}"
  exit 1
fi
echo "ALL STEPS PASSED"
exit 0

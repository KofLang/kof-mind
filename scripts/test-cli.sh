#!/usr/bin/env bash
# Testes de integração da CLI simplificada (wrapper bin/kof) e da
# compatibilidade com o CLI antigo (--security) e com o runtime Kof.
#
# Usa cópia descartável do laboratório e KOFMIND_HOME temporário: não altera o
# fixture labs/disposable-vulnapp nem o estado do usuário.
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
export PATH="$ROOT/bin:$PATH"
export KOFMIND_RESEARCH=0
TMP="$(mktemp -d "${TMPDIR:-/tmp}/kofmind-cli.XXXXXX")"
export KOFMIND_HOME="$TMP/home"
mkdir -p "$KOFMIND_HOME/security/labs"
PASS=0
FAIL=0
cleanup() { rm -rf "$TMP"; }
trap cleanup EXIT

pass() { PASS=$((PASS + 1)); echo "PASS cli: $1"; }
fail() { FAIL=$((FAIL + 1)); echo "FAIL cli: $1${2:+ — $2}"; }

# Laboratório descartável com manifesto apontando para a cópia.
cp -r "$ROOT/labs/disposable-vulnapp" "$TMP/lab"
python3 - "$ROOT/labs/disposable-vulnapp/lab.manifest.json" "$TMP/lab" "$KOFMIND_HOME/security/labs/cli-lab.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
d["id"] = "cli-lab"
d["repository"] = sys.argv[2]
json.dump(d, open(sys.argv[3], "w"))
PY

# Arquivos de resposta para kof diff.
cat > "$TMP/a.http" <<'EOF'
HTTP/1.1 200 OK
Content-Type: application/json

{"id":1,"role":"user"}
EOF
cat > "$TMP/b.http" <<'EOF'
HTTP/1.1 200 OK
Content-Type: application/json
Set-Cookie: session=abc; Path=/

{"id":2,"role":"admin","secret":"lab"}
EOF

check() {
  local name="$1" expected="$2" pattern="$3"; shift 3
  local out status
  out="$("$@" 2>&1)"; status=$?
  if [ "$status" -ne "$expected" ]; then
    fail "$name" "exit=$status esperado=$expected | $(printf '%s' "$out" | tail -4 | tr '\n' ' ')"
    return
  fi
  if [ -n "$pattern" ] && ! printf '%s' "$out" | grep -Eq -- "$pattern"; then
    fail "$name" "saida sem padrão /$pattern/: $(printf '%s' "$out" | head -4 | tr '\n' ' ')"
    return
  fi
  pass "$name"
}

check_json() {
  local name="$1" pyexpr="$2"; shift 2
  local out status
  out="$("$@" 2>&1)"; status=$?
  if [ "$status" -ne 0 ]; then fail "$name" "exit=$status"; return; fi
  if printf '%s' "$out" | grep -q '^Tempo:'; then fail "$name" "modo JSON imprimiu Tempo"; return; fi
  if ! printf '%s' "$out" | PYEXPR="$pyexpr" python3 -c 'import sys,json,os; d=json.load(sys.stdin); assert eval(os.environ["PYEXPR"], {"d":d}), "condicao falsa"' 2>/dev/null; then
    fail "$name" "JSON invalido/condicao falhou: $(printf '%s' "$out" | head -2 | tr '\n' ' ')"
    return
  fi
  pass "$name"
}

# Runtime preservado.
check "runtime version" 0 'kof 0\.8\.1' kof version
check "runtime passthrough" 0 'usage: kof build' kof build --help
check "wrapper help" 0 'kof sec red' kof sec help

# Status e JSON.
check "sec status" 0 'KOF-MIND SECURITY ENGINE' kof sec status cli-lab
check_json "sec status --json" 'd["ok"] is True and d["project_id"]=="cli-lab" and isinstance(d.get("training_steps"), int)' kof sec status cli-lab --json

# Modos do laboratório (cópia descartável).
check "sec red" 0 'Confirmados: 6' kof sec red cli-lab
check_json "sec red --json" 'd["ok"] is True and d["mode"]=="RED_TEAM" and len(d["findings"])>=6' kof sec red cli-lab --json
check "sec blue" 0 'BLUE_TEAM' kof sec blue cli-lab
check "sec purple" 0 'PURPLE_TEAM' kof sec purple cli-lab
check "sec forensic" 0 'FORENSICS' kof sec forensic cli-lab
check "sec policy" 0 'passos=' kof sec policy cli-lab
check "sec train" 0 'Auto-treinamento' kof sec train cli-lab
check "sec learn" 0 'O que aprendi' kof sec learn cli-lab
check "sec research" 0 'topico=SQL injection' kof sec research cli-lab "SQL injection"
check "sec eval" 0 'Security Evaluation' kof sec eval
check_json "sec eval --json" 'd["reasoning"]["f1"]>=0.9 and d["knowledge_base"]["top1"]>=0.9 and d["learning"]["after"]["accuracy"]>d["learning"]["before"]["accuracy"] and d["memory"]["passed"]==d["memory"]["checks"] and d["secret_intel"]["passed"]==d["secret_intel"]["cases"] and d["calibration"]["leakage_free"] is True and d["calibration"]["lab_holdout"]["passed"]==14 and d["calibration"]["authored"]["calibrated_ece"]<d["calibration"]["authored"]["raw_ece"] and "per_class" in d["reasoning"] and d["artifact_review"]["passed"]==d["artifact_review"]["cases"] and d["artifact_review"]["redaction_ok"]==d["artifact_review"]["redaction_checks"]' kof sec eval --json
check_json "eval --format json" 'd["ok"] is True and d["reasoning"]["cases"]>=40 and d["secret_intel"]["f1"]>=0.9 and d["artifact_review"]["cases"]>=10' kof eval --format json
check_json "sec secrets --json" 'd["ok"] is True and len(d["findings"])>=1 and d["findings"][0]["status"]=="CANDIDATE" and "superSegredoLab123" not in str(d)' kof sec secrets 'password = superSegredoLab123' --json
check_json "sec secrets public key benign" 'd["ok"] is True and len(d["findings"])==0 and len(d["public_material_ignored"])>=1' kof sec secrets $'-----BEGIN PUBLIC KEY-----\nMIIBIjAN\n' --json
check_json "sec secrets config parser" 'd["ok"] is True and len(d["findings"])==3 and all(f["status"]=="CANDIDATE" and not f["validated"] for f in d["findings"]) and "banco de dados" in d["findings"][0]["description"] and "s3cr3tDbPass99" not in str(d)' kof sec secrets $'db_password = "s3cr3tDbPass99"\nsmtp_password = "smtpSecret88"\njwt_secret = "jwtSecret77"\n' --json
mkdir -p "$TMP/artifacts"
LAB_OPENAI_TOKEN="sk-""proj-AbCdEfGhIjKlMnOpQrStUvWxYz1234567890abcd"
cat > "$TMP/artifacts/app.js" <<ART
const api = "https://api.internal.local/v1";
const token = "$LAB_OPENAI_TOKEN";
document.body.innerHTML = location.hash;
fetch("/api/v1/admin/users");
ART
cat > "$TMP/artifacts/config.json" <<'ART'
{"services":{"auth":{"client_secret":"abc123SecretValueForLabTesting!"}},"debug":true,"cors":{"allow_origin":"*"},"jwt_secret_1":"PartOneSecretLab","jwt_secret_2":"PartTwoSecretLab"}
ART
check_json "sec review --json" 'd["ok"] is True and len(d["profiles"])==2 and len(d["secrets"])>=2 and len(d["indicators"])>=3 and all(s["status"]=="CANDIDATE" and not s["validated"] for s in d["secrets"]) and "AbCdEfGhIjKlMnOpQrStUvWxYz1234567890abcd" not in str(d) and "abc123SecretValueForLabTesting!" not in str(d) and "PartOneSecretLab" not in str(d)' kof sec review cli-lab "$TMP/artifacts" --json
check_json "sec artifact-graph --json" 'd["ok"] is True and d["project_id"]=="cli-lab" and d["node_count"]>=2 and d["edge_count"]>=1 and "PartOneSecretLab" not in str(d)' kof sec artifact-graph cli-lab --json
check_json "sec artifact-eval --json" 'd["ok"] is True and d["cases"]>=10 and d["passed"]==d["cases"] and d["redaction_ok"]==d["redaction_checks"] and d["correlation_ok"]==d["correlation_checks"]' kof sec artifact-eval --json
check "sec review markdown" 0 'Revisão de Artefatos' kof sec review cli-lab "$TMP/artifacts/app.js"
check "manual overview" 0 'kof sec review' kof manual
check "manual artifacts" 0 'ARTIFACT INTELLIGENCE' kof manual artifacts
check_json "manual artifacts --json" 'd["ok"] is True and d["topic"]=="artifacts" and "ARTIFACT INTELLIGENCE" in d["manual"]' kof manual artifacts --json
check "sec review --help" 0 'ARTIFACT INTELLIGENCE' kof sec review --help
check "alias review --help" 0 'ARTIFACT INTELLIGENCE' kof review --help
check "completion bash" 0 'kof_mind_complete' kof completion bash
check "manual shinobi" 0 'SHINOBI MODE' kof manual shinobi
check "sec shinobi help" 0 'SHINOBI MODE' kof sec shinobi help
check "manual analysts" 0 'finding-reviewer' kof manual analysts
check_json "sec ecosystem api-analyst" 'd["ok"] is True and d["analyst"]=="api-analyst" and d["autonomous"] is False and d["confirmed_vulnerability"] is False' kof sec ecosystem api-analyst '{"summary":"teste","api_operations":[{"method":"GET","path":"/admin"}]}' --json
check_json "confidence-calibrator shortcut" 'd["ok"] is True and d["analyst"]=="confidence-calibrator" and d["autonomous"] is False and d["confirmed_vulnerability"] is False and "overconfidence" in str(d).lower()' kof confidence-calibrator 'vulnerabilidade confirmada 100% guaranteed' --json
check_json "sec historical-analyst stdin" 'd["ok"] is True and d["analyst"]=="historical-analyst" and d["confirmed_vulnerability"] is False' bash -c 'printf "%s" "{\"history\":{\"changes\":[{\"change_type\":\"removed\"}]}}" | kof sec historical-analyst - --json'
check "typo suggestion" 2 'kof sec' kof secu
check_json "status shortcut --json" 'd["ok"] is True and d["project_id"]=="cli-lab"' kof status cli-lab --json
check_json "sec sequence --json" 'd["ok"] is True and d["status"]=="INVESTIGATION_REQUIRED" and len(d["structured_findings"])>=1' kof sec seq $'GET /api/orders/1 401\nGET /api/orders/1 200' --json
check_json "sec matrix --json" 'd["ok"] is True and d["status"]=="INVESTIGATION_REQUIRED" and d["structured_findings"][0]["priority"]=="P1"' kof sec matrix $'userA GET /api/orders/1 200\nuserB GET /api/orders/1 200' --json
check_json "sec projects --json" 'd["ok"] is True and "cli-lab" in d["projects"]' kof sec projects --json
check_json "sec status --format json" 'd["ok"] is True and d["project_id"]=="cli-lab"' kof sec status cli-lab --format json
out="$(kof sec status cli-lab --quiet 2>&1)"; rc=$?
if [ "$rc" -eq 0 ] && ! printf '%s' "$out" | grep -q '^Tempo:' && printf '%s' "$out" | grep -q 'KOF-MIND SECURITY ENGINE'; then
  pass "sec status --quiet (sem Tempo)"
else
  fail "sec status --quiet (sem Tempo)" "exit=$rc"
fi

# Aliases de inteligência e relatórios.
check "ask" 0 'ANALISE DE CONTEXTO' kof ask "GET /api/users 401 auth required; param id=2 user_id"
check_json "ask --json" 'd["ok"] is True and len(d["hypotheses"])>=2' kof ask "GET /api/users 401 auth required; param id=2 user_id" --json
check "analyze" 0 'RED_TEAM' kof analyze cli-lab
check "diff relativo" 0 'ANALISE DIFERENCIAL' bash -c 'cd "$1" && kof diff a.http b.http' _ "$TMP"
check_json "diff --json" 'd["ok"] is True and d["status"]=="INVESTIGATION_REQUIRED" and len(d["tests"])>=2' kof diff "$TMP/a.http" "$TMP/b.http" --json
check "jwt" 0 'ANALISE JWT' kof jwt eyJhbGciOiJub25lIiwidHlwIjoiSldUIn0.eyJzdWIiOiIxIiwicm9sZSI6ImFkbWluIn0.
check_json "jwt --json" 'd["ok"] is True and d["status"]=="INVESTIGATION_REQUIRED"' kof jwt eyJhbGciOiJub25lIiwidHlwIjoiSldUIn0.eyJzdWIiOiIxIiwicm9sZSI6ImFkbWluIn0. --json
check "report technical" 0 'Relatorio Tecnico' kof report technical cli-lab
check "report executive" 0 'Relatorio Executivo' kof report executive cli-lab
check "report (ambos)" 0 'Relatorio Tecnico' kof report cli-lab
check "learn alias" 0 'O que aprendi' kof learn cli-lab
check "train alias" 0 'Auto-treinamento' kof train cli-lab
check "policy alias" 0 'Politica de triagem' kof policy cli-lab
check "research alias" 0 'topico=SQL injection' kof research "SQL injection"
check "lab status" 0 'KOF-MIND SECURITY ENGINE' kof lab status cli-lab
check "lab blue" 0 'BLUE_TEAM' kof lab blue cli-lab
check_json "sec policy history --json" 'd["ok"] is True and "version" in d["history"]' kof sec policy history --json
check_json "sec policy rollback --json" 'd["ok"] is True and d["rollback_to"]==1' kof sec policy rollback 1 --json
check "bench" 0 'RESULTADO: PASS' kof bench
if bash -n bin/kof && bash -n scripts/install-cli.sh && bash -n scripts/test-cli.sh; then
  pass "scripts bash sintaxe valida"
else
  fail "scripts bash sintaxe valida"
fi
if [ -f scripts/kof-completion.zsh ] && [ -f scripts/kof-completion.fish ] && grep -q 'secrets' scripts/kof-completion.bash; then
  pass "completions bash/zsh/fish presentes"
else
  fail "completions bash/zsh/fish presentes"
fi

# Compatibilidade com o CLI antigo e passthrough cru.
check "legacy --security status" 0 'KOF-MIND SECURITY ENGINE' kof run src/Main.kf --security status disposable-vulnapp
check "legacy --security research" 0 'Pesquisa autonoma' kof run src/Main.kf --security research disposable-vulnapp "SQL injection"
check "--runtime version" 0 'kof 0\.8\.1' kof --runtime version

# Erros e códigos de saída.
check "erro projeto inexistente" 1 '^ERRO:' kof sec red projeto-que-nao-existe
check "erro ask sem texto" 2 'uso: kof ask' kof ask
check "erro diff sem arquivos" 2 'uso: kof diff' kof diff

echo "CLI TESTS: $PASS PASS, $FAIL FAIL"
[ "$FAIL" -eq 0 ]

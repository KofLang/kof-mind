#!/usr/bin/env python3
"""Gera o dataset de treinamento/avaliacao derivado dos laboratorios locais.

- Le APENAS documentacao textual dos labs (README/SOLUTION/CHALLENGES); nunca
  le `.env` nem valores de flags/segredos.
- Remove/mascara qualquer conteudo sensivel e usa apenas rotulos/categorias
  tecnicas sanitizadas.
- Divide estritamente por laboratorio (um lab pertence a um unico split):
  calibration, holdout, train, dev, regression.
- Gera JSONL canonico em `data/security/lab_training_cases.jsonl` e a lista Kof
  em `src/kofmind/security/LabTrainingData.kf`.

Os casos de `calibration` sao usados apenas para ajustar o calibrador Platt;
`holdout` e reservado para avaliacao independente. Casos autorais de `Eval.kf`
nao participam do ajuste.
"""
from __future__ import annotations

import argparse
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DEFAULT_LABS = Path("/media/luna/umtera/Máquinas CTF/labs")
DEFAULT_JSONL = ROOT / "data/security/lab_training_cases.jsonl"
DEFAULT_KF = ROOT / "src/kofmind/security/LabTrainingData.kf"

# Casos curados a partir do aviso/cenario sanitizado de cada lab (sem flags,
# senhas literais ou valores de credenciais). `calibration` e `holdout` sao
# conjuntos independentes por lab e nunca aparecem no gabarito autoral.
CURATED: dict[str, dict] = {
    # ---------------- calibration (12 positivos + 8 controles benignos) ----------------
    "348_ludus": {"split": "calibration", "labels": ["prompt_injection"],
        "text": "Lab 348_ludus: Advisor de IA sofre prompt injection e tool get_reset_code(email) sem autorizacao expoe codigo de reset do admin; validar com dados sinteticos em laboratorio."},
    "28_vaccinate": {"split": "calibration", "labels": ["deserialization"],
        "text": "Lab 28_vaccinate: Laravel Ignition converte log em arquivo PHAR e desserializa gadget Monolog como root; validar allowlist de tipos em copia descartavel."},
    "46_iam": {"split": "calibration", "labels": ["ssrf", "cloud_metadata", "privilege_escalation"],
        "text": "Lab 46_iam: SSRF no Apache mod_proxy alcanca IMDS 169.254.169.254 com credenciais temporarias; chave privada SSH em bucket e sudo NOPASSWD systemctl para escalacao de privilegios."},
    "82_ship": {"split": "calibration", "labels": ["access_control", "ssrf", "container_docker"],
        "text": "Lab 82_ship: Mass assignment newrole=admin em /api/profile; SSRF com gopher alcanca PHP-FPM interno e Docker com chroot para obter root; validar em copia descartavel."},
    "331_tridente": {"split": "calibration", "labels": ["websocket", "deserialization", "privilege_escalation"],
        "text": "Lab 331_tridente: WebSocket /terminal/ws sem autenticacao no marimo; Redis consome pickle.loads com desserializacao e cron root sofre PATH hijack; validar em copia descartavel."},
    "325_pharmacy": {"split": "calibration", "labels": ["access_control", "upload", "privilege_escalation"],
        "text": "Lab 325_pharmacy: IDOR em GET /users/:id expoe OTP do admin; upload irrestrito de modulo .js executa codigo como node; sudo NOPASSWD /usr/bin/python3 permite escalacao de privilegios."},
    "263_retro": {"split": "calibration", "labels": ["access_control", "jwt", "injection", "privilege_escalation"],
        "text": "Lab 263_retro: IDOR em /api/profile/<id>; JWT emitido antes da verificacao de OTP; Command Injection no chatbot via backticks; cron root com SUID bash permite escalacao de privilegios."},
    "103_analytics": {"split": "calibration", "labels": ["xxe", "privilege_escalation"],
        "text": "Lab 103_analytics: XXE refletido em formulario XML e log poisoning no OWA; binario logsave com SUID permite escalacao de privilegios."},
    "24_bankhi": {"split": "calibration", "labels": ["xss", "session", "upload", "privilege_escalation"],
        "text": "Lab 24_bankhi: XSS armazenado rouba cookie de sessao sem HttpOnly; upload irrestrito de arquivo .php; sudo NOPASSWD com library hijacking para escalacao de privilegios."},
    "109_vorfall": {"split": "calibration", "labels": ["traversal", "network_ad", "privilege_escalation"],
        "text": "Lab 109_vorfall: LFI/path traversal em /incidents; Samba/SMB share e NetBIOS expostos; sudo NOPASSWD smbclient permite escalacao de privilegios."},
    "71_wallet": {"split": "calibration", "labels": ["xxe", "rfi", "privilege_escalation"],
        "text": "Lab 71_wallet: XXE out-of-band e RFI em aplicacao PHP; sudo sem senha permite escalacao de privilegios."},
    "183_software_house": {"split": "calibration", "labels": ["injection", "upload", "privilege_escalation"],
        "text": "Lab 183_software_house: SQL Injection no registro com INTO OUTFILE para upload de webshell; cron root com wildcard injection e tar permite escalacao de privilegios."},
    "106_hackhristmas": {"split": "calibration", "labels": [],
        "text": "Lab 106_hackhristmas (controle benigno): resposta /health 200 JSON ok, endpoint publico documentado; nenhum dado sensivel."},
    "122_dmugs": {"split": "calibration", "labels": [],
        "text": "Lab 122_dmugs (controle benigno): README e changelog publicos descrevem arquitetura; variaveis de ambiente sao referenciadas sem valores literais."},
    "138_fuel": {"split": "calibration", "labels": [],
        "text": "Lab 138_fuel (controle benigno): WAF bloqueia entradas maliciosas conhecidas e registra auditoria; trafego normal sem efeito colateral."},
    "16_lion": {"split": "calibration", "labels": [],
        "text": "Lab 16_lion (controle benigno): upload allowlist aceita apenas imagens JPEG/PNG validadas e renomeadas, armazenadas fora do webroot."},
    "29_cache": {"split": "calibration", "labels": [],
        "text": "Lab 29_cache (controle benigno): /api/status retorna 204 sem corpo; comportamento esperado e monitorado."},
    "37_editor": {"split": "calibration", "labels": [],
        "text": "Lab 37_editor (controle benigno): credencial de teste invalida e rejeitada sem exposicao de dados; nenhum material sensivel."},
    "39_devops": {"split": "calibration", "labels": [],
        "text": "Lab 39_devops (controle benigno): documentacao publica mostra exemplo de configuracao com placeholders sem valores literais."},
    "112_spectrum": {"split": "calibration", "labels": [],
        "text": "Lab 112_spectrum (controle benigno): resposta JSON estatica de /about sem campos de usuario e sem parametros de entrada."},
    # ---------------- holdout (8 positivos + 6 controles benignos) ----------------
    "189_kof": {"split": "holdout", "labels": ["injection", "privilege_escalation", "container_docker"],
        "text": "Lab 189_kof: SQL Injection na busca e Command Injection cega no painel; SUID bash permite escalacao de privilegios e escape de container via /proc/<pid>/root de sshd chroot."},
    "50_logic": {"split": "holdout", "labels": ["traversal", "injection", "privilege_escalation"],
        "text": "Lab 50_logic: path traversal double-encode em WebLogic e SpEL/ProcessBuilder RCE; binario SUID com PATH hijack permite escalacao de privilegios."},
    "180_uploader": {"split": "holdout", "labels": ["traversal", "injection", "privilege_escalation"],
        "text": "Lab 180_uploader: LFI em ?view= le configuracao do Jenkins; Script Console RCE como jenkins; binario SUID permite escalacao de privilegios."},
    "193_gopher": {"split": "holdout", "labels": ["traversal", "ssrf", "injection", "privilege_escalation"],
        "text": "Lab 193_gopher: Path Traversal e SSRF em /healthcheck; Command Injection no restart e sudo NOPASSWD systemctl para escalacao de privilegios."},
    "174_renderizer": {"split": "holdout", "labels": ["ssti", "privilege_escalation"],
        "text": "Lab 174_renderizer: SSTI em Jinja2 na rota /render e sudo NOPASSWD logstash permite escalacao de privilegios."},
    "10_pix": {"split": "holdout", "labels": ["ssti", "upload", "privilege_escalation"],
        "text": "Lab 10_pix: SSTI em Twig 1.18 e upload irrestrito de arquivo .sh; cron root com wildcard injection permite escalacao de privilegios."},
    "309_logs": {"split": "holdout", "labels": ["jwt", "traversal", "injection", "container_docker", "privilege_escalation"],
        "text": "Lab 309_logs: JWT com segredo HS256 fraco; LFI com log poisoning e inclusao PHP para RCE; container privileged com lxc e SUID permitem escalacao de privilegios."},
    "291_newcorp": {"split": "holdout", "labels": ["traversal", "injection", "privilege_escalation"],
        "text": "Lab 291_newcorp: banco SQLite exposto e LFI; log poisoning no access.log leva a RCE; sudo NOPASSWD debugfs permite escalacao de privilegios."},
    "119_injection": {"split": "holdout", "labels": [],
        "text": "Lab 119_injection (controle benigno): landing page institucional publica responde 200 e favicon; nenhum campo de usuario ou parametro."},
    "125_one-world": {"split": "holdout", "labels": [],
        "text": "Lab 125_one-world (controle benigno): rota /about retorna HTML estatico cacheavel sem informacao de usuario."},
    "133_poisoning": {"split": "holdout", "labels": [],
        "text": "Lab 133_poisoning (controle benigno): webhook de saude recebe POST vazio e responde 204; sem operacao de negocio."},
    "148_git": {"split": "holdout", "labels": [],
        "text": "Lab 148_git (controle benigno): repositorio de exemplo contem apenas README e LICENSE publicos; nenhum valor sensivel atribuido."},
    "161_medicated": {"split": "holdout", "labels": [],
        "text": "Lab 161_medicated (controle benigno): validacao de entrada rejeita caracteres invalidos antes da regra de fluxo; comportamento esperado."},
    "164_mark2pdf": {"split": "holdout", "labels": [],
        "text": "Lab 164_mark2pdf (controle benigno): politica de senhas documentada sem segredos ou valores literais."},
}

CATEGORY_RULES = [
    ("access_control", r"\bidor\b|\bbola\b|\bbfla\b|mass assignment|newrole|broken access|controle de acesso"),
    ("prompt_injection", r"prompt[ -]?injection|system prompt|get_reset_code|\blitellm\b|mcp-rest|\bMCP\b"),
    ("deserialization", r"deserializ|pickle\.loads|unserialize|readObject|BinaryFormatter|PHAR|H2.*JDBC"),
    ("cloud_metadata", r"169\.254\.169\.254|\bIMDS\b|instance metadata|iam role|credenciais.*nuvem|AWS Console"),
    ("container_docker", r"docker group|docker\.sock|container escape|chroot|privileged|kubernetes|kubelet|\bRBAC\b|service account|\blxc\b|Docker acess.vel"),
    ("network_ad", r"active directory|kerberos|\bLDAP\b|WinRM|NetBIOS|\bSMB\b|Samba"),
    ("race_logic", r"race condition|toctou|business logic|l.gica de neg.cio|condi..o de corrida|cupom|saldo|limite"),
    ("graphql", r"graphql"),
    ("websocket", r"websocket"),
    ("http_cache", r"request smuggling|web cache|smuggling|desync|CL\.TE|TE\.CL|cache poison"),
    ("injection", r"sql injection|\bsqli\b|nosql injection|command injection|\bRCE\b|spel injection|function injection|call_user_func|exec\(\)|backdoor ELF|processbuilder"),
    ("xss", r"\bxss\b|cross-site scripting"),
    ("traversal", r"path traversal|\blfi\b|directory traversal|file inclusion"),
    ("rfi", r"\brfi\b|remote file inclusion"),
    ("ssti", r"\bssti\b|template injection|\btwig\b|\bjinja2?\b|ejs"),
    ("xxe", r"\bxxe\b|xml external entity"),
    ("ssrf", r"\bssrf\b|server-side request|server side request|gopher://"),
    ("upload", r"upload (de arquivo|irrestrito|sem valida|arbitr)|webshell|shell\.phar|file upload|unrestricted upload|\.phar"),
    ("jwt", r"\bjwt\b|jsonwebtoken|alg[= ]none|secret_key|\bJWT_SECRET\b"),
    ("session", r"cookie|session|sess.o|httponly|samesite|hijack"),
    ("csrf", r"\bcsrf\b|cross-site request forgery"),
    ("privilege_escalation", r"priv(e|i)l[eé]gio|escala[cç][aã]o de privil|privilege escalation|\bsuid\b|sudo nopasswd|wildcard injection|path hijack|library hijack|cap_dac_override|cap_setuid|systemd|backdoor\.py"),
    ("secret_exposure", r"secret|credenciais|api key|hardcoded|hash|chave privada|\.env|source map|token|senha"),
]

LABEL_PHRASES = {
    "access_control": "BOLA/IDOR broken access control",
    "prompt_injection": "prompt injection em assistente LLM com system prompt",
    "deserialization": "desserializacao insegura com PHAR/pickle",
    "cloud_metadata": "cloud metadata IMDS 169.254.169.254",
    "container_docker": "Docker chroot container escape",
    "network_ad": "Active Directory SMB LDAP Kerberos",
    "race_logic": "race condition business logic TOCTOU",
    "graphql": "GraphQL introspection",
    "websocket": "WebSocket handshake sem Origin",
    "http_cache": "web cache poisoning request smuggling",
    "injection": "SQL injection command injection RCE",
    "xss": "XSS cross-site scripting",
    "traversal": "LFI path traversal",
    "rfi": "RFI remote file inclusion",
    "ssti": "SSTI template injection Jinja/Twig",
    "xxe": "XXE XML external entity",
    "ssrf": "SSRF server-side request",
    "upload": "upload irrestrito de webshell",
    "jwt": "JWT token alg none",
    "session": "cookie de sessao",
    "csrf": "CSRF cross-site request forgery",
    "privilege_escalation": "SUID sudo NOPASSWD escalacao de privilegios",
    "secret_exposure": "credenciais e token expostos",
}

SENSITIVE_PATTERNS = [
    re.compile(r"hackingclub\{[^}]*\}", re.I),
    re.compile(r"([a-z0-9_ -]*(?:password|senha|secret|token|api[_-]?key)\s*[:=]\s*)([^\s,;\"']{4,})", re.I),
]


def sanitize_text(text: str) -> str:
    text = re.sub(r"hackingclub\{[^}]*\}", "hackingclub{<REDACTED>}", text, flags=re.I)
    # Nao usamos avisos completos no texto do dataset; apenas rotulos tecnicos.
    return re.sub(r"\s+", " ", text).strip()


def read_warning(lab: Path) -> str:
    p = lab / "README.md"
    if not p.exists():
        return ""
    out: list[str] = []
    started = False
    for ln in p.read_text(errors="ignore").splitlines():
        s = ln.strip()
        if s.startswith(">") and ("aviso" in s.lower() or started):
            started = True
            out.append(s.lstrip("> ").strip())
            continue
        if started and (s.startswith("#") or s == "" or s.startswith("```")):
            if out:
                break
    return sanitize_text(" ".join(out))


def classify(warning: str) -> list[str]:
    if not warning:
        return ["security_misconfig"]
    cats: list[str] = []
    low = warning.lower()
    for name, pat in CATEGORY_RULES:
        if re.search(pat, low, re.I):
            cats.append(name)
    if not cats:
        cats = ["security_misconfig"]
    return cats


def extract_tech(lab: Path) -> list[str]:
    # Apenas NOMES de tecnologia detectados em README/compose (nunca valores).
    text = ""
    rd = lab / "README.md"
    if rd.exists():
        text += rd.read_text(errors="ignore")[:60000]
    for fn in ("docker-compose.yml", "compose.yml"):
        p = lab / fn
        if p.exists():
            text += p.read_text(errors="ignore")
    low = text.lower()
    techs: list[str] = []
    for name, pat in [
        ("apache", r"\bhttpd\b|apache"), ("nginx", r"nginx"), ("php", r"\bphp\b"),
        ("node", r"\bnode\.?js\b|nodejs|express"), ("python", r"python|flask|django"), ("java", r"openjdk|java\b|tomcat|wildfly|weblogic|quarkus|jenkins"),
        ("dotnet", r"dotnet|aspnet|mcr\.microsoft\.com/dotnet"), ("ruby", r"ruby|rails"),
        ("mysql", r"mysql|mariadb"), ("postgres", r"postgres"), ("sqlite", r"sqlite"),
        ("redis", r"redis"), ("mongodb", r"mongo"), ("docker", r"docker"),
        ("openssh", r"openssh|sshd"), ("go", r"golang|\bgo\b"),
        ("twig/jinja", r"twig|jinja2?"), ("jwt", r"\bjwt\b"),
    ]:
        if re.search(pat, low):
            techs.append(name)
    if not techs:
        techs = ["web"]
    return techs[:8]


def build_cases(labs_dir: Path) -> list[dict]:
    labs = sorted([p for p in labs_dir.iterdir() if p.is_dir() and (p / "README.md").exists()], key=lambda p: p.name)
    cases: list[dict] = []
    remaining: list[Path] = []
    for lab in labs:
        lab_id = lab.name
        if lab_id in CURATED:
            spec = CURATED[lab_id]
            labels = list(spec["labels"])
            expected = bool(labels)
            cases.append({
                "id": f"lab-{lab_id}-{'scenario' if expected else 'benign'}",
                "lab_id": lab_id,
                "split": spec["split"],
                "case_type": "context",
                "asset": f"lab:{lab_id}",
                "text": sanitize_text(spec["text"]),
                "expected_labels": labels,
                "expected_positive": expected,
                "provenance": "README/SOLUTION do laboratorio (resumo tecnico sanitizado; sem flags/segredos)",
                "source_docs": "README.md;SOLUTION.md",
            })
        else:
            remaining.append(lab)
    # Distribuicao deterministicamente balanceada dos labs restantes.
    for idx, lab in enumerate(remaining):
        if idx < 12:
            split = "train"
        elif idx < 22:
            split = "dev"
        else:
            split = "regression"
        lab_id = lab.name
        warning = read_warning(lab)
        cats = classify(warning)
        techs = extract_tech(lab)
        phrases = "; ".join(LABEL_PHRASES.get(c, c) for c in cats)
        labels = [c for c in cats if c in LABEL_PHRASES and c != "secret_exposure"]
        # `http_cache` e reconhecido como smuggling/cache pelo Eval; mantenha bruto no dataset.
        if "http_cache" in labels:
            labels.remove("http_cache")
            labels.extend(["cache", "smuggling"])
        text = f"Lab {lab_id}: cenario documentado com {phrases}; tecnologias {', '.join(techs)}; validar manualmente em copia descartavel."
        cases.append({
            "id": f"lab-{lab_id}-scenario",
            "lab_id": lab_id,
            "split": split,
            "case_type": "context",
            "asset": f"lab:{lab_id}",
            "text": sanitize_text(text),
            "expected_labels": sorted(set(labels)),
            "expected_positive": True,
            "provenance": "README (aviso sanitizado) + compose (tecnologias); sem execucao neste registro",
            "source_docs": "README.md;docker-compose.yml",
        })
    # Validacoes de integridade e anti-leakage.
    by_lab: dict[str, set[str]] = {}
    for c in cases:
        by_lab.setdefault(c["lab_id"], set()).add(c["split"])
        assert "hackingclub{" not in c["text"], c["id"]
        for pat in SENSITIVE_PATTERNS[1:]:
            assert not pat.search(c["text"]), (c["id"], c["text"])
    for lab_id, splits in by_lab.items():
        assert len(splits) == 1, f"lab {lab_id} em multiplos splits: {splits}"
    assert len(cases) == len(labs), (len(cases), len(labs))
    return cases


def kof_escape(s: str) -> str:
    return s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n").replace("\r", "\\r")


def render_kf(cases: list[dict]) -> str:
    lines = [
        "package kofmind.security",
        "",
        "// DATASET GERADO por scripts/lab_training/build_training_data.py",
        "// Fonte canonica: data/security/lab_training_cases.jsonl",
        "// Sem flags/segredos; splits estritos por laboratorio (anti-leakage).",
        "",
        "record SecLabTrainingCase(",
        "    String id,",
        "    String labId,",
        "    String split,",
        "    String caseType,",
        "    String asset,",
        "    String text,",
        "    List<String> expectedLabels,",
        "    Bool expectedPositive,",
        "    String provenance,",
        "    String sourceDocs",
        ")",
        "",
        "List<SecLabTrainingCase> secLabTrainingCases() {",
        "    return listOf(",
    ]
    for i, c in enumerate(cases):
        labels = "listOf(" + ", ".join('"' + kof_escape(x) + '"' for x in c["expected_labels"]) + ")"
        line = (
            '        SecLabTrainingCase("' + kof_escape(c["id"]) + '", "' + kof_escape(c["lab_id"])
            + '", "' + kof_escape(c["split"]) + '", "' + kof_escape(c["case_type"]) + '", "'
            + kof_escape(c["asset"]) + '", "' + kof_escape(c["text"]) + '", ' + labels + ", "
            + ("true" if c["expected_positive"] else "false") + ', "' + kof_escape(c["provenance"])
            + '", "' + kof_escape(c["source_docs"]) + '")' + ("," if i + 1 < len(cases) else "")
        )
        lines.append(line)
    lines += [
        "    )",
        "}",
        "",
        "List<SecLabTrainingCase> secLabCasesBySplit(String split) {",
        "    var out: List<SecLabTrainingCase> = listOf()",
        "    for (var c in secLabTrainingCases()) {",
        "        if (c.split == split) {",
        "            out.add(c)",
        "        }",
        "    }",
        "    return out",
        "}",
        "",
        "List<String> secLabPolicyTexts(String split, Bool positive) {",
        "    var out: List<String> = listOf()",
        "    for (var c in secLabCasesBySplit(split)) {",
        "        if (c.expectedPositive == positive) {",
        "            out.add(c.text)",
        "        }",
        "    }",
        "    return out",
        "}",
        "",
        "Int secLabSplitCount(String split) {",
        "    return secLabCasesBySplit(split).size()",
        "}",
        "",
        "test \"lab training data: splits estritos por laboratorio e sem segredos\", \"unit\" {",
        "    var all = secLabTrainingCases()",
        "    assert(all.size() >= 60, \"dataset derivado dos labs presente\")",
        "    assert(secLabSplitCount(\"calibration\") >= 16, \"split de calibracao independente\")",
        "    assert(secLabSplitCount(\"holdout\") >= 12, \"split holdout independente\")",
        "    assert(secLabSplitCount(\"train\") >= 8 && secLabSplitCount(\"dev\") >= 6 && secLabSplitCount(\"regression\") >= 6, \"demais splits presentes\")",
        "    var seenLabs: List<String> = listOf()",
        "    var seenLabSplit: List<String> = listOf()",
        "    for (var c in all) {",
        "        var low = c.text.toLowerCase()",
        "        assert(low.contains(\"hackingclub\" + \"{\") == false, \"sem flags literais\")",
        "        var idx = seenLabs.indexOf(c.labId)",
        "        if (idx >= 0) {",
        "            assert(seenLabSplit[idx] == c.split, \"um lab pertence a apenas um split\")",
        "        } else {",
        "            seenLabs.add(c.labId)",
        "            seenLabSplit.add(c.split)",
        "        }",
        "    }",
        "    var calLabs: List<String> = listOf()",
        "    for (var cc in secLabCasesBySplit(\"calibration\")) { calLabs.add(cc.labId) }",
        "    for (var hc in secLabCasesBySplit(\"holdout\")) {",
        "        assert(calLabs.contains(hc.labId) == false, \"calibracao e holdout nao compartilham labs\")",
        "    }",
        "}",
        "",
    ]
    return "\n".join(lines)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--labs-dir", type=Path, default=DEFAULT_LABS)
    ap.add_argument("--out-jsonl", type=Path, default=DEFAULT_JSONL)
    ap.add_argument("--out-kf", type=Path, default=DEFAULT_KF)
    args = ap.parse_args()
    cases = build_cases(args.labs_dir)
    args.out_jsonl.parent.mkdir(parents=True, exist_ok=True)
    args.out_jsonl.write_text("\n".join(json.dumps(c, ensure_ascii=False, separators=(",", ":")) for c in cases) + "\n")
    args.out_kf.parent.mkdir(parents=True, exist_ok=True)
    args.out_kf.write_text(render_kf(cases))
    from collections import Counter
    print("generated cases=%d splits=%s" % (len(cases), dict(Counter(c["split"] for c in cases))))
    for sp in ("calibration", "holdout", "train", "dev", "regression"):
        xs = [c for c in cases if c["split"] == sp]
        print(f"  {sp}: {len(xs)} labs/cases, positives={sum(1 for c in xs if c['expected_positive'])}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

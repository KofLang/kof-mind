#!/usr/bin/env python3
"""Gera documentacao persistente do Lab Training a partir de fontes reais.

Fontes:
- diretorio de labs (somente README/SOLUTION/compose; nunca `.env`);
- `docs/lab_training_state.jsonl` (resultados sanitizados do runner);
- `data/security/lab_training_cases.jsonl` (dataset derivado dos labs);
- opcional `--eval-json` (metricas medidas de uma execucao real de `kof eval`).

Nada aqui contem flags, senhas ou credenciais: os cenarios sao resumidos por
categorias tecnicas e os resultados vem do estado sanitizado do runner.
"""
from __future__ import annotations

import argparse
import datetime as dt
import json
import re
import sys
from collections import Counter
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from build_training_data import classify, extract_tech, read_warning, LABEL_PHRASES  # noqa: E402

ROOT = HERE.parents[1]
DEFAULT_LABS = Path("/media/luna/umtera/Máquinas CTF/labs")
DEFAULT_STATE = ROOT / "docs/lab_training_state.jsonl"
DEFAULT_DATASET = ROOT / "data/security/lab_training_cases.jsonl"
EXTERNAL_BLOCKED = "85_protobuf"  # execucao concorrente externa; nao tocar


def read_state(path: Path) -> dict[str, dict]:
    out: dict[str, dict] = {}
    if path.exists():
        for ln in path.read_text(errors="ignore").splitlines():
            ln = ln.strip()
            if not ln:
                continue
            try:
                r = json.loads(ln)
            except Exception:
                continue
            if r.get("id"):
                out[r["id"]] = r
    return out


def read_history(path: Path) -> dict[str, list[dict]]:
    out: dict[str, list[dict]] = {}
    if path.exists():
        for ln in path.read_text(errors="ignore").splitlines():
            ln = ln.strip()
            if not ln:
                continue
            try:
                r = json.loads(ln)
            except Exception:
                continue
            if r.get("id"):
                out.setdefault(r["id"], []).append(r)
    return out


def heading_meta(lab: Path) -> tuple[str, str, str]:
    p = lab / "README.md"
    title = f"Lab {lab.name}"
    module = "-"
    difficulty = "-"
    if p.exists():
        for ln in p.read_text(errors="ignore").splitlines():
            if ln.startswith("# "):
                title = ln[2:].strip()
                m = re.search(r"\((M\d+)\s*/\s*([^)]+)\)", title)
                if m:
                    module, difficulty = m.group(1), m.group(2).strip()
                break
    return title, module, difficulty


def compose_project(lab: Path) -> str:
    for fn in ("docker-compose.yml", "compose.yml"):
        p = lab / fn
        if p.exists():
            m = re.search(r"(?m)^name:\s*([^\s#]+)", p.read_text(errors="ignore"))
            if m:
                return m.group(1).strip("'\"")
    return ""


def host_ports(lab: Path) -> list[str]:
    p = lab / "docker-compose.yml"
    if not p.exists():
        return []
    out: list[str] = []
    for m in re.finditer(r"127\.0\.0\.1:(\$\{[A-Z0-9_]+:?-?(\d+)\}|(\d+)):(\d+)", p.read_text(errors="ignore")):
        port = m.group(2) or m.group(3)
        if port and port not in out:
            out.append(port)
    return sorted(out, key=lambda x: int(x))


def parse_args() -> argparse.Namespace:
    ap = argparse.ArgumentParser()
    ap.add_argument("--labs-dir", type=Path, default=DEFAULT_LABS)
    ap.add_argument("--state", type=Path, default=DEFAULT_STATE)
    ap.add_argument("--dataset", type=Path, default=DEFAULT_DATASET)
    ap.add_argument("--eval-json", type=Path, default=None)
    ap.add_argument("--out-dir", type=Path, default=ROOT / "docs")
    return ap.parse_args()


def main() -> int:
    args = parse_args()
    labs = sorted([p for p in args.labs_dir.iterdir() if p.is_dir() and (p / "README.md").exists()], key=lambda p: p.name)
    state = read_state(args.state)
    history = read_history(args.state)
    dataset = []
    if args.dataset.exists():
        dataset = [json.loads(l) for l in args.dataset.read_text().splitlines() if l.strip()]
    split_by_lab = {c["lab_id"]: c["split"] for c in dataset}
    split_counts = Counter(c["split"] for c in dataset)
    split_pos = Counter(c["split"] for c in dataset if c["expected_positive"])
    eval_data = json.loads(args.eval_json.read_text()) if args.eval_json and args.eval_json.exists() else None
    now = dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")

    # ---------------- LAB_TRAINING_INVENTORY.md ----------------
    inv = ["# Inventário de Laboratórios para Lab Training", "",
           f"> Atualizado em `{now}` (UTC). Fonte: diretório local de labs + `docs/lab_training_state.jsonl` + `data/security/lab_training_cases.jsonl`.",
           "> **Sem flags/segredos:** `.env` (modo 600) e valores literais nunca são lidos nem copiados para este repositório.",
           "> Os labs são ambientes locais autorizados, publicados somente em `127.0.0.1`; cada execução usa `smoke-test.sh` e finaliza com `stop.sh`.", "",
           "## Resumo", "",
           f"- Total de laboratórios: **{len(labs)}**",
           f"- Classificados no inventário: **{len(labs)}** (66 diretórios; `85_protobuf` é execução externa concorrente)",
           f"- Resultado local registrado: **{sum(1 for l in labs if state.get(l.name, {}).get('status') == 'PASS' and l.name != EXTERNAL_BLOCKED)} PASS**",
           f"- Falhas/pendências locais: **{sum(1 for l in labs if l.name != EXTERNAL_BLOCKED and state.get(l.name, {}).get('status') not in ('PASS', None))}**; sem registro local: **{sum(1 for l in labs if l.name != EXTERNAL_BLOCKED and l.name not in state)}**",
           f"- Externo/não executado por este runner: **{EXTERNAL_BLOCKED}** (automação concorrente externa; excluído por padrão)", "",
           "## Colunas e critérios", "",
           "- **Tecnologias**: extraídas do `docker-compose.yml`/`compose.yml` (sem credenciais).",
           "- **Categorias**: classificação passiva do aviso do README (categorias técnicas amplas; revisar README/SOLUTION para detalhe).",
           "- **Pré-requisitos**: Docker + Compose, execução root/sudo para ler `.env` 600 e validar containers, portas apenas em loopback.",
           "- **Init/run**: `sudo ./start.sh` gera `.env` local e sobe o lab; `sudo ./smoke-test.sh` valida; `sudo ./stop.sh` remove containers/rede/volumes. O runner `scripts/lab_training/run_labs.py` executa smoke + cleanup e grava estado sanitizado.",
           "- **Dataset**: cada lab aparece em um único split (`calibration`, `holdout`, `train`, `dev`, `regression`) — ver `docs/TRAINING_DATASETS.md`.", "",
           "## Inventário dos 66 laboratórios", "",
           "| Lab | Módulo/Dificuldade | Tecnologias | Categorias | Split dataset | Status local | Evidência (hash/ok/seg) |",
           "|---|---|---|---|---|---|---|"]
    rows_detail: list[str] = []
    for lab in labs:
        name = lab.name
        title, module, difficulty = heading_meta(lab)
        warning = read_warning(lab)
        cats = classify(warning)
        techs = extract_tech(lab)
        cat_txt = ", ".join(cats)
        tech_txt = ", ".join(techs)
        if name == EXTERNAL_BLOCKED:
            status = "EXTERNO"
            evidence = "execução concorrente externa; runner exclui e não interfere"
        else:
            rec = state.get(name)
            if rec:
                status = rec.get("status", "?")
                if status == "PASS":
                    evidence = f"`{rec.get('smoke_sha256', '-')}`; ok={rec.get('ok_lines', 0)}; {rec.get('elapsed_s', 0)}s"
                else:
                    evidence = f"rc={rec.get('rc', '-')}; {str(rec.get('error', ''))[:90]}"
            else:
                status = "PENDING"
                evidence = "sem registro local ainda"
        split = split_by_lab.get(name, "-")
        inv.append(f"| `{name}` | {module} / {difficulty} | {tech_txt} | {cat_txt} | `{split}` | **{status}** | {evidence} |")
        scenario = "; ".join(LABEL_PHRASES.get(c, c) for c in cats)
        phase = compose_project(lab)
        ports = host_ports(lab)
        prereq = "Docker/Compose; root/sudo; loopback"
        initrun = f"`start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`"
        rows_detail.append(f"### `{name}` — {title}\n\n"
                           f"- **Classificação:** {module} / {difficulty}; tecnologias: {tech_txt or '-'}",
                           )
        rows_detail[-1] += f"\n- **Cenário documentado (sanitizado):** {scenario}.\n"
        rows_detail[-1] += f"- **Pré-requisitos:** {prereq}; projeto Compose `{phase or '-'}`; portas loopback: {', '.join(ports) or '-'}.\n"
        rows_detail[-1] += f"- **Init/run:** {initrun}.\n"
        rows_detail[-1] += f"- **Treinamento/status:** split `{split}`; status local **{status}**; evidência: {evidence}.\n"
        rows_detail[-1] += f"- **Fonte:** `{lab}/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.\n"
    inv += ["", "## Detalhe operacional por laboratório", ""] + rows_detail
    args.out_dir.mkdir(parents=True, exist_ok=True)
    (args.out_dir / "LAB_TRAINING_INVENTORY.md").write_text("\n".join(inv) + "\n")

    # ---------------- LAB_TRAINING_PROGRESS.md ----------------
    counts = Counter()
    passed, failed, pending, blocked = [], [], [], []
    for lab in labs:
        n = lab.name
        if n == EXTERNAL_BLOCKED:
            blocked.append(n); counts["BLOCKED"] += 1; continue
        rec = state.get(n)
        if rec is None:
            pending.append(n); counts["PENDING"] += 1
        elif rec.get("status") == "PASS":
            passed.append((n, rec)); counts["PASS"] += 1
        else:
            failed.append((n, rec)); counts[rec.get("status", "FAIL")] += 1
    total_local = len(labs) - len(blocked)
    prog = ["# Progresso do Lab Training", "",
            f"> Atualizado em `{now}` (UTC). Evidência persistente: `docs/lab_training_state.jsonl` (resultados sanitizados) e logs temporários em `/tmp/opencode/lab-training/logs/`.",
            "", "## Placar atual", "",
            "| Métrica | Valor |", "|---|---:|",
            f"| Laboratórios no diretório | {len(labs)} |",
            f"| Executáveis localmente pelo runner | {total_local} |",
            f"| PASS local registrado | {len(passed)} |",
            f"| FAIL/outro status local | {len(failed)} |",
            f"| Sem registro local (pendente) | {len(pending)} |",
            f"| Externo/não executado por este runner | {len(blocked)} (`{EXTERNAL_BLOCKED}`) |",
            "", "## Status por laboratório", ""]
    for name, rec in passed:
        prog.append(f"- PASS `{name}` — ok={rec.get('ok_lines', 0)}, {rec.get('elapsed_s', 0)}s, evidência=`{rec.get('smoke_sha256', '-')}`, em `{rec.get('timestamp', '-')}`")
    for name, rec in failed:
        err = str(rec.get("error", ""))[:300]
        prog.append(f"- {rec.get('status', 'FAIL')} `{name}` — {err or 'sem detalhe'} (rc={rec.get('rc', '-')}, {rec.get('elapsed_s', 0)}s, em `{rec.get('timestamp', '-')}`)")
    for name in pending:
        prog.append(f"- PENDENTE `{name}` — sem linha em `docs/lab_training_state.jsonl`")
    for name in blocked:
        prog.append(f"- EXTERNO `{name}` — pertence à automação concorrente externa; o runner exclui por padrão e não para nem modifica esse ambiente")
    prog += ["", "## Falhas e tratamento", ""]
    if failed:
        prog.append("As falhas locais são registradas com evidência sanitizada. Para repetir somente as falhas, use `python3 scripts/lab_training/run_labs.py --rerun-failed` (com `LAB_SUDO_PASS` no ambiente, nunca no repositório); cada execução termina com `stop.sh`/cleanup restrito ao projeto do lab.")
        for name, rec in failed:
            prog.append(f"\n### `{name}`\n\n- Status: `{rec.get('status')}`; rc={rec.get('rc')}; duração={rec.get('elapsed_s')}s; hash=`{rec.get('smoke_sha256', '-')}`.\n- Erro sanitizado: `{str(rec.get('error', ''))[:500]}`\n- Próximo passo: repetir individualmente após o lote, conferir log temporário e confirmar `docker ps -a --filter name=hc-lab-` vazio.")
    else:
        prog.append("Nenhuma falha local registrada no momento.")
    retried = []
    for n, hist in history.items():
        if n == EXTERNAL_BLOCKED:
            continue
        if len(hist) > 1 and state.get(n, {}).get("status") == "PASS":
            for prev in hist[:-1]:
                if prev.get("status") != "PASS":
                    retried.append((n, prev, hist[-1]))
    if retried:
        prog.append("\n## Retentativas (transparência)\n")
        for n, prev, cur in retried:
            prog.append(f"- `{n}` falhou no lote (`{prev.get('status')}`: `{str(prev.get('error', ''))[:180]}`) e passou na reexecução individual (`ok={cur.get('ok_lines', 0)}`, `{cur.get('elapsed_s', 0)}s`). O histórico sanitizado preserva ambas as linhas; o status atual usa a última.")
    if pending:
        prog.append("\n## Pendências\n")
        for n in pending:
            prog.append(f"- Executar `{n}` com o runner e confirmar cleanup.")
    prog += ["", "## Regras de segurança do runner", "",
             "- Exclui `85_protobuf` por padrão (execução externa ativa); nunca toca em `hexra-juice` nem nos containers do hub.",
             "- Cada lab roda `smoke-test.sh` com timeout, depois `stop.sh` e fallback `docker compose -p <projeto-do-lab> down --remove-orphans --volumes`.",
             "- O estado persistido contém apenas id, status, rc, duração, contagem de `[OK]`, hash do smoke e erro sanitizado — nunca flags, senhas ou saída bruta.",
             "- Logs completos dos labs ficam em diretório temporário fora do repositório e devem ser descartados/rotacionados.",
             "", "## Próximos passos", "",
             "- Reexecutar falhas individuais e confirmar zero containers `hc-lab-*` remanescentes.",
             "- Manter `docs/LAB_TRAINING_INVENTORY.md` e `docs/TRAINING_DATASETS.md` sincronizados com `scripts/lab_training/build_docs.py`.",
             "- Repetir `kof sec eval --json` e comparar ECE/Brier calibrados (fit apenas no split `lab-calibration`)."]
    (args.out_dir / "LAB_TRAINING_PROGRESS.md").write_text("\n".join(prog) + "\n")

    # ---------------- TRAINING_DATASETS.md ----------------
    ds = ["# Datasets de Treinamento e Avaliação (Lab Training)", "",
          f"> Atualizado em `{now}` (UTC). Fonte canônica: `data/security/lab_training_cases.jsonl` (gerada por `scripts/lab_training/build_training_data.py`) e lista Kof equivalente em `src/kofmind/security/LabTrainingData.kf`.",
          "", "## Procedência e sanitização", "",
          "- Casos derivados de documentação textual dos 66 labs locais (`README.md`/`SOLUTION.md`/`CHALLENGES.md`), sem ler `.env` (600) e sem copiar flags, senhas, chaves ou tokens.",
          "- Cada caso registra `id`, `lab_id`, `split`, `case_type`, `asset`, texto técnico sanitizado, rótulos esperados, `expected_positive`, proveniência e docs de origem.",
          "- Controles benignos/negativos foram incluídos para medir falsos positivos; o dataset não afirma que um lab inteiro é benigno, apenas que aquela amostra representa comportamento legítimo/ruidoso.",
          "- O gabarito autoral de `Eval.kf` (raciocínio, KB, política) é mantido separado do dataset de labs.", "",
          "## Splits estritos por laboratório", "",
          "Um laboratório pertence a exatamente um split; não há compartilhamento de lab entre calibração e holdout (verificado em código e em teste).",
          "", "| Split | Casos | Positivos | Negativos/benignos | Uso |", "|---|---:|---:|---:|---|"]
    uses = {
        "calibration": "Único conjunto usado para ajustar Platt (`SecCalibrator`); nunca usado como holdout.",
        "holdout": "Avaliação independente de raciocínio/calibração e holdout da política; nunca usado no ajuste.",
        "train": "Exemplos de treino da política logística (`secLabPolicyTexts`).",
        "dev": "Reservado para desenvolvimento/inspeção; não entra em ajuste de calibração.",
        "regression": "Regressão futura; não entra em ajuste de calibração.",
    }
    for sp in ("calibration", "holdout", "train", "dev", "regression"):
        n = split_counts.get(sp, 0)
        npos = split_pos.get(sp, 0)
        ds.append(f"| `{sp}` | {n} | {npos} | {n - npos} | {uses[sp]} |")
    ds += ["", f"- Total de casos: **{len(dataset)}**; laboratórios representados: **{len(set(c['lab_id'] for c in dataset))}**.", "",
           "## Regra anti-leakage", "",
           "- O calibrador Platt é ajustado SOMENTE com `SecLabTrainingCase.split == \"calibration\"` e avaliação usa `split == \"holdout\"`.",
           "- O `Eval.kf` calcula `leakage_free` comparando os lab_ids de calibração e holdout; o teste unitário do dataset falha se um lab aparecer em mais de um split.",
           "- Métricas autorais são reportadas antes/depois da calibração apenas para transparência; nenhum caso autoral entra no `fit`.",
           "- Métricas de política em holdout de labs usam o split `holdout`; o treino adiciona apenas casos do split `train`.", "",
           "## Métricas medidas (calibração independente)", ""]
    if eval_data:
        cal = eval_data.get("calibration", {})
        auth = cal.get("authored", {})
        hold = cal.get("lab_holdout", {})
        ds += ["| Conjunto | N | Brier bruto | Brier calibrado | ECE bruto | ECE calibrado |", "|---|---:|---:|---:|---:|---:|",
               f"| Raciocínio autoral (não usado no fit) | {eval_data.get('reasoning', {}).get('cases', '-')} | {auth.get('raw_brier', '-')} | {auth.get('calibrated_brier', '-')} | {auth.get('raw_ece', '-')} | {auth.get('calibrated_ece', '-')} |",
               f"| Holdout de labs (labs exclusivos) | {hold.get('cases', '-')} | {hold.get('raw_brier', '-')} | {hold.get('calibrated_brier', '-')} | {hold.get('raw_ece', '-')} | {hold.get('calibrated_ece', '-')} |",
               "", f"- Ajuste Platt: `a={cal.get('platt_a', '-')}`, `b={cal.get('platt_b', '-')}`, `fit_cases={cal.get('fit_cases', '-')}`, `fit_exact={cal.get('fit_exact', '-')}`, `leakage_free={cal.get('leakage_free', '-')}`.",
               f"- Holdout de labs: `{hold.get('passed', '-')}/{hold.get('cases', '-')}` casos exatos; F1=`{hold.get('f1', '-')}`."]
        lab_pol = eval_data.get("learning", {}).get("lab_holdout", {})
        if lab_pol:
            ds.append(f"- Política em holdout de labs (n={lab_pol.get('count', '-')}): F1 `{lab_pol.get('before', {}).get('f1', '-')}` → `{lab_pol.get('after', {}).get('f1', '-')}`; Brier `{lab_pol.get('before', {}).get('brier', '-')}` → `{lab_pol.get('after', {}).get('brier', '-')}`; acurácia `{lab_pol.get('after', {}).get('accuracy', '-')}`.")
        ds += ["", "> Limitação honesta: o conjunto de calibração/holdout é pequeno e derivado de documentação curada de labs; reduz ECE/Brier de forma mensurável nesses conjuntos, mas não prova calibração universal nem generalização semântica ampla."]
    else:
        ds.append("_Execução de `kof sec eval --json` ainda não incorporada a este documento._")
    ds += ["", "## Reprodutibilidade", "",
           "```bash",
           "python3 scripts/lab_training/build_training_data.py",
           "python3 scripts/lab_training/build_docs.py",
           "kof sec eval --json",
           "python3 scripts/lab_training/run_labs.py --rerun-failed  # somente se houver falha local; usa LAB_SUDO_PASS do ambiente",
           "```", ""]
    (args.out_dir / "TRAINING_DATASETS.md").write_text("\n".join(ds) + "\n")
    print(f"docs gerados: inventory={len(labs)} labs; pass={len(passed)} fail={len(failed)} pending={len(pending)} blocked={len(blocked)}; dataset={len(dataset)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

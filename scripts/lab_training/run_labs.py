#!/usr/bin/env python3
"""Runner de treinamento de laboratórios locais para o Kof-Mind.

- Executa `smoke-test.sh` de cada lab (em ordem, com portas exclusivas por lock).
- Exige privilégio root (via sudo -S, senha em LAB_SUDO_PASS) porque `.env` dos
  labs é 600 root:root e os scripts de validação usam Docker.
- Sempre executa `stop.sh` e garante que containers do projeto do lab sejam
  removidos ao final; nunca toca em containers de outros projetos.
- Persiste estado sanitizado em JSONL (sem flags/segredos) para retomada.
- Logs completos ficam em diretório temporário de trabalho (fora do repo).
"""
from __future__ import annotations

import argparse
import concurrent.futures
import datetime as dt
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import threading
import time
from pathlib import Path

DEFAULT_LABS = Path("/media/luna/umtera/Máquinas CTF/labs")
DEFAULT_STATE = Path("/home/luna/Documentos/kof-mind/docs/lab_training_state.jsonl")
DEFAULT_LOGS = Path("/tmp/opencode/lab-training/logs")
SKIP_DEFAULT = {"85_protobuf"}  # execução concorrente externa; não interferir


def compose_project(lab: Path) -> str:
    f = lab / "docker-compose.yml"
    if not f.exists():
        f = lab / "compose.yml"
    if not f.exists():
        return ""
    text = f.read_text(errors="ignore")
    m = re.search(r"(?m)^name:\s*([^\s#]+)", text)
    if m:
        return m.group(1).strip("'\"")
    return ""


def host_ports(lab: Path) -> list[int]:
    f = lab / "docker-compose.yml"
    if not f.exists():
        return []
    text = f.read_text(errors="ignore")
    out: set[int] = set()
    for m in re.finditer(r"127\.0\.0\.1:(\$\{[A-Z0-9_]+:?-?(\d+)\}|(\d+)):(\d+)", text):
        try:
            out.add(int(m.group(2) or m.group(3)))
        except (TypeError, ValueError):
            pass
    return sorted(out)


def sanitize(text: str, max_len: int = 500) -> str:
    if not text:
        return ""
    text = re.sub(r"hackingclub\{[^}\r\n]+\}", "hackingclub{<REDACTED>}", text)
    text = re.sub(r"(?i)(password|passwd|secret|token|api[_-]?key)\s*[:=]\s*\S+", r"\1=<REDACTED>", text)
    text = re.sub(r"\s+", " ", text).strip()
    return text[:max_len]


def run_cmd(cmd: list[str], cwd: Path, password: str | None, timeout: int, log_path: Path) -> tuple[int, float, str]:
    started = time.monotonic()
    full = list(cmd)
    stdin_data: bytes | None = None
    if os.geteuid() != 0:
        if password is None:
            return 2, 0.0, "LAB_SUDO_PASS ausente e processo não é root"
        full = ["sudo", "-S", "-p", ""] + full
        stdin_data = (password + "\n").encode()
    log_path.parent.mkdir(parents=True, exist_ok=True)
    with open(log_path, "wb") as lf:
        try:
            p = subprocess.run(
                ["timeout", "-k", "15", str(timeout)] + full,
                cwd=str(cwd),
                input=stdin_data,
                stdout=lf,
                stderr=subprocess.STDOUT,
                timeout=timeout + 30,
                check=False,
            )
            rc = p.returncode
        except subprocess.TimeoutExpired:
            rc = 124
    elapsed = round(time.monotonic() - started, 1)
    return rc, elapsed, ""


def cleanup_lab(lab: Path, project: str, password: str | None, logs_dir: Path) -> None:
    if (lab / "stop.sh").exists():
        run_cmd(["./stop.sh"], lab, password, 90, logs_dir / f"{lab.name}.stop.log")
    if project:
        try:
            if os.geteuid() != 0:
                q = subprocess.run(
                    ["sudo", "-S", "-p", "", "docker", "ps", "-aq", "--filter", f"label=com.docker.compose.project={project}"],
                    input=(password or "").encode() + b"\n", capture_output=True, text=True, timeout=30,
                )
            else:
                q = subprocess.run(
                    ["docker", "ps", "-aq", "--filter", f"label=com.docker.compose.project={project}"],
                    capture_output=True, text=True, timeout=30,
                )
            ids = [x.strip() for x in q.stdout.splitlines() if x.strip()]
            if ids:
                # fallback restrito ao projeto deste lab
                run_cmd(["docker", "compose", "-p", project, "down", "--remove-orphans", "--volumes"],
                        lab, password, 120, logs_dir / f"{lab.name}.cleanup.log")
        except Exception:
            pass


def execute_lab(lab: Path, timeout: int, password: str | None, logs_dir: Path,
                port_locks: dict[int, threading.Lock]) -> dict:
    project = compose_project(lab)
    locks = [port_locks[p] for p in host_ports(lab) if p in port_locks]
    locks.sort(key=id)
    for l in locks:
        l.acquire()
    try:
        smoke = lab / "smoke-test.sh"
        log_path = logs_dir / f"{lab.name}.log"
        started_at = dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")
        if not smoke.exists():
            return {"id": lab.name, "status": "BLOCKED", "reason": "smoke-test.sh ausente",
                    "timestamp": started_at, "elapsed_s": 0.0, "ok_lines": 0}
        rc, elapsed, err = run_cmd(["./smoke-test.sh"], lab, password, timeout, log_path)
        raw = log_path.read_text(errors="ignore") if log_path.exists() else ""
        ok_lines = raw.count("[OK]")
        fail_lines = [ln.strip() for ln in raw.splitlines() if "[FALHA]" in ln]
        approved = "APROVADO" in raw[-600:]
        status = "PASS" if rc == 0 and approved else ("FAIL" if rc != 0 else "INCOMPLETE")
        if status != "PASS":
            detail = err or (fail_lines[-1] if fail_lines else (raw.strip().splitlines()[-1] if raw.strip() else f"rc={rc}"))
            detail = sanitize(detail)
        else:
            detail = ""
        return {
            "id": lab.name,
            "status": status,
            "rc": rc,
            "elapsed_s": elapsed,
            "ok_lines": ok_lines,
            "approved": approved,
            "timestamp": started_at,
            "smoke_sha256": hashlib.sha256(smoke.read_bytes()).hexdigest()[:16],
            "error": detail,
        }
    finally:
        cleanup_lab(lab, project, password, logs_dir)
        for l in reversed(locks):
            l.release()


def load_state(path: Path) -> dict[str, dict]:
    out: dict[str, dict] = {}
    if path.exists():
        for ln in path.read_text(errors="ignore").splitlines():
            ln = ln.strip()
            if not ln:
                continue
            try:
                rec = json.loads(ln)
                if rec.get("id"):
                    out[rec["id"]] = rec
            except Exception:
                continue
    return out


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--labs-dir", type=Path, default=DEFAULT_LABS)
    ap.add_argument("--state", type=Path, default=DEFAULT_STATE)
    ap.add_argument("--logs-dir", type=Path, default=DEFAULT_LOGS)
    ap.add_argument("--workers", type=int, default=3)
    ap.add_argument("--timeout", type=int, default=720)
    ap.add_argument("--include", action="append", default=[])
    ap.add_argument("--exclude", action="append", default=[])
    ap.add_argument("--rerun-failed", action="store_true")
    ap.add_argument("--rerun", action="store_true")
    ap.add_argument("--only", action="store_true", help="executa somente --include")
    args = ap.parse_args()

    labs_dir: Path = args.labs_dir
    if not labs_dir.is_dir():
        print(f"ERRO: diretório de labs não encontrado: {labs_dir}", file=sys.stderr)
        return 2
    labs = sorted([p for p in labs_dir.iterdir() if p.is_dir() and (p / "smoke-test.sh").exists()], key=lambda p: p.name)
    excluded = set(SKIP_DEFAULT) | set(args.exclude)
    if args.include:
        included = set(args.include)
        if args.only:
            labs = [p for p in labs if p.name in included]
        else:
            labs = [p for p in labs if p.name in included or p.name not in excluded]
    else:
        labs = [p for p in labs if p.name not in excluded]

    password = os.environ.get("LAB_SUDO_PASS")
    if os.geteuid() != 0 and not password:
        print("ERRO: defina LAB_SUDO_PASS (senha do sudo) ou execute como root", file=sys.stderr)
        return 2
    args.logs_dir.mkdir(parents=True, exist_ok=True)
    args.state.parent.mkdir(parents=True, exist_ok=True)

    state = load_state(args.state)
    pending = []
    skipped = 0
    for lab in labs:
        prev = state.get(lab.name)
        if prev and prev.get("status") == "PASS" and not args.rerun:
            skipped += 1
            continue
        if prev and prev.get("status") == "FAIL" and not args.rerun_failed and not args.rerun:
            skipped += 1
            continue
        pending.append(lab)
    print(f"labs={len(labs)} pending={len(pending)} skipped={skipped} workers={args.workers} state={args.state}", flush=True)

    all_ports: set[int] = set()
    for lab in labs:
        all_ports.update(host_ports(lab))
    port_locks = {p: threading.Lock() for p in all_ports}
    write_lock = threading.Lock()
    done = 0
    passed = 0
    failed = 0

    def task(lab: Path) -> dict:
        try:
            return execute_lab(lab, args.timeout, password, args.logs_dir, port_locks)
        except Exception as e:  # não interromper o lote
            return {"id": lab.name, "status": "ERROR", "error": sanitize(str(e)), "elapsed_s": 0.0,
                    "ok_lines": 0, "approved": False, "timestamp": dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")}

    with concurrent.futures.ThreadPoolExecutor(max_workers=max(1, args.workers)) as ex:
        futs = {ex.submit(task, lab): lab for lab in pending}
        for fut in concurrent.futures.as_completed(futs):
            rec = fut.result()
            with write_lock:
                with open(args.state, "a", encoding="utf-8") as sf:
                    sf.write(json.dumps(rec, ensure_ascii=False) + "\n")
                done += 1
                if rec.get("status") == "PASS":
                    passed += 1
                else:
                    failed += 1
                print(f"[{done}/{len(pending)}] {rec['id']}: {rec['status']} rc={rec.get('rc','-')} "
                      f"ok={rec.get('ok_lines',0)} {rec.get('elapsed_s',0)}s"
                      + (f" | {rec.get('error','')}" if rec.get("error") else ""), flush=True)

    print(f"RESULT labs={len(labs)} skipped={skipped} passed={passed} failed={failed}", flush=True)
    return 0 if failed == 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())

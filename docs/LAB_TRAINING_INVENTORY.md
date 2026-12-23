# Inventário de Laboratórios para Lab Training

> Atualizado em `2026-12-23T01:19:47+00:00` (UTC). Fonte: diretório local de labs + `docs/lab_training_state.jsonl` + `data/security/lab_training_cases.jsonl`.
> **Sem flags/segredos:** `.env` (modo 600) e valores literais nunca são lidos nem copiados para este repositório.
> Os labs são ambientes locais autorizados, publicados somente em `127.0.0.1`; cada execução usa `smoke-test.sh` e finaliza com `stop.sh`.

## Resumo

- Total de laboratórios: **66**
- Classificados no inventário: **66** (66 diretórios; `85_protobuf` é execução externa concorrente)
- Resultado local registrado: **65 PASS**
- Falhas/pendências locais: **0**; sem registro local: **0**
- Externo/não executado por este runner: **85_protobuf** (automação concorrente externa; excluído por padrão)

## Colunas e critérios

- **Tecnologias**: extraídas do `docker-compose.yml`/`compose.yml` (sem credenciais).
- **Categorias**: classificação passiva do aviso do README (categorias técnicas amplas; revisar README/SOLUTION para detalhe).
- **Pré-requisitos**: Docker + Compose, execução root/sudo para ler `.env` 600 e validar containers, portas apenas em loopback.
- **Init/run**: `sudo ./start.sh` gera `.env` local e sobe o lab; `sudo ./smoke-test.sh` valida; `sudo ./stop.sh` remove containers/rede/volumes. O runner `scripts/lab_training/run_labs.py` executa smoke + cleanup e grava estado sanitizado.
- **Dataset**: cada lab aparece em um único split (`calibration`, `holdout`, `train`, `dev`, `regression`) — ver `docs/TRAINING_DATASETS.md`.

## Inventário dos 66 laboratórios

| Lab | Módulo/Dificuldade | Tecnologias | Categorias | Split dataset | Status local | Evidência (hash/ok/seg) |
|---|---|---|---|---|---|---|
| `103_analytics` | M04 / Fácil | apache, php, python, mysql, openssh | xxe, privilege_escalation | `calibration` | **PASS** | `650c05d3b818388b`; ok=6; 7.2s |
| `106_hackhristmas` | M04 / Fácil | apache, php, openssh | injection, traversal, upload | `calibration` | **PASS** | `d8b90751cdaffea3`; ok=6; 21.4s |
| `109_vorfall` | M04 / Fácil | apache, php, python, openssh | access_control, injection, traversal | `calibration` | **PASS** | `7aca6ffe9e39430c`; ok=6; 17.6s |
| `10_pix` | M04 / Médio | apache, php, python, docker, openssh, twig/jinja | injection, ssti, upload, privilege_escalation, secret_exposure | `holdout` | **PASS** | `3f4a8e63cd4cc5db`; ok=9; 134.8s |
| `112_spectrum` | M04 / Fácil | apache, php, python, openssh | injection, privilege_escalation | `calibration` | **PASS** | `59ad761b8d709835`; ok=8; 6.5s |
| `116_evasion` | M04 / Fácil | apache, php, python, openssh | injection, traversal, session, privilege_escalation, secret_exposure | `train` | **PASS** | `b407ddbcc0a41549`; ok=9; 59.4s |
| `119_injection` | M04 / Fácil | python, ruby, docker, openssh | injection, privilege_escalation | `holdout` | **PASS** | `ae05b31f42dc8ae1`; ok=7; 55.1s |
| `122_dmugs` | M04 / Fácil | nginx, php, python, postgres, sqlite, docker, openssh | injection, upload, privilege_escalation | `calibration` | **PASS** | `e4e1442ad3c0be5f`; ok=8; 70.2s |
| `125_one-world` | M04 / Fácil | nginx, node, docker, openssh | injection, ssti, session, privilege_escalation | `holdout` | **PASS** | `a58a13bbce7b336b`; ok=5; 32.6s |
| `12_fly` | M04 / Médio | apache, php, python, java, mysql, docker, openssh | injection, traversal, privilege_escalation, secret_exposure | `train` | **PASS** | `0002231cf93a7dec`; ok=9; 120.5s |
| `131_photography` | M04 / Fácil | apache, php, openssh | deserialization, traversal, upload, privilege_escalation | `train` | **PASS** | `242db51717d3b567`; ok=7; 46.8s |
| `133_poisoning` | M04 / Fácil | apache, php, python, openssh | injection, traversal, privilege_escalation | `holdout` | **PASS** | `9ce45c202fdf3d39`; ok=6; 30.9s |
| `138_fuel` | M04 / Fácil | apache, php, python, java, mysql, openssh | injection | `calibration` | **PASS** | `fc509a5446bf3f53`; ok=8; 12.2s |
| `148_git` | M01 / Médio | nginx, node, python, openssh | injection, session, privilege_escalation, secret_exposure | `holdout` | **PASS** | `3865731f8cce11bd`; ok=6; 5.1s |
| `161_medicated` | M01 / Fácil | apache, docker, openssh | security_misconfig | `holdout` | **PASS** | `3ea991c3465b5c91`; ok=7; 3.7s |
| `164_mark2pdf` | M04 / Fácil | nginx, node, python, postgres, docker, openssh | injection, traversal, secret_exposure | `holdout` | **PASS** | `8b29cd4bb0892ea4`; ok=14; 175.7s |
| `167_paradize` | M04 / Fácil | nginx, php, mysql, openssh | injection, upload, session, privilege_escalation | `train` | **PASS** | `c8c2d03d7bcf9d54`; ok=9; 46.2s |
| `16_lion` | M04 / Fácil | apache, php, python, mysql, openssh | injection, upload | `calibration` | **PASS** | `3e3e91a9d0a3737a`; ok=8; 14.8s |
| `170_convert` | M04 / Fácil | nginx, python, docker, openssh | injection, session, privilege_escalation | `train` | **PASS** | `820aee01bc065f72`; ok=11; 42.1s |
| `174_renderizer` | M04 / Fácil | nginx, python, ruby, openssh, twig/jinja | injection, ssti, jwt, secret_exposure | `holdout` | **PASS** | `8142d6ac20afc50d`; ok=9; 136.7s |
| `177_corp_guardian` | M04 / Fácil | apache, php, python, mysql, docker, openssh, jwt | injection, jwt, privilege_escalation, secret_exposure | `train` | **PASS** | `b75335db311d887f`; ok=18; 28.2s |
| `180_uploader` | M04 / Fácil | apache, php, java, docker, openssh | injection, traversal, privilege_escalation, secret_exposure | `holdout` | **PASS** | `560e179dd577e264`; ok=17; 41.8s |
| `183_software_house` | M04 / Fácil | apache, php, python, mysql, docker, openssh | injection, upload | `calibration` | **PASS** | `1ea3a04ed05d286e`; ok=11; 68.8s |
| `189_kof` | M04 / Fácil | python, sqlite, docker, openssh | container_docker, injection, privilege_escalation | `holdout` | **PASS** | `10b904f6b6e2405f`; ok=11; 29.0s |
| `193_gopher` | M04 / Fácil | nginx, python, docker, openssh, go | injection, traversal, ssrf, privilege_escalation, secret_exposure | `holdout` | **PASS** | `4cf8ccbd5914fc93`; ok=9; 19.9s |
| `198_guardian` | M04 / Fácil | nginx, node, python, mysql, docker, openssh, jwt | injection, jwt, session, privilege_escalation | `train` | **PASS** | `5fa9afd174f69e58`; ok=9; 25.1s |
| `201_obfuscated` | M01 / Fácil | node, openssh | injection, privilege_escalation | `train` | **PASS** | `9012bff181f85d62`; ok=7; 4.7s |
| `207_asm` | M01 / Fácil | nginx, node | injection | `train` | **PASS** | `979d6447ee77f75c`; ok=9; 20.3s |
| `218_mega_finance` | M01 / Fácil | nginx, python, openssh | injection, privilege_escalation, secret_exposure | `train` | **PASS** | `f868f5862882ada9`; ok=7; 4.5s |
| `21_ide` | M04 / Médio | apache, php, python, docker, openssh | injection, secret_exposure | `train` | **PASS** | `3bc7de49926c9572`; ok=9; 33.3s |
| `224_snake_plus` | M01 / Fácil | nginx, node, docker, openssh | injection | `train` | **PASS** | `3a43a3906677f691`; ok=6; 3.5s |
| `22_rabbit` | M04 / Médio | apache, python, java, docker, openssh | injection, upload, privilege_escalation, secret_exposure | `dev` | **PASS** | `217dfdc296c475f9`; ok=9; 55.9s |
| `24_bankhi` | M04 / Médio | apache, php, node, python, sqlite, docker, openssh, jwt | injection, xss, upload, jwt, session, privilege_escalation, secret_exposure | `calibration` | **PASS** | `4a20017c1f35af23`; ok=9; 49.9s |
| `263_retro` | M04 / Fácil | nginx, python, sqlite, docker, openssh, jwt | access_control, injection, jwt, privilege_escalation, secret_exposure | `calibration` | **PASS** | `8894830e9c46e62b`; ok=9; 76.0s |
| `26_calc` | M04 / Fácil | apache, php, node, python, openssh | injection, session, privilege_escalation, secret_exposure | `dev` | **PASS** | `93a63a8aefa48fbd`; ok=5; 11.5s |
| `288_flow` | M04 / Fácil | nginx, python, docker, openssh | privilege_escalation | `dev` | **PASS** | `b3a865bd6d845670`; ok=6; 8.7s |
| `28_vaccinate` | M04 / Médio | apache, nginx, php, python, docker, openssh, go | injection, secret_exposure | `calibration` | **PASS** | `2624fee27ab73f69`; ok=9; 98.7s |
| `291_newcorp` | M04 / Fácil | apache, php, python, sqlite, docker, openssh | injection, traversal, privilege_escalation, secret_exposure | `holdout` | **PASS** | `7b8f703547981971`; ok=8; 10.8s |
| `294_reborn` | M04 / Fácil | apache, php, python, mysql, docker, openssh | injection, privilege_escalation, secret_exposure | `dev` | **PASS** | `69b92a58e258c504`; ok=8; 14.9s |
| `29_cache` | M04 / Fácil | apache, php, python, mysql, redis, docker, openssh | injection, upload | `calibration` | **PASS** | `9f220d0abd79643d`; ok=6; 4.6s |
| `300_webflow` | M04 / Fácil | nginx, php, python, sqlite, docker, openssh, go | privilege_escalation, secret_exposure | `dev` | **PASS** | `1d3cc66ba14a7a64`; ok=11; 17.4s |
| `306_neo-cosmos` | M04 / Fácil | nginx, python, sqlite, docker, openssh | injection, privilege_escalation, secret_exposure | `dev` | **PASS** | `b3ba3e6f336d3288`; ok=8; 36.1s |
| `309_logs` | M04 / Fácil | apache, php, python, sqlite, docker, openssh, jwt | container_docker, injection, traversal, jwt, secret_exposure | `holdout` | **PASS** | `39f2b98154a0a2c1`; ok=7; 30.3s |
| `30_dosky` | M04 / Médio | python, sqlite, docker, openssh, twig/jinja | injection, ssti, secret_exposure | `dev` | **PASS** | `109eca5fa8e0a563`; ok=9; 65.8s |
| `312_dodo` | M04 / Fácil | nginx, python, postgres, docker, openssh | injection, privilege_escalation, secret_exposure | `dev` | **PASS** | `5dbaf3b96511dfef`; ok=7; 91.0s |
| `316_telecom` | M04 / Fácil | apache, nginx, python, docker, openssh | injection, upload, secret_exposure | `dev` | **PASS** | `335aa39ae9279953`; ok=8; 26.8s |
| `319_anomaly` | M04 / Fácil | nginx, python, postgres, docker, openssh, jwt | jwt, privilege_escalation, secret_exposure | `dev` | **PASS** | `6a000d3095cbc542`; ok=9; 45.4s |
| `322_discovery` | M04 / Fácil | nginx, node, java, mongodb, docker, openssh | injection, privilege_escalation, secret_exposure | `regression` | **PASS** | `b427009bea84bf58`; ok=10; 119.2s |
| `325_pharmacy` | M04 / Fácil | node, python, docker, jwt | access_control, deserialization, injection, upload, privilege_escalation, secret_exposure | `calibration` | **PASS** | `4583e641a7cdac36`; ok=8; 31.7s |
| `328_mirror` | M04 / Fácil | apache, php, node, python, mysql, docker, openssh | injection, ssrf, secret_exposure | `regression` | **PASS** | `18f6d5724bcb4c8a`; ok=10; 82.9s |
| `331_tridente` | M04 / Fácil | nginx, python, redis, docker, openssh | deserialization, websocket, injection, session, privilege_escalation | `calibration` | **PASS** | `f91e0e0796b2509c`; ok=9; 86.3s |
| `345_gantry` | M04 / Fácil | python, docker, openssh | prompt_injection, privilege_escalation | `regression` | **PASS** | `87782836eb26d0a3`; ok=8; 220.6s |
| `348_ludus` | M04 / Fácil | node, python, java, docker, openssh, jwt | prompt_injection, injection, secret_exposure | `calibration` | **PASS** | `8aa68e8e33ae3d03`; ok=10; 236.0s |
| `37_editor` | M04 / Fácil | node, python, openssh | security_misconfig | `calibration` | **PASS** | `fea8685334d3c13d`; ok=6; 24.9s |
| `39_devops` | M04 / Fácil | nginx, python | privilege_escalation | `calibration` | **PASS** | `a9a9143d092ef97a`; ok=4; 5.8s |
| `46_iam` | M04 / Fácil | apache, python, mysql, openssh | cloud_metadata, ssrf, privilege_escalation, secret_exposure | `calibration` | **PASS** | `c0638c00d182d954`; ok=7; 8.5s |
| `50_logic` | M04 / Médio | python, java, redis, docker, openssh | injection, traversal, session, privilege_escalation, secret_exposure | `holdout` | **PASS** | `03b298c9acb94ef6`; ok=8; 63.4s |
| `51_quarkus` | M04 / Médio | apache, php, python, java, docker | injection, traversal, ssrf, upload, privilege_escalation, secret_exposure | `regression` | **PASS** | `e7bd15ff3dde970a`; ok=9; 93.4s |
| `68_forum` | M04 / Fácil | apache, php, python, mysql, docker, openssh | container_docker, secret_exposure | `regression` | **PASS** | `87e2db0671642e69`; ok=7; 6.9s |
| `71_wallet` | M04 / Fácil | apache, php, python, mysql, docker, openssh, jwt | injection, rfi, xxe, secret_exposure | `calibration` | **PASS** | `da128eb3b8e225c6`; ok=8; 10.6s |
| `78_raw` | M04 / Médio | python, sqlite, docker, openssh, twig/jinja | injection, ssti, privilege_escalation, secret_exposure | `regression` | **PASS** | `0fd0704d6aa8c8f2`; ok=9; 74.4s |
| `82_ship` | M04 / Médio | apache, nginx, php, python, sqlite, docker, openssh, jwt | access_control, container_docker, http_cache, injection, ssrf, privilege_escalation, secret_exposure | `calibration` | **PASS** | `a1ec3092b7d47493`; ok=9; 75.9s |
| `85_protobuf` | M04 / Médio | nginx, python, mysql, sqlite, redis, docker, openssh, jwt | injection, secret_exposure | `regression` | **EXTERNO** | execução concorrente externa; runner exclui e não interfere |
| `8_reader` | M04 / Fácil | apache, php, python, openssh | injection, traversal, ssrf, privilege_escalation | `regression` | **PASS** | `35b4d8524c706075`; ok=8; 3.4s |
| `90_cyborg` | M04 / Fácil | apache, php, python | injection, traversal, privilege_escalation | `regression` | **PASS** | `ff7d43879fc1540c`; ok=4; 11.5s |
| `97_math` | M04 / Fácil | apache, php, node, python, openssh | injection, secret_exposure | `regression` | **PASS** | `eab33888888f41d2`; ok=6; 14.8s |

## Detalhe operacional por laboratório

### `103_analytics` — Lab 103 — Analytics (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: apache, php, python, mysql, openssh
- **Cenário documentado (sanitizado):** XXE XML external entity; SUID sudo NOPASSWD escalacao de privilegios.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-103-analytics`; portas loopback: 21103, 22103.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `calibration`; status local **PASS**; evidência: `650c05d3b818388b`; ok=6; 7.2s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/103_analytics/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `106_hackhristmas` — Lab 106 — Hackhristmas (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: apache, php, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; LFI path traversal; upload irrestrito de webshell.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-106-hackhristmas`; portas loopback: 21106, 22106.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `calibration`; status local **PASS**; evidência: `d8b90751cdaffea3`; ok=6; 21.4s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/106_hackhristmas/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `109_vorfall` — Lab 109 — Vorfall (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: apache, php, python, openssh
- **Cenário documentado (sanitizado):** BOLA/IDOR broken access control; SQL injection command injection RCE; LFI path traversal.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-109-vorfall`; portas loopback: 2385, 21109, 22109, 24109, 24409.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `calibration`; status local **PASS**; evidência: `7aca6ffe9e39430c`; ok=6; 17.6s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/109_vorfall/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `10_pix` — Lab 10 — PIX (M04 / Médio)

- **Classificação:** M04 / Médio; tecnologias: apache, php, python, docker, openssh, twig/jinja
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; SSTI template injection Jinja/Twig; upload irrestrito de webshell; SUID sudo NOPASSWD escalacao de privilegios; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-10-pix`; portas loopback: 21110, 21210, 22210.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `holdout`; status local **PASS**; evidência: `3f4a8e63cd4cc5db`; ok=9; 134.8s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/10_pix/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `112_spectrum` — Lab 112 — Spectrum (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: apache, php, python, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; SUID sudo NOPASSWD escalacao de privilegios.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-112-spectrum`; portas loopback: 21112, 22112.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `calibration`; status local **PASS**; evidência: `59ad761b8d709835`; ok=8; 6.5s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/112_spectrum/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `116_evasion` — Lab 116 — Evasion (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: apache, php, python, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; LFI path traversal; cookie de sessao; SUID sudo NOPASSWD escalacao de privilegios; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-116-evasion`; portas loopback: 21116, 22116.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `train`; status local **PASS**; evidência: `b407ddbcc0a41549`; ok=9; 59.4s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/116_evasion/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `119_injection` — Lab 119 — Injection (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: python, ruby, docker, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; SUID sudo NOPASSWD escalacao de privilegios.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-119-injection`; portas loopback: 21119, 22119.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `holdout`; status local **PASS**; evidência: `ae05b31f42dc8ae1`; ok=7; 55.1s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/119_injection/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `122_dmugs` — Lab 122 — Dmugs (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: nginx, php, python, postgres, sqlite, docker, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; upload irrestrito de webshell; SUID sudo NOPASSWD escalacao de privilegios.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-122-dmugs`; portas loopback: 21122, 21300, 21500, 22122.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `calibration`; status local **PASS**; evidência: `e4e1442ad3c0be5f`; ok=8; 70.2s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/122_dmugs/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `125_one-world` — Lab 125 — One World (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: nginx, node, docker, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; SSTI template injection Jinja/Twig; cookie de sessao; SUID sudo NOPASSWD escalacao de privilegios.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-125-oneworld`; portas loopback: 21125, 22125.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `holdout`; status local **PASS**; evidência: `a58a13bbce7b336b`; ok=5; 32.6s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/125_one-world/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `12_fly` — Lab 12 — Fly (M04 / Médio)

- **Classificação:** M04 / Médio; tecnologias: apache, php, python, java, mysql, docker, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; LFI path traversal; SUID sudo NOPASSWD escalacao de privilegios; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-12-fly`; portas loopback: 21212, 22212, 28080, 28443, 29990.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `train`; status local **PASS**; evidência: `0002231cf93a7dec`; ok=9; 120.5s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/12_fly/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `131_photography` — Lab 131 — Photography (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: apache, php, openssh
- **Cenário documentado (sanitizado):** desserializacao insegura com PHAR/pickle; LFI path traversal; upload irrestrito de webshell; SUID sudo NOPASSWD escalacao de privilegios.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-131-photography`; portas loopback: 21131, 22131.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `train`; status local **PASS**; evidência: `242db51717d3b567`; ok=7; 46.8s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/131_photography/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `133_poisoning` — Lab 133 — Poisoning (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: apache, php, python, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; LFI path traversal; SUID sudo NOPASSWD escalacao de privilegios.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-133-poisoning`; portas loopback: 21133, 22133.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `holdout`; status local **PASS**; evidência: `9ce45c202fdf3d39`; ok=6; 30.9s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/133_poisoning/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `138_fuel` — Lab 138 — Fuel (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: apache, php, python, java, mysql, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-138-fuel`; portas loopback: 21080, 21138, 21808, 22138.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `calibration`; status local **PASS**; evidência: `fc509a5446bf3f53`; ok=8; 12.2s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/138_fuel/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `148_git` — Lab 148 — Git (M01 / Médio)

- **Classificação:** M01 / Médio; tecnologias: nginx, node, python, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; cookie de sessao; SUID sudo NOPASSWD escalacao de privilegios; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-148-git`; portas loopback: 21248, 22248.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `holdout`; status local **PASS**; evidência: `3865731f8cce11bd`; ok=6; 5.1s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/148_git/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `161_medicated` — Lab 161 — Medicated (M01 / Fácil)

- **Classificação:** M01 / Fácil; tecnologias: apache, docker, openssh
- **Cenário documentado (sanitizado):** security_misconfig.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-161-medicated`; portas loopback: 21161, 22161.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `holdout`; status local **PASS**; evidência: `3ea991c3465b5c91`; ok=7; 3.7s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/161_medicated/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `164_mark2pdf` — Lab 164 — Mark2PDF (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: nginx, node, python, postgres, docker, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; LFI path traversal; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-164-mark2pdf`; portas loopback: 21164, 22164, 54464.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `holdout`; status local **PASS**; evidência: `8b29cd4bb0892ea4`; ok=14; 175.7s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/164_mark2pdf/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `167_paradize` — Lab 167 — Paradize (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: nginx, php, mysql, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; upload irrestrito de webshell; cookie de sessao; SUID sudo NOPASSWD escalacao de privilegios.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-167-paradize`; portas loopback: 21167, 22167.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `train`; status local **PASS**; evidência: `c8c2d03d7bcf9d54`; ok=9; 46.2s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/167_paradize/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `16_lion` — Lab 16 — Lion (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: apache, php, python, mysql, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; upload irrestrito de webshell.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-16-lion`; portas loopback: 21116, 21216, 22216, 33016.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `calibration`; status local **PASS**; evidência: `3e3e91a9d0a3737a`; ok=8; 14.8s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/16_lion/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `170_convert` — Lab 170 — Convert (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: nginx, python, docker, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; cookie de sessao; SUID sudo NOPASSWD escalacao de privilegios.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-170-convert`; portas loopback: 21170, 22170.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `train`; status local **PASS**; evidência: `820aee01bc065f72`; ok=11; 42.1s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/170_convert/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `174_renderizer` — Lab 174 — Renderizer (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: nginx, python, ruby, openssh, twig/jinja
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; SSTI template injection Jinja/Twig; JWT token alg none; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-174-renderizer`; portas loopback: 21174, 22174.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `holdout`; status local **PASS**; evidência: `8142d6ac20afc50d`; ok=9; 136.7s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/174_renderizer/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `177_corp_guardian` — Lab 177 — Corp Guardian (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: apache, php, python, mysql, docker, openssh, jwt
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; JWT token alg none; SUID sudo NOPASSWD escalacao de privilegios; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-177-corp-guardian`; portas loopback: 21177, 22177.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `train`; status local **PASS**; evidência: `b75335db311d887f`; ok=18; 28.2s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/177_corp_guardian/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `180_uploader` — Lab 180 — Uploader (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: apache, php, java, docker, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; LFI path traversal; SUID sudo NOPASSWD escalacao de privilegios; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-180-uploader`; portas loopback: 21180, 21800, 22180.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `holdout`; status local **PASS**; evidência: `560e179dd577e264`; ok=17; 41.8s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/180_uploader/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `183_software_house` — Lab 183 — Software House (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: apache, php, python, mysql, docker, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; upload irrestrito de webshell.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-183-software-house`; portas loopback: 21183, 22183.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `calibration`; status local **PASS**; evidência: `1ea3a04ed05d286e`; ok=11; 68.8s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/183_software_house/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `189_kof` — Lab 189 — KOF (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: python, sqlite, docker, openssh
- **Cenário documentado (sanitizado):** Docker chroot container escape; SQL injection command injection RCE; SUID sudo NOPASSWD escalacao de privilegios.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-189-kof`; portas loopback: 21189, 22189.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `holdout`; status local **PASS**; evidência: `10b904f6b6e2405f`; ok=11; 29.0s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/189_kof/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `193_gopher` — Lab 193 — Gopher (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: nginx, python, docker, openssh, go
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; LFI path traversal; SSRF server-side request; SUID sudo NOPASSWD escalacao de privilegios; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-193-gopher`; portas loopback: 21193, 21393, 22193.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `holdout`; status local **PASS**; evidência: `4cf8ccbd5914fc93`; ok=9; 19.9s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/193_gopher/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `198_guardian` — Lab 198 — Guardian (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: nginx, node, python, mysql, docker, openssh, jwt
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; JWT token alg none; cookie de sessao; SUID sudo NOPASSWD escalacao de privilegios.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-198-guardian`; portas loopback: 21198, 22198.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `train`; status local **PASS**; evidência: `5fa9afd174f69e58`; ok=9; 25.1s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/198_guardian/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `201_obfuscated` — Lab 201 — Obfuscated (M01 / Fácil)

- **Classificação:** M01 / Fácil; tecnologias: node, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; SUID sudo NOPASSWD escalacao de privilegios.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-201-obfuscated`; portas loopback: 21201, 22201.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `train`; status local **PASS**; evidência: `9012bff181f85d62`; ok=7; 4.7s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/201_obfuscated/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `207_asm` — Lab 207 — ASM (M01 / Fácil)

- **Classificação:** M01 / Fácil; tecnologias: nginx, node
- **Cenário documentado (sanitizado):** SQL injection command injection RCE.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-207-asm`; portas loopback: 21207.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `train`; status local **PASS**; evidência: `979d6447ee77f75c`; ok=9; 20.3s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/207_asm/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `218_mega_finance` — Lab 218 — Mega Finance (M01 / Fácil)

- **Classificação:** M01 / Fácil; tecnologias: nginx, python, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; SUID sudo NOPASSWD escalacao de privilegios; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-218-megafinance`; portas loopback: 21218, 22218.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `train`; status local **PASS**; evidência: `f868f5862882ada9`; ok=7; 4.5s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/218_mega_finance/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `21_ide` — Lab 21 — IDE (M04 / Médio)

- **Classificação:** M04 / Médio; tecnologias: apache, php, python, docker, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-21-ide`; portas loopback: 21121, 21221, 22221.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `train`; status local **PASS**; evidência: `3bc7de49926c9572`; ok=9; 33.3s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/21_ide/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `224_snake_plus` — Lab 224 — Snake Plus (M01 / Fácil)

- **Classificação:** M01 / Fácil; tecnologias: nginx, node, docker, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-224-snakeplus`; portas loopback: 21224, 22224.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `train`; status local **PASS**; evidência: `3a43a3906677f691`; ok=6; 3.5s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/224_snake_plus/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `22_rabbit` — Lab 22 — Rabbit (M04 / Médio)

- **Classificação:** M04 / Médio; tecnologias: apache, python, java, docker, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; upload irrestrito de webshell; SUID sudo NOPASSWD escalacao de privilegios; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-22-rabbit`; portas loopback: 21222, 28161.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `dev`; status local **PASS**; evidência: `217dfdc296c475f9`; ok=9; 55.9s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/22_rabbit/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `24_bankhi` — Lab 24 — BankHi (M04 / Médio)

- **Classificação:** M04 / Médio; tecnologias: apache, php, node, python, sqlite, docker, openssh, jwt
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; XSS cross-site scripting; upload irrestrito de webshell; JWT token alg none; cookie de sessao; SUID sudo NOPASSWD escalacao de privilegios; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-24-bankhi`; portas loopback: 21124, 21224, 22224.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `calibration`; status local **PASS**; evidência: `4a20017c1f35af23`; ok=9; 49.9s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/24_bankhi/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `263_retro` — Lab 263 — Retro (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: nginx, python, sqlite, docker, openssh, jwt
- **Cenário documentado (sanitizado):** BOLA/IDOR broken access control; SQL injection command injection RCE; JWT token alg none; SUID sudo NOPASSWD escalacao de privilegios; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-263-retro`; portas loopback: 21263, 22263.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `calibration`; status local **PASS**; evidência: `8894830e9c46e62b`; ok=9; 76.0s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/263_retro/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `26_calc` — Lab 26 — Calc (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: apache, php, node, python, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; cookie de sessao; SUID sudo NOPASSWD escalacao de privilegios; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-26-calc`; portas loopback: 21226, 22226.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `dev`; status local **PASS**; evidência: `93a63a8aefa48fbd`; ok=5; 11.5s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/26_calc/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `288_flow` — Lab 288 — Flow (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: nginx, python, docker, openssh
- **Cenário documentado (sanitizado):** SUID sudo NOPASSWD escalacao de privilegios.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-288-flow`; portas loopback: 21288, 22288.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `dev`; status local **PASS**; evidência: `b3a865bd6d845670`; ok=6; 8.7s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/288_flow/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `28_vaccinate` — Lab 28 — Vaccinate (M04 / Médio)

- **Classificação:** M04 / Médio; tecnologias: apache, nginx, php, python, docker, openssh, go
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-28-vaccinate`; portas loopback: 21128, 21228, 22228.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `calibration`; status local **PASS**; evidência: `2624fee27ab73f69`; ok=9; 98.7s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/28_vaccinate/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `291_newcorp` — Lab 291 — NewCorp (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: apache, php, python, sqlite, docker, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; LFI path traversal; SUID sudo NOPASSWD escalacao de privilegios; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-291-newcorp`; portas loopback: 21291, 22291.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `holdout`; status local **PASS**; evidência: `7b8f703547981971`; ok=8; 10.8s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/291_newcorp/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `294_reborn` — Lab 294 — Reborn (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: apache, php, python, mysql, docker, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; SUID sudo NOPASSWD escalacao de privilegios; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-294-reborn`; portas loopback: 21294, 22294.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `dev`; status local **PASS**; evidência: `69b92a58e258c504`; ok=8; 14.9s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/294_reborn/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `29_cache` — Lab 29 — Cache (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: apache, php, python, mysql, redis, docker, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; upload irrestrito de webshell.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-29-cache`; portas loopback: 21129, 21229, 22229, 26378, 26379, 33029.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `calibration`; status local **PASS**; evidência: `9f220d0abd79643d`; ok=6; 4.6s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/29_cache/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `300_webflow` — Lab 300 — WebFlow (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: nginx, php, python, sqlite, docker, openssh, go
- **Cenário documentado (sanitizado):** SUID sudo NOPASSWD escalacao de privilegios; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-300-webflow`; portas loopback: 21300, 21301, 22300.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `dev`; status local **PASS**; evidência: `1d3cc66ba14a7a64`; ok=11; 17.4s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/300_webflow/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `306_neo-cosmos` — Lab 306 — Neo Cosmos (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: nginx, python, sqlite, docker, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; SUID sudo NOPASSWD escalacao de privilegios; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-306-neocosmos`; portas loopback: 21306, 22306.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `dev`; status local **PASS**; evidência: `b3ba3e6f336d3288`; ok=8; 36.1s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/306_neo-cosmos/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `309_logs` — Lab 309 — Logs (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: apache, php, python, sqlite, docker, openssh, jwt
- **Cenário documentado (sanitizado):** Docker chroot container escape; SQL injection command injection RCE; LFI path traversal; JWT token alg none; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-309-logs`; portas loopback: 21309, 22309.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `holdout`; status local **PASS**; evidência: `39f2b98154a0a2c1`; ok=7; 30.3s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/309_logs/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `30_dosky` — Lab 30 — Dosky (M04 / Médio)

- **Classificação:** M04 / Médio; tecnologias: python, sqlite, docker, openssh, twig/jinja
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; SSTI template injection Jinja/Twig; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-30-dosky`; portas loopback: 10515, 21230, 22230.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `dev`; status local **PASS**; evidência: `109eca5fa8e0a563`; ok=9; 65.8s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/30_dosky/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `312_dodo` — Lab 312 — Dodo (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: nginx, python, postgres, docker, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; SUID sudo NOPASSWD escalacao de privilegios; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-312-dodo`; portas loopback: 21312, 21513, 21514, 22312.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `dev`; status local **PASS**; evidência: `5dbaf3b96511dfef`; ok=7; 91.0s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/312_dodo/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `316_telecom` — Lab 316 — Telecom (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: apache, nginx, python, docker, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; upload irrestrito de webshell; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-316-telecom`; portas loopback: 21316, 22316.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `dev`; status local **PASS**; evidência: `335aa39ae9279953`; ok=8; 26.8s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/316_telecom/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `319_anomaly` — Lab 319 — Anomaly (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: nginx, python, postgres, docker, openssh, jwt
- **Cenário documentado (sanitizado):** JWT token alg none; SUID sudo NOPASSWD escalacao de privilegios; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-319-anomaly`; portas loopback: 21319, 22319, 25432, 26543, 28000, 28443.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `dev`; status local **PASS**; evidência: `6a000d3095cbc542`; ok=9; 45.4s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/319_anomaly/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `322_discovery` — Lab 322 — Discovery (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: nginx, node, java, mongodb, docker, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; SUID sudo NOPASSWD escalacao de privilegios; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-322-discovery`; portas loopback: 21322, 22322, 27017.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `regression`; status local **PASS**; evidência: `b427009bea84bf58`; ok=10; 119.2s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/322_discovery/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `325_pharmacy` — Lab 325 — Pharmacy (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: node, python, docker, jwt
- **Cenário documentado (sanitizado):** BOLA/IDOR broken access control; desserializacao insegura com PHAR/pickle; SQL injection command injection RCE; upload irrestrito de webshell; SUID sudo NOPASSWD escalacao de privilegios; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-325-pharmacy`; portas loopback: 21325.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `calibration`; status local **PASS**; evidência: `4583e641a7cdac36`; ok=8; 31.7s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/325_pharmacy/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `328_mirror` — Lab 328 — Mirror (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: apache, php, node, python, mysql, docker, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; SSRF server-side request; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-328-mirror`; portas loopback: 21328, 22328, 23328.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `regression`; status local **PASS**; evidência: `18f6d5724bcb4c8a`; ok=10; 82.9s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/328_mirror/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `331_tridente` — Lab 331 — Tridente (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: nginx, python, redis, docker, openssh
- **Cenário documentado (sanitizado):** desserializacao insegura com PHAR/pickle; WebSocket handshake sem Origin; SQL injection command injection RCE; cookie de sessao; SUID sudo NOPASSWD escalacao de privilegios.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-331-tridente`; portas loopback: 21331, 22331.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `calibration`; status local **PASS**; evidência: `f91e0e0796b2509c`; ok=9; 86.3s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/331_tridente/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `345_gantry` — Lab 345 — Gantry (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: python, docker, openssh
- **Cenário documentado (sanitizado):** prompt injection em assistente LLM com system prompt; SUID sudo NOPASSWD escalacao de privilegios.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-345-gantry`; portas loopback: 21345, 22345.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `regression`; status local **PASS**; evidência: `87782836eb26d0a3`; ok=8; 220.6s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/345_gantry/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `348_ludus` — Lab 348 — Ludus (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: node, python, java, docker, openssh, jwt
- **Cenário documentado (sanitizado):** prompt injection em assistente LLM com system prompt; SQL injection command injection RCE; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-348-ludus`; portas loopback: 21348, 22348.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `calibration`; status local **PASS**; evidência: `8aa68e8e33ae3d03`; ok=10; 236.0s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/348_ludus/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `37_editor` — Lab 37 — Editor (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: node, python, openssh
- **Cenário documentado (sanitizado):** security_misconfig.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-37-editor`; portas loopback: 21137, 21237, 22237, 41337.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `calibration`; status local **PASS**; evidência: `fea8685334d3c13d`; ok=6; 24.9s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/37_editor/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `39_devops` — Lab 39 — DevOps (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: nginx, python
- **Cenário documentado (sanitizado):** SUID sudo NOPASSWD escalacao de privilegios.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-39-devops`; portas loopback: 21239.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `calibration`; status local **PASS**; evidência: `a9a9143d092ef97a`; ok=4; 5.8s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/39_devops/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `46_iam` — Lab 46 — IAM (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: apache, python, mysql, openssh
- **Cenário documentado (sanitizado):** cloud metadata IMDS 169.254.169.254; SSRF server-side request; SUID sudo NOPASSWD escalacao de privilegios; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-46-iam`; portas loopback: 21146, 21246, 22246, 24139, 24446, 31446, 33046.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `calibration`; status local **PASS**; evidência: `c0638c00d182d954`; ok=7; 8.5s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/46_iam/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `50_logic` — Lab 50 — Logic (M04 / Médio)

- **Classificação:** M04 / Médio; tecnologias: python, java, redis, docker, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; LFI path traversal; cookie de sessao; SUID sudo NOPASSWD escalacao de privilegios; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-50-logic`; portas loopback: 21150, 22250, 27001.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `holdout`; status local **PASS**; evidência: `03b298c9acb94ef6`; ok=8; 63.4s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/50_logic/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `51_quarkus` — Lab 51 — Quarkus (M04 / Médio)

- **Classificação:** M04 / Médio; tecnologias: apache, php, python, java, docker
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; LFI path traversal; SSRF server-side request; upload irrestrito de webshell; SUID sudo NOPASSWD escalacao de privilegios; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-51-quarkus`; portas loopback: 21251, 28051, 28081.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `regression`; status local **PASS**; evidência: `e7bd15ff3dde970a`; ok=9; 93.4s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/51_quarkus/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `68_forum` — Lab 68 — Forum (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: apache, php, python, mysql, docker, openssh
- **Cenário documentado (sanitizado):** Docker chroot container escape; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-68-forum`; portas loopback: 21268, 22268.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `regression`; status local **PASS**; evidência: `87e2db0671642e69`; ok=7; 6.9s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/68_forum/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `71_wallet` — Lab 71 — Wallet (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: apache, php, python, mysql, docker, openssh, jwt
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; RFI remote file inclusion; XXE XML external entity; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-71-wallet`; portas loopback: 21271, 22271.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `calibration`; status local **PASS**; evidência: `da128eb3b8e225c6`; ok=8; 10.6s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/71_wallet/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `78_raw` — Lab 78 — RAW (M04 / Médio)

- **Classificação:** M04 / Médio; tecnologias: python, sqlite, docker, openssh, twig/jinja
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; SSTI template injection Jinja/Twig; SUID sudo NOPASSWD escalacao de privilegios; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-78-raw`; portas loopback: 21278, 22278.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `regression`; status local **PASS**; evidência: `0fd0704d6aa8c8f2`; ok=9; 74.4s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/78_raw/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `82_ship` — Lab 82 — Ship (M04 / Médio)

- **Classificação:** M04 / Médio; tecnologias: apache, nginx, php, python, sqlite, docker, openssh, jwt
- **Cenário documentado (sanitizado):** BOLA/IDOR broken access control; Docker chroot container escape; web cache poisoning request smuggling; SQL injection command injection RCE; SSRF server-side request; SUID sudo NOPASSWD escalacao de privilegios; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-82-ship`; portas loopback: 21282, 22282.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `calibration`; status local **PASS**; evidência: `a1ec3092b7d47493`; ok=9; 75.9s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/82_ship/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `85_protobuf` — Lab 85 — Protobuf (M04 / Médio)

- **Classificação:** M04 / Médio; tecnologias: nginx, python, mysql, sqlite, redis, docker, openssh, jwt
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-85-protobuf`; portas loopback: 21285, 22285, 28085.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `regression`; status local **EXTERNO**; evidência: execução concorrente externa; runner exclui e não interfere.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/85_protobuf/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `8_reader` — Lab 8 — Reader (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: apache, php, python, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; LFI path traversal; SSRF server-side request; SUID sudo NOPASSWD escalacao de privilegios.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-8-reader`; portas loopback: 21208, 22208.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `regression`; status local **PASS**; evidência: `35b4d8524c706075`; ok=8; 3.4s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/8_reader/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `90_cyborg` — Lab 90 — Cyborg (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: apache, php, python
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; LFI path traversal; SUID sudo NOPASSWD escalacao de privilegios.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-90-cyborg`; portas loopback: 21290.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `regression`; status local **PASS**; evidência: `ff7d43879fc1540c`; ok=4; 11.5s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/90_cyborg/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.

### `97_math` — Lab 97 — Math (M04 / Fácil)

- **Classificação:** M04 / Fácil; tecnologias: apache, php, node, python, openssh
- **Cenário documentado (sanitizado):** SQL injection command injection RCE; credenciais e token expostos.
- **Pré-requisitos:** Docker/Compose; root/sudo; loopback; projeto Compose `hc-lab-97-math`; portas loopback: 21297, 22297.
- **Init/run:** `start.sh` (flags locais em `.env` 600) → `smoke-test.sh` → `stop.sh`.
- **Treinamento/status:** split `regression`; status local **PASS**; evidência: `eab33888888f41d2`; ok=6; 14.8s.
- **Fonte:** `/media/luna/umtera/Máquinas CTF/labs/97_math/README.md` (e `SOLUTION.md`/`CHALLENGES.md` quando existirem); valores sensíveis nunca copiados.


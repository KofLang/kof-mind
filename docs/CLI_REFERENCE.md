# Kof-Mind CLI Reference

Atualizado em 22/12/2026. Cobre a **CLI simplificada** (wrapper `bin/kof`),
os **comandos antigos preservados** (`kof run src/Main.kf --security ...`) e o
**runtime Kof 0.8.1**.

---

## 1. Instalação e PATH

O runtime Kof 0.8.1 não possui subcomandos de projeto (`kof sec ...` retorna
`unknown: sec`). A solução é um wrapper leve em Bash:

```text
/home/luna/Documentos/kof-mind/bin/kof          # wrapper versionado no repo
~/.local/bin/kof -> .../kof-mind/bin/kof        # symlink instalado no PATH
~/.local/share/bash-completion/completions/kof  # autocomplete Bash
~/.local/share/zsh/site-functions/_kof            # autocomplete Zsh
~/.config/fish/completions/kof.fish               # autocomplete Fish
```

Instalar/atualizar o symlink e os autocompletes Bash/Zsh/Fish (não altera o
runtime Kof nem o estado em `~/.kofmind`; diretórios sobrescrevíveis por
`KOFMIND_CLI_*_DIR`):

```bash
cd /home/luna/Documentos/kof-mind
./scripts/install-cli.sh
export PATH="$HOME/.local/bin:$PATH"   # ~/.profile já inclui ~/.local/bin em login shells
kof sec help
```

O wrapper:

- resolve o repositório pelo próprio caminho (symlink → `bin/kof` → raiz do
  repo) ou por `KOF_MIND_DIR`;
- encontra o runtime original em `KOF_RUNTIME_BIN`, `KOF_REAL_BIN`,
  `~/.local/share/kof/current/bin/kof`, `~/Kof4j/bin/kof`, `~/.kof/bin/kof`,
  `/usr/local/bin/kof` ou `PATH` (ignorando a si mesmo);
- repassa **qualquer comando de runtime** não interceptado diretamente ao
  launcher oficial (`run`, `build`, `serve`, `check`, `md`, `script`, `repl`,
  `profile`, `inspect`, `decompile`, `translate`, `compare`, `migrate`,
  `config`, `info`, `lsp`, `install`, `connector`, `deps`, `deploy`, `workflow`,
  `editor`, `version`, `init`, `new`, `fmt`, `debug`, `legacy`, `makealive`,
  `c` e desconhecidos);
- chama o runtime sempre a partir da raiz do repo com
  `kof run src/Main.kf --sec ...`; a lógica de negócio permanece no Kof-Mind
  (`runSecCli` em `src/kofmind/cli/Main.kf`), sem duplicação;
- mede tempo real de execução e imprime `Tempo: X.XXs` no modo humano (não no
  `--json` nem com `--quiet`);
- aceita `--format text|json|md` (`json` equivalia a `--json`; `text`/`md`
  mantêm a saída humana/Markdown);
- normaliza códigos de saída: `0` sucesso; `1` erro de comando/`ERRO:`/`ok:false`;
  `2` uso incorreto do wrapper.

Compatibilidade de nomes: `kof test` sem argumentos roda a suíte de segurança;
`kof test <arquivo|dir> ...` continua sendo o `test` do runtime. `kof bench`
sem caminhos/opções roda o `SecurityBenchmark`; para o `bench` do runtime use
`kof --runtime bench ...`. `kof --runtime <args>` executa o runtime cru.

### Variáveis de ambiente

| Variável | Efeito |
|---|---|
| `KOFMIND_HOME` | Estado persistente (default `~/.kofmind`): projetos, KB aprendida, política, histórico, relatórios |
| `KOFMIND_RESEARCH=0` | Desliga pesquisa externa (MITRE CWE/Wikipédia) |
| `KOFMIND_DIALOGOS=0` `KOFMIND_CORPUS=0` `KOFMIND_BOOK=0` | Boot mais rápido (catálogos pesados desligados) |
| `KOFMIND_KB_DIR` | Sobrescreve a pasta da KB curada (default `knowledge` relativo à raiz) |
| `KOFMIND_TEST_ROOT` | Workspace usado nos testes de `ShellTool` (default `PWD` ou `/home/mel/kof-mind`) |
| `KOF_RUNTIME_BIN` / `KOF_REAL_BIN` | Caminho explícito do launcher Kof 0.8.1 |
| `KOF_MIND_DIR` | Caminho explícito do repositório Kof-Mind (se o wrapper for copiado) |
| `KOFMIND_API_TOKEN` | Token opcional da API HTTP (`x-api-token`) |
| `KOFMIND_PROJECT` | Projeto default alternativo para comandos com projeto |

---

## 2. Comandos simplificados

Projeto padrão: `disposable-vulnapp`. Onde aplicável, o projeto pode ser o
próximo argumento posicional (`kof sec red meu-projeto`) ou `--project <id>`.
Qualquer comando de saída estruturada aceita `--json`/`--format json`.
`--quiet` remove a linha `Tempo:` (sem suprimir os dados); `--format text|md`
mantém saída humana/Markdown.

### 2.1 Segurança / laboratório

| Comando | Equivalente antigo | O que faz |
|---|---|---|
| `kof sec status [projeto]` | `kof run src/Main.kf --security status <projeto>` | Manifesto, KB (docs/chunks), confirmados, hipóteses, FPs, feedback, auto-treinamento (passos/exemplos/acurácia/brier/aval/rollbacks/notas) |
| `kof sec recon [projeto]` | `--security recon` | Inventário passivo de rotas do laboratório |
| `kof sec red [projeto]` | `--security red` | Análise RED_TEAM: estático + `verify.js`, confirmação com evidência dupla, aprendizado |
| `kof sec blue [projeto]` | `--security blue` | BLUE_TEAM: logs, sinais, regras de detecção |
| `kof sec purple [projeto]` | `--security purple` | PURPLE_TEAM: ofensivo × detecção |
| `kof sec forensic [projeto]` | `--security forensics` | FORENSICS: timeline + hashes SHA-256 |
| `kof sec remediation [projeto]` | `--security remediation` | Hardening em `security.json` + reteste + regressão (**altera o lab**) |
| `kof sec learn [projeto]` | `--security learn` | Respostas de aprendizagem ("o que aprendi...") + política |
| `kof sec train [projeto]` | `--security train` | Força ciclo de auto-treinamento (exemplos + holdout + pesquisa de lacuna) |
| `kof sec research <projeto> <tema>` | `--security research <projeto> <tema>` | Pesquisa CWE + Wikipédia para a KB aprendida |
| `kof sec policy [projeto]` | `--security policy` | Resumo da política, pesquisa ligada/desligada, notas aprendidas |
| `kof sec policy history [--json]` | `--sec policy history` | Histórico versionado da política (versões, rollbacks, métricas) |
| `kof sec policy rollback <versão> [--json]` | `--sec policy-rollback <v>` | Restaura snapshot versionado como NOVA versão (registra rollback) |
| `kof sec secrets [projeto] <arquivo\|texto>` | `--sec secrets` | Secret Intelligence passivo: candidatos redigidos, sem validar credenciais; ignora chave pública/placeholder |
| `kof sec sequence [projeto] <arquivo\|texto>` | `--sec sequence` | Sequência de requisições: transições de sessão/auth, falhas 401/403, 5xx, mutações |
| `kof sec matrix [projeto] <arquivo\|texto>` | `--sec matrix` | Matriz de autorização multi-identidade (BOLA/IDOR/BFLA/anon) |
| `kof sec projects [--json]` | `--sec projects` | Projetos com estado persistido |
| `kof sec eval [--json]` | `--security eval` (novo) | Avaliação com gabaritos: raciocínio, KB, aprendizagem, Secret Intelligence e memória |
| `kof sec benchmark` | `--security benchmark` | `SecurityBenchmark` em cópia descartável (PASS/FAIL + métricas) |
| `kof sec help` | `--security help` | Ajuda contextual |
| `kof sec fp <projeto> <assinatura> <motivo>` | `--security fp` | Marca falso positivo e suprime assinatura |
| `kof sec feedback <projeto> <kind> <subject> <verdict> [nota]` | `--security feedback` | Feedback supervisionado |
| `kof sec context <projeto> <modo> <texto...>` | `--security context` | Análise passiva de contexto |
| `kof sec differential <projeto> <a.http> <b.http>` | `--security differential` | Diferencial de duas respostas |
| `kof sec jwt <projeto> <token>` | `--security jwt` | Análise local de JWT |
| `kof sec finetune [projeto] [versão]` | `--security finetune` | Dataset sanitizado/versionado (não treina sozinho) |

### 2.2 Inteligência e relatórios

| Comando | O que faz |
|---|---|
| `kof ask "<texto>" [--project p] [--json]` | Análise passiva de contexto/requisição no projeto (default `disposable-vulnapp`); imprime hipóteses, recomendações, fontes e política |
| `kof analyze [projeto]` | Atalho para análise completa do laboratório (`RED_TEAM`) no projeto |
| `kof diff <arquivoA> <arquivoB> [--project p] [--json]` | Diferencial via Reasoning Engine; caminhos relativos são resolvidos antes do `cd` ao repo |
| `kof jwt <token> [--project p] [--json]` | Decodifica/análise local sem expor token em logs |
| `kof report [technical\|executive] [projeto] [--json]` | Sem subcomando: gera técnico + executivo e salva; `technical`/`executive` gera só um |
| `kof learn [projeto]`, `kof train [projeto]`, `kof policy [projeto]` | Atalhos para `kof sec ...` |
| `kof research "<tema>" [--project p] [--json]` | Pesquisa para a KB no projeto default (ou `--project`) |
| `kof bench [--json]` | Benchmark de segurança em cópia descartável |
| `kof eval [--json]` | Avaliação com métricas (raciocínio/KB/aprendizagem/Secret Intelligence/memória) |
| `kof lab <status\|recon\|red\|blue\|purple\|forensic\|remediation> [projeto] [--json]` | Laboratório do projeto |
| `kof test [security]` | Executa a suíte de segurança (`SecurityEngineTest.kf` + catálogo do módulo) |
| `kof help` / `kof sec help` | Ajuda da CLI simplificada |
| `kof --runtime <args...>` | Passa os argumentos direto ao runtime Kof 0.8.1 |

### 2.3 Saída humana e JSON

Exemplo de `kof sec red` (saída real reduzida):

```text
KOF-MIND :: RED_TEAM

Projeto: cli-lab
Knowledge Base: 36 docs / 149 chunks
Auto-treinamento: passos=1 exemplos=12 acuracia=1.0 brier=0.0013 aval=1.0 (n=4) versao=1

Modo RED_TEAM concluido: 6 achado(s) confirmado(s), 1 hipotese(s)/candidato(s), 0 falso(s) positivo(s) conhecido(s).

Confirmados: 6
Hipoteticos: 1
Falsos positivos: 0
Achados/candidatos: 6
Recomendacoes: 10

Achados confirmados/candidatos:
- SQL Injection em /api/products?q= (CONFIRMED)
...
Tempo: 7.79s
```

`--json` remove a linha `Tempo:` e emite apenas JSON. Principais formatos:

- `kof sec status --json` / `kof sec policy --json`: campos do Kof-Mind (`ok`,
  `project_id`, `training_steps`, `training_examples`, `policy_accuracy`,
  `policy_brier`, `policy_eval_brier`, `eval_accuracy`, `eval_count`,
  `rollbacks`, `last_eval_f1`, `last_eval_brier`, `last_eval_kb_top1`,
  `last_eval_at`, `learned_notes`). `train/research --json` retornam
  `SecuritySelfImproveResult`; `policy history/rollback --json` retornam
  `summary`/`history` ou `rollback_to`.
- `kof sec eval --json` / `kof eval --json`: `ok`, `timestamp`, `reasoning`
  (`cases`, `passed`, `benign_cases`, `f1`, `precision`, `recall`, `brier`,
  `ece`, `holdout`, `per_class`, `reliability`, `abstention_rate`),
  `knowledge_base`, `learning` (`before`, `after`, `policy_holdout`),
  `secret_intel` (`cases`, `passed`, `f1`, `redaction_ok`, `redaction_checks`),
  `memory`, `local_labs`, `comparison` (`has_previous`, deltas, `regression`).
- `kof sec secrets --json`: `{ok, summary, findings[], observations[],
  public_material_ignored[], placeholders_ignored[], report}` — cada finding
  traz os campos obrigatórios e `status=CANDIDATE`, `validated=false`; nunca
  contém o valor completo do segredo.
- `kof diff --json` / `kof jwt --json` / `kof sec sequence|matrix --json`:
  incluem `structured_findings[]` (id, categoria, ativo, evidência, descrição,
  hipótese, impacto, confiança, informação ausente, validação manual,
  ferramentas, sintaxe sugerida, prioridade, status).
- `kof sec red --json`/`kof ask --json`: `{ok, project_id, mode, summary,
  observations[], hypotheses[], findings[], recommendations[], citations[],
  report, error}`.
- `kof diff --json`/`kof jwt --json`: `{ok, status, mode, confidence, summary,
  observations[], hypotheses[], recommendations[], tests[], citations[], report,
  structured_findings[]}`.
- `kof sec eval --json`: métricas com precision/recall/F1/Brier/ECE, KB
  Recall@3/MRR/Top1, aprendizagem antes/depois (accuracy, F1, FPR, FNR, Brier)
  e memória checks/passed.
- Erros em JSON: `{"ok":false,"error":"..."}` (quando aplicável); o wrapper
  devolve exit code 1 ao detectar `"ok":false`.

### 2.4 Códigos de saída

| Código | Significado |
|---:|---|
| `0` | Sucesso |
| `1` | Erro de execução/validação do Kof-Mind (saída começa com `ERRO:` ou JSON `"ok":false`) |
| `2` | Uso incorreto do wrapper (falta de argumento, `--project` sem valor, subcomando de `lab` inválido) |
| outro | Código do runtime Kof em pass-through/teste |

### 2.5 Instalação/distribuição

- `scripts/install-cli.sh`: symlink em `~/.local/bin/kof`
  (`KOFMIND_CLI_BIN_DIR`), autocomplete Bash em
  `~/.local/share/bash-completion/completions/kof` (`KOFMIND_CLI_COMPLETION_DIR`),
  Zsh em `~/.local/share/zsh/site-functions/_kof`
  (`KOFMIND_CLI_ZSH_COMPLETION_DIR`) e Fish em
  `~/.config/fish/completions/kof.fish` (`KOFMIND_CLI_FISH_COMPLETION_DIR`).
  Não modifica o runtime Kof 0.8.1.
- `scripts/kof-completion.bash|zsh|fish`: completam comandos, `sec`, `lab`,
  `report`, ações da política, flags e projetos persistidos (dinamicamente).
- `scripts/test-cli.sh`: integração dos aliases, JSON, `--format/--quiet`,
  Secret Intelligence, sequência/matriz, histórico/rollback de política,
  projetos, erros/códigos de saída, compatibilidade antiga e runtime, usando
  cópia descartável do lab e `KOFMIND_HOME` temporário.
- `scripts/maintenance.sh`: rotação de JSONL/logs
  (`KOFMIND_ROTATE_MAX_LINES`, default 5000) e limpeza de temporários antigos
  (`KOFMIND_RETENTION_DAYS`, default 7); **dry-run por padrão**, só altera com
  `--apply`; relata processos JVM sem encerrá-los.
- `scripts/test-all.sh`: bateria unificada Kof + CLI + eval/bench + Go/vet +
  frontend + E2E/Playwright + smoke HEXRA+Kof-Mind (`--quick`, `--skip-e2e`,
  `--skip-smoke`), isolando `KOFMIND_HOME` em temporário.
- `.github/workflows/ci.yml`: validação estática/KB/Bash (Kof-Mind) e
  Go test/vet + frontend test/typecheck/build (HEXRA).

---

## 3. CLI antiga preservada

Todos os comandos existentes continuam funcionando sem alteração:

```bash
cd /home/luna/Documentos/kof-mind

kof run src/Main.kf --security status disposable-vulnapp
kof run src/Main.kf --security red disposable-vulnapp
kof run src/Main.kf --security train disposable-vulnapp
kof run src/Main.kf --security research disposable-vulnapp "SQL injection"
kof run src/Main.kf --security policy disposable-vulnapp
kof run src/Main.kf --security eval
kof run src/Main.kf --security eval-json
kof run src/Main.kf --security benchmark
kof run src/Main.kf --security fp disposable-vulnapp <assinatura> <motivo>
kof run src/Main.kf --security feedback disposable-vulnapp recommendation "assunto" helpful "nota"
kof run src/Main.kf --security context <projeto> red "contexto..."
kof run src/Main.kf --security differential <projeto> /tmp/a.http /tmp/b.http
kof run src/Main.kf --security jwt <projeto> eyJ...
kof run src/Main.kf --security reports <projeto>
kof run src/Main.kf --security finetune <projeto> v1
kof run src/Main.kf --once "modo red team no laboratório"
kof run src/Main.kf --once "o que aprendeu sobre segurança"
kof run src/Main.kf --once "relatório técnico"
kof run src/Main.kf --once "benchmark de segurança"
kof run src/Main.kf --once "treine sua segurança"
kof run src/Main.kf --once "política de triagem"

# servidor HTTP (JVM)
kof run src/kofmind/http/Main.kf --serve 8787

# testes completos
KOFMIND_RESEARCH=0 kof test src/securitytests/SecurityEngineTest.kf --module-root src
# ou: kof test   (wrapper -> mesma suíte)
```

Saída de `--security` continua sendo o relatório textual detalhado (ou
`eval-json` para JSON); a CLI simplificada `--sec` é uma apresentação concisa
sobre os mesmos métodos do `SecurityEngineeringEngine`.

### 3.1 Runtime Kof 0.8.1

- `kof version` → `kof 0.8.1`.
- `kof run <arquivo.kf> [args...]`, `kof build ...`, `kof serve ...`,
  `kof check ...`, `kof test ...`, `kof profile ...` etc. seguem iguais.
- `kof --runtime <comando...>` força o runtime cru quando houver ambiguidade
  (`bench`, `test`).
- Entrypoint do Kof-Mind: `src/Main.kf` → `kofmind.cli.Main.runCli`; requer
  `kof.toml` (`[sources] app = "src"`) e execução a partir da raiz do repo
  (ou wrapper, que faz o `cd`).
- Entrypoint HTTP: `src/kofmind/http/Main.kf` (`--serve <porta>`, JVM).

---

## 4. Sintaxes internas do CLI Kof-Mind

`runCli(args)` reconhece:

| Invocação | Efeito |
|---|---|
| `--security <cmd> [projeto] [extras...]` | CLI avançada (`securityCli`) → `SecurityEngineeringEngine.command` → texto detalhado |
| `--sec <cmd> [args...] [--json]` | CLI simplificada (`runSecCli`) → saída concisa ou JSON |
| `--once "<mensagem>"` | Uma resposta do `DialogueEngine` (inclui comandos naturais de segurança) |
| `--debug "<mensagem>"` | Diagnóstico de intenção/episódios |
| `--bench` | Bench conversacional do Kof-Mind |
| `--neural` | Relatório/exemplos do classificador neural |
| `--serve` | Aviso: usar entrypoint HTTP separado |
| sem flags | Modo batch: cada argumento é uma mensagem respondida em sequência |

`--security` aceita projeto posicional (exceto `benchmark`, `bench`, `help`,
`modes`, `eval`); comandos que requerem projeto default usam
`disposable-vulnapp`. `--sec` normaliza aliases (`analyze` → `red`,
`forensic` → `forensics`) e aceita `--json` em qualquer posição (removido antes
do despacho).


---

## 5. Atualização ciclo 2 (22/12/2026)

### 5.1 Novas rotas HTTP locais (Kof-Mind, JVM `kof.web`)

```http
POST /security/secrets    {"project_id","text"|"context","asset"}  -> Secret Intelligence JSON (redigido)
POST /security/sequence   {"project_id","transcript"}              -> SecurityReasoningResult JSON
POST /security/matrix     {"project_id","matrix"}                  -> SecurityReasoningResult JSON
POST /security/jwt        {"token"}                                -> SecurityReasoningResult JSON
POST /security/evaluate   {"project_id"?}                          -> SecurityEvaluationReport JSON
GET  /security/evaluation                                          -> última avaliação persistida (ou available=false)
POST /security/benchmark                                           -> {"ok","result","report"} (cópia descartável)
GET  /security/policy/history                                      -> {"ok","summary","history"}
POST /security/policy/rollback {"version":<int>}                   -> restaura snapshot como nova versão
```

Todos exigem `x-api-token` quando `KOFMIND_API_TOKEN` está definido. Campos
aditivos em `/security/status`: `policy_brier`, `policy_eval_brier`,
`eval_accuracy`, `eval_count`, `rollbacks`, `last_eval_f1`, `last_eval_brier`,
`last_eval_kb_top1`, `last_eval_at`. `/security/analyze` com `context` também
executa Secret Intelligence passivo e inclui achados estruturados/redigidos.

### 5.2 HEXRA Recon — novas operações de inteligência

```bash
hexra intelligence status --db /tmp/hexra.db --json     # inclui policy_brier/eval_accuracy/eval_count/rollbacks/última avaliação
hexra intelligence evaluation [--json]                  # lê a última avaliação persistida do Kof-Mind
hexra intelligence evaluate [--project hexra] [--json]  # executa a avaliação local completa (não toca alvos)
hexra intelligence benchmark [--json]                   # executa SecurityBenchmark em cópia descartável
```

Rotas novas no backend da GUI: `GET /api/intelligence/evaluation`,
`POST /api/intelligence/evaluate`, `POST /api/intelligence/benchmark`. A aba
**Kof-Mind** em `/intelligence` exibe saúde/métricas, métricas por classe,
calibração por faixa, laboratórios locais e botões de avaliação/benchmark.

### 5.3 Diretriz arquitetural

`docs/DIRETRIZ_ARQUITETURAL-KOF-MIND.md` registra a fronteira permanente:
HEXRA coleta; Kof-Mind interpreta/correlaciona/recomenda; o pentester valida
manualmente. O Kof-Mind não executa pentest, não dispara payloads e nunca
promove hipótese a `CONFIRMED` sem evidência reproduzida.

## Atualização 23/12/2026 — Lab Training / calibração

- `kof sec eval --json` / `kof eval --json` incluem `calibration` (Platt:
  `fit_cases`, `platt_a`, `platt_b`, `leakage_free`, `authored`, `lab_holdout`,
  `dataset_cases`, `splits`) e `learning.lab_holdout`; o relatório markdown
  mostra ECE/Brier brutos × calibrados e o holdout independente.
- `kof sec secrets` reconhece formatos comuns de config (dotenv/JSON/YAML/INI/
  TOML), correlação de serviço/provedor e metadados públicos ignorados
  (`public_key`, `token_type`, `token_endpoint`, JWK/certificados). O valor
  decodificado de Base64/hex nunca é reproduzido.
- Novo endpoint HTTP local `GET /security/evaluations?limit=N` → histórico
  persistido `{ok,available,total,returned,items[]}` (cada item com comparação
  e calibração). `POST /security/analyze` agora inclui `structured_findings[]`
  e `evidence_state`.
- Documentos de treinamento: `docs/LAB_TRAINING_INVENTORY.md`,
  `docs/LAB_TRAINING_PROGRESS.md`, `docs/TRAINING_DATASETS.md`; dataset em
  `data/security/lab_training_cases.jsonl`; runner em
  `scripts/lab_training/run_labs.py` (`LAB_SUDO_PASS` apenas no ambiente).

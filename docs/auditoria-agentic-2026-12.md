# Tool Orchestration & Agentic Coding — auditoria (15/12/2026)

> baseline: commit `7e96d76` (branch `lab`) · suíte: 69 arquivos, 0 falhas
> objetivo: transformar o Kof Mind em agente de engenharia que explora repo,
> planeja, executa ferramentas, edita código e valida — em Kof, sem LLM.

## O que já existe (reutilizável)

| componente | arquivo | estado |
|---|---|---|
| contrato de ferramenta | `tools/ToolSpec.kf` — `ToolSpec(name, description, inputSchema, risk)`, `MindTool.spec()/run()`, `ToolRegistry.register/find/all/discover/execute` | existe; **falta** id/category/sideEffects/timeout/outputSchema/validate/availability |
| validação | `ToolSpec.validateParams` | só checa presença; tipos não validados |
| permissões | `tools/Planner.kf` — `Permissions(granted, allows)` | só `none/readonly/write/network/exec`; não distingue READ/WRITE/EXECUTE/DESTRUCTIVE/EXTERNAL; checada no planner, **não no registry** |
| execução | `ToolRegistry.execute` | sem timeout, sem limite de saída, sem auditoria própria |
| fs | `tools/FileSystem.kf` | confined root, read/write/append/list/exists/size/delete; **sem** read parcial, search, metadata, move/copy, hash |
| code | `tools/CodeTool.kf` | create/read/appendLine/listKf/build/test; confinado; sem edição cirúrgica |
| planner | `tools/Planner.kf` — `PlanState`, `PlanStep(tool, params)`, `run()` | plano linear; sem id/precondições/dependências/expected/success/política de falha |
| agente | `core/AutonomousAgent.kf` — `pursue()` | decompõe por conectores; memória→banco→planner→web; sem loop observação/avaliação, sem limite de iterações |
| memória episódica | `memory/Episodes.kf` — `recordTurn/recallWithPrecedence/expireOlderThan` | registra turno U/A/intent; **não** registra plano/ferramentas/resultado/correção |
| índice | `memory/MemoryStore.kf` — postings invertidos | lexical; sem índice de arquivos/símbolos |
| code retrieval | `neural/CodeRetriever.kf` — `ask()` | busca bloco por sobreposição; sem estrutura (classes/métodos/imports) |
| auditoria | `tools/Audit.kf` — `logCall(tool, ok, detail)` | JSONL; sem parâmetros/duração/risco |
| API HTTP | `runtime/HttpApi.kf` | **engine único compartilhado** (`defaultEngine`), sem sessão/autenticação real |
| JSON | `runtime/Json.kf` — `fieldOf/intOf/boolOf` | leitor por campo (workaround #1228) |

## Gaps por requisito

| requisito | estado | onde falta |
|---|---|---|
| 1 Tool Runtime (contrato completo, validate, timeout, evidência) | parcial | `ToolSpec.kf`, `ToolRegistry.execute` |
| 2 Catálogo fs (search/content/symbol/metadata/move/copy) | parcial | `FileSystem.kf` (só read/write/append/list/exists/size/delete) |
| 2 Terminal (execute_command/script/env/process, timeout, saída limitada) | **ausente** | novo módulo `tools/Shell.kf` |
| 2 Git (status/diff/log/show/branch/checkout/add/commit/restore/stash/blame) | **ausente** | novo `tools/Git.kf` |
| 2 Engenharia (detect_project/build_system/dependencies/compile/tests/errors) | parcial | `CodeTool.compileKof` cobre Kof; sem detecção genérica |
| 2 Busca (docs/code/symbols/errors/history/memory/decisions) | parcial | `CodeRetriever` + `MemoryStore`; sem busca de símbolos/histórico |
| 3 Tool Selector | **ausente** | novo `tools/Selector.kf` (intenção estruturada → ferramentas) |
| 4 Planner estruturado (id, precondições, deps, expected, sucesso, falha) | parcial | `Planner.kf` linear; falta modelo rico |
| 5 Agent Loop (observe/interpret/plan/select/validate/execute/observe/evaluate, limites, ciclo detectado) | parcial | `AutonomousAgent.kf` sem loop nem limites |
| 6 Edição de código (insert/replace/delete range/patch/hash anterior/atomicidade) | **ausente** | novo `tools/Editor.kf` |
| 7 Entendimento (classes/métodos/interfaces/imports/refs/chamadas/hierarquia/testes, índice incremental por hash) | **ausente** | novo `tools/CodeIndex.kf` |
| 8 Memória operacional (episódio com plano/ferramentas/resultado/erros/correção) | parcial | `Episodes.kf` |
| 9 Segurança (READ/WRITE/EXECUTE/DESTRUCTIVE/EXTERNAL no Runtime, aprovação humana) | parcial | `ToolSpec.risk` + `Permissions` no planner; falta no registry e aprovação |
| 10 Workspace Context | **ausente** | novo `tools/Workspace.kf` |
| 11 Determinismo (seleção, ordenação, erros padronizados) | parcial | `DeepResearch.rankEvidence` ok; demais novos |
| 12 Interface conversacional (intenções de engenharia) | parcial | `core/Intent.kf` + `Mode.kf`; faltam intents de engenharia |
| 13 Relatório de execução | parcial | `AgentRun.summary`; falta status explícito por operação |
| 14 Desempenho (cache, lazy, incremental) | parcial | `MemoryStore` reindex ok; `CodeRetriever` carrega tudo no boot |
| 15 Fases A–H | — | plano abaixo |
| 16 Critério de conclusão | — | alvo: `E2E` em repo real (o próprio kof-mind) |

## APIs Kof medidas para a implementação

- `process.run(cmd, arg...)` varargs String, retorna `{exitCode, stdout, stderr}` (medido `git version 2.55.0`, `git status --short -- src`).
- `File(path)`: `exists/size/readText/writeText/appendText/readRange/copyTo/moveTo/modifiedTime/isSymlink/delete/createNew`.
- `Directory(path)`: `exists/list()` → entries com `.name`.
- `crypto.sha256(String)` → hex 64 chars (medido `abc` → `ba7816bf8f01...`).
- `Path(full).parent().createDirectories()`.
- `Directory.exists()` em caminho de arquivo retorna true (medido) — detecção de diretório precisa de outro sinal (ex.: `list()` vazio vs arquivo, ou nome com extensão).

## Plano de fases (entregas incrementais, cada uma com testes)

| fase | conteúdo | arquivo(s) | prova |
|---|---|---|---|
| **A** | Tool Runtime: contrato completo + validação tipada + permissão no registry + timeout/limite de saída + erro padronizado + evidência; compatível com `MindTool` existente | `tools/ToolSpec.kf`, `tools/Runtime.kf` | testes do runtime: contrato, permissão negada no execute, timeout, saída limitada, evidência |
| **B** | Catálogo: `ShellTool` (execute_command/script/env, confinado, allowlist/risco), `GitTool` (status/diff/log/show/branch/add/commit/restore/stash/blame, nunca destrutivo sem grant), fs ampliado (search_files/search_content/file_metadata/move/copy/read parcial) | `tools/Shell.kf`, `tools/Git.kf`, `tools/FileSystem.kf` | testes em repo temporário real |
| **C** | Tool Selector determinístico + Planner estruturado (id, deps, precondições, expected, sucesso, falha, replanejamento) | `tools/Selector.kf`, `tools/Planner.kf` | testes: seleção por intenção, ordem de dependências, falha crítica interrompe |
| **D** | Agent Loop: observe→interpret→plan→select→validate→execute→observe→evaluate, limites (iterações/tempo/tentativas), detecção de ciclo, relatório com status por operação | `core/AgentLoop.kf` | testes: ciclo detectado, limite, replanejamento, relatório honesto |
| **E** | Edição cirúrgica (`Editor.kf`: insert/replace/delete range/replace symbol, hash anterior, diff, atomicidade) + CodeIndex incremental por hash (símbolos/imports/refs/testes) | `tools/Editor.kf`, `tools/CodeIndex.kf` | testes: edição sobre arquivo Kof real, hash divergente recusa, indexação incremental |
| **F** | Memória operacional: episódio completo (solicitação/intenção/plano/ferramentas/resultado/erro/correção), recuperação como evidência | `memory/Episodes.kf`, `core/AgentLoop.kf` | testes: grava e recupera episódio; não vira regra universal |
| **G** | Interface conversacional + observabilidade: intents de engenharia, workspace context, relatório; HTTP isolado por sessão | `core/Intent.kf`, `core/DialogueEngine.kf`, `tools/Workspace.kf`, `runtime/HttpApi.kf` | testes de intenção e sessão |
| **H** | Benchmark de tarefas reais no próprio repo (explorar/estruturar, achar símbolo, rodar testes, diagnosticar falha, editar arquivo) | `bench/AgenticBench.kf` | números medidos |

## Regras de implementação

- Reutilizar `MindTool`/`ToolRegistry`; extensão aditiva (campos novos com defaults via construtor auxiliar), sem quebrar as 5 ferramentas atuais.
- Permissão checada **no ponto de execução** (`ToolRegistry.execute` recebe `Permissions`), não só no planner.
- Conteúdo externo (arquivos, logs, docs) é dado não confiável: nunca vira comando nem autorização.
- Determinismo: ordenação estável, seleção por regra, sem aleatoriedade.
- Sem LLM, sem Transformers, sem Java/Python.

---

## Estado da implementação (15/12, branch `lab`)

| fase | entrega | commit | prova |
|---|---|---|---|
| A | Tool Runtime (contrato, validação tipada, permissão no execute, evidência, saída limitada) | `713dc6c` | `RuntimeTests` 10 |
| B | ShellTool (allowlist, argv direto, cwd confinado), GitTool (nunca reset/force), RepoFsTool (list/read parcial/search/metadata/move/copy/edit/delete) | `c3c079b` | `ShellTests` 8, `GitTests` 8, `RepoFsTests` 10 |
| C | Tool Selector determinístico, Planner estruturado (deps, precondições, sucesso, política de falha) | `3b7c667` | `AgentPlanTests` 12 |
| D | Agent Loop (limites, detecção de ciclo, relatório done/failed/blocked/skipped) | `3149caa` | `AgentLoopTests` 6 |
| E | Editor cirúrgico (hash anterior, diff) + CodeIndex incremental por hash | `5974728` | `EditorTests` 7 |
| F | Memória operacional (episódio completo, recall como evidência) + EngineeringAgent + Workspace Context | `75a08fa` | `OpsMemoryTests` 4, `EngineeringAgentTests` 6 |
| G | Interface conversacional (DialogueEngine + Main), HTTP com sessão isolada e token | `57886e7` | `ApiSessionTest` 3 |
| H | Benchmark de tarefas reais no repo | `5b04e52` | `AgenticBenchTest` 9/9 |

### Validação manual pelo CLI (medida, não simulada)

```
KOF_KOFMIND_WORKSPACE=/home/mel/kof-mind kof run src/Main.kf --once "analisa esse projeto..."
  -> Intencao: explore/project; listou o repo; git status exit=0; CONCLUIDA

... "mostra o status do git e compara a branch com a main"
  -> inspect/git; status + diff; CONCLUIDA

... "executa os testes e verifica se alguma coisa regrediu"  (sem grant exec)
  -> s1 [BLOQUEADA] permissao negada para 'shell' (categoria: exec)
```

Achados dessa validação (corrigidos e cobertos por teste): a intenção
`tests/execute` existia sem plano nem seleção; o binário `kof` não está no
PATH e passou a ser resolvido por `kofmind.kof.bin`.

### Limitações honestas

- `detectBuildSystem` na raiz do kof-mind devolve `desconhecido` porque o
  Maven vive em `kof-compiler/`, não na raiz — o agente reporta isso em vez de
  inventar. Detecção multi-raiz fica como próximo incremento.
- O detector de intenção de engenharia é por regras de palavra-chave, não
  semântico; frases fora dos padrões caem em abstenção honesta.
- A busca estrutural cobre Kof (.kf) por parser de linha; outras linguagens
  usam o texto (sem AST).
- O ShellTool limita a 4 argumentos por chamada (argv via `kof.shell`).

---

## Bloqueios do compilador medidos em 16/12 (issues abertas)

| issue | sintoma | contorno aplicado no kof-mind |
|---|---|---|
| **Kof4j#1236** (TIME005) | `time.formatInstantIso` não existe no driver native; JVM ok | `dateTimeReply` usa `time.todayIso()` + aritmética de ms (mesmo resultado observável, 3 alvos) |
| **Kof4j#1237** (native) | `String.charAt(i)` escala com `i` e `+=` com string cresce quadrático: varredura de 20 mil chars = 114 ms native vs 1 ms JVM; `charAt(n-1)` 5 000× = 1 116 ms | `Text.normalize/collapseSpaces/stripPunctuationRuns` e `LivroIndex.splitSentences` reescritos com `List<String>` + join; catálogos do boot (diálogos/corpus/livro) ligáveis por `KOFMIND_*`; no native com os três em 0 o boot é 0,01 s / 7 MB |
| **Kof4j#1227** (já aberta) | `kof run` não aceita entrada em subpacote (PKG004) | CLI em `kofmind/cli/Main.kf` + entrypoint fino `src/Main.kf` |
| **Kof4j#1159** (já aberta) | `kof.web` no native (WEB001 `header()`) | servidor HTTP em `kofmind/http/` com entrypoint próprio, fora do grafo do binário nativo |

### Números de boot do binário nativo (1,5 MB, medido)

| catálogos ligados | tempo | RSS |
|---|---|---|
| diálogos + corpus + livro | 380 s | 635 MB |
| diálogos + corpus | 54 s | 116 MB |
| nenhum (conversa/ensino funcionam) | **0,01 s** | **7 MB** |

No JVM a suíte roda com todos os catálogos carregados e é instantânea.

## Estado da suíte (16/12, execução completa de ~6h40)

99 de 102 arquivos de teste verdes. As 3 entradas restantes são **um único
teste de rede ao vivo** (`provedor wikipedia responde ao vivo`,
`pesquisa cita a fonte e a URL`) que a suíte inclui em todo arquivo — ele
falhou por `ConnectException` transitória durante a execução longa. Com a
rede de pé, os arquivos afetados passam isolados:

| arquivo | com rede |
|---|---|
| `core/CitationTest.kf` | 0 failed of 305 |
| `tools/Shell.kf` | 0 failed of 305 |
| `tools/ShellTests.kf` | 0 failed of 305 |
| `http/HttpApi.kf` | 0 failed of 308 |

Nenhuma falha de lógica de código foi observada. Os testes de rede ao vivo
ficam medidos aqui para que a instabilidade não seja confundida com regressão.

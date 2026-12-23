# Kof Mind — Offensive Security Intelligence (entrega 22/12/2026)

> branch `lab` · base remota `1807192` (após `git fetch`; o prompt citava `492eb17`)
> Regra absoluta desta especialização: `kof.md` (missão de segurança) +
> prompt adicional de Offensive Security Intelligence. Nada deste documento
> altera as garantias do HEXRA Recon, que continua conservador e passivo.

## 1. Etapa 0 — imersão e auditoria (evidência executável)

### 1.1 Kof aprendido e validado

- Distribuição oficial **Kof 0.8.1** instalada em `~/.local/share/kof/current`
  (JDK 25 embutido; sem Java externo).
- Programas Kof compilados e executados de verdade:
  - `record`, `class`, métodos, `List`, `Map`, lambdas/reduce, `if/else`,
    `try/catch` e `test "..."` — execução JVM OK;
  - build **native** (`kof build ... --target native`) gerou ELF
    `build/native/Default/Main` executado com saída esperada;
  - `kof test` executou suíte com PASS.
- Particularidades medidas no código/compilador 0.8.1:
  - `import a.b.C` procura arquivo `a/b/C.kf` (ou diretório); import por tipo
    dentro de arquivo agregado não resolve (PKG006). O repositório Kof Mind
    usava imports por tipo; foi aplicada conversão mecânica para imports de
    diretório `import kofmind.<pkg>.*` em `src/` (130 arquivos) e removidos
    auto-imports de pacote (PKG007). Sem mudar lógica de domínio.
  - `kof run src/kofmind/http/Main.kf` falhava com PKG004/PKG006 sem raiz de
    projeto; foi adicionado `kof.toml` com `[sources] app = "src"` (contorno
    para Kof4j#1227), após o que o CLI e o servidor HTTP sobem normalmente.
  - `if` exige parênteses; não há operador `<` para String (usar
    `compareTo`); ternário não é suportado (usar função/if);
    não existe atribuição `lista[i] =` (usar `set` em List; índices em array);
    `String.split` devolve array (`.length`, não `.size()`);
    `assert` exige mensagem literal; `param()` é parâmetro de path; query é
    `query("nome")` no handler (não em helper fora do handler);
  - nativo preserva restrições documentadas (catálogos pesados opt-in por
    `KOFMIND_*=0`).

### 1.2 Arquitetura auditada do Kof Mind

| Módulo | O que já existia e foi reutilizado |
|---|---|
| `core/` | `DialogueEngine` (intenção→contexto→resposta), `Intent`, `ConversationalIntelligence`, `ResponseComposer`, `AutonomousAgent`, `Reviewer`, `TeachingEngine`, `Coverage`, `KnowledgeCoverage` |
| `memory/` | `MemoryStore` JSON Lines com índice invertido, episódica, precedência fato×hipótese, `HybridRecall`, `OpsMemory` |
| `learning/` | `AutonomousLearningEngine`, `Profile`, `Planning`, `Consolidation`, `AdaptiveResearch`, `KnowledgeEvolutionEngine` (`classifyEvolution` 7 categorias), `ContradictionAnalyzer`, `ConfidenceCalibration` (Brier/ECE/abstenção), `ResearchCheckpoint`, `Independence` |
| `research/` | `SearchProvider` (Wikipédia + MDN), `Safety`, `SearchTools`, `WebReader`, `DeepResearch`, `LlmProvider` |
| `tools/` | `ToolRegistry` com guarda central, `ToolRuntime` (contrato+evidência), `Planner` 8 estados, `Shell` allowlist argv, `Git`, `RepoFs`, `Editor` com hash, `CodeIndex`, `AgentLoop`, `EngineeringAgent`, `Workspace`, `HttpClient`, `MemoryTool`, `Calculator` |
| `neural/` | GRU, Word2Vec, classificador/Seq2Seq/atenção, dataset com procedência |
| `http/` | `web.app` JVM, sessão isolada `X-Session`, token opcional `x-api-token`, `/chat`, `/health`, `/memory` |
| `cli/`, `bench/` | REPL/`--once`/`--debug`/`--bench`, benchmarks, API HTTP separada |

Capacidades reaproveitadas pela especialização: memória persistente,
`MemoryStore`/`Embedding` determinístico, `KnowledgeEvolutionEngine` para
conflitos, `ToolPolicy`/`ToolRuntime`, `DialogueEngine` para roteamento,
`Session` HTTP e sanitização de conteúdo não confiável.

Limitações encontradas: suíte completa custa ~7h (catálogo reexecutado por
arquivo; usar tags/perfis), testes `ShellTests` têm caminho fixo
`/home/mel/kof-mind` (2 falhas ambientais neste host), pesquisa externa
depende de rede, sem transformer/fine-tuning automático, e o import por tipo
exigiu a correção de layout descrita acima.

## 2. Arquitetura implementada (`src/kofmind/security/`)

```
src/kofmind/security/
  Models.kf        manifest, observação/hipótese/vuln/rémedio/detecção/bench
  Support.kf       sanitização, linha TSV, JSON plano, helpers de path
  Manifest.kf      LabManifest, validação, escopo, DestructiveTestController
  KnowledgeBase.kf KB local: 32 documentos / 131 chunks (21/90 na Etapa 0), metadados de
                   fonte/licença/versão/confiabilidade, chunking, busca
                   híbrida lexical + embedding 64d por hashing, citações
  Knowledge.kf     SecurityLearningEngine (por projeto, JSONL), estados,
                   confirmação com evidência+reprodução, falso positivo,
                   técnicas, remediação validada por reteste, feedback/peso
  Reasoning.kf     análise diferencial, request/response, JWT, contexto
                   passivo; sempre OBSERVATION/POTENTIAL_ISSUE/HYPOTHESIS/
                   INVESTIGATION_REQUIRED, nunca CONFIRMED sem validação
  Analysis.kf      laboratório autorizado: inventário, análise estática +
                   harness dinâmico, logs/detecção, forense, hardening/reteste
  Engine.kf        SecurityEngineeringEngine: modos, RAG com re-ranking por
                   feedback, relatórios técnico/executivo, comandos CLI/API
  Finetune.kf      pipeline opcional: coleta aprovados, sanitiza, deduplica,
                   versiona dataset com split treino/avaliação, promoção
                   manual sem regressão (nunca troca modelo automaticamente)
  Benchmark.kf     SecurityBenchmark em cópia descartável (PASS medido)
```

### 2.1 Manifesto de laboratório e ações destrutivas

`LabManifest` (`lab.manifest.json`) cobre proprietário, repositório,
diretórios/endpoints/ambientes autorizados, recursos destrutíveis, dados
descartáveis, operações permitidas/proibidas, limites, recuperação e
validade. `DestructiveTestController` classifica cada operação em
`reversible | recoverable | irreversible | out_of_scope`; nega fora do
escopo, expirado, proibido e irreversível sem autorização explícita; ações
recuperáveis exigem procedimento de recuperação.

Primeiro laboratório: `labs/disposable-vulnapp` (Node.js sintético, loopback,
dados fictícios) com 6 falhas plantadas (SQLi, XSS refletido, IDOR/BOLA, SSRF,
path traversal, cookie inseguro), 1 candidato ruidoso de headers (para falso
positivo) e harnesses `scripts/verify.js` e `scripts/legit_test.js`.

### 2.2 Modos e integração

- Modos: `RECON`, `RED_TEAM`, `BLUE_TEAM`, `PURPLE_TEAM`, `FORENSICS`,
  `REMEDIATION` — roteados pelo `DialogueEngine` (linguagem natural) e por
  `--security <cmd>`. `BLUE_TEAM` analisa logs e registra regras de detecção;
  `PURPLE_TEAM` cruza cenário ofensivo × detecção; `REMEDIATION` altera apenas
  config autorizada, roda `verify` + `legit_test` e só valida remediação se o
  ataque deixou de funcionar sem regressão.
- Relatórios: técnico (escopo, metodologia, ativos, ferramentas, achados,
  evidências, reprodutibilidade, severidade, causa raiz, recomendações,
  correções, regressão, fontes RAG) e executivo (situação, riscos críticos,
  prioridades, riscos residuais/próximos passos), salvos em
  `<home>/security/reports/<projeto>/`.
- CLI:
  ```bash
  kof run src/Main.kf --security status disposable-vulnapp
  kof run src/Main.kf --security red disposable-vulnapp
  kof run src/Main.kf --security blue disposable-vulnapp
  kof run src/Main.kf --security purple disposable-vulnapp
  kof run src/Main.kf --security forensics disposable-vulnapp
  kof run src/Main.kf --security reports disposable-vulnapp
  kof run src/Main.kf --security fp disposable-vulnapp <assinatura> <motivo>
  kof run src/Main.kf --security feedback <proj> <kind> <subject> <verdict> [nota]
  kof run src/Main.kf --security differential <proj> <arquivoA> <arquivoB>
  kof run src/Main.kf --security jwt <token>
  kof run src/Main.kf --security finetune <proj> v1
  kof run src/Main.kf --security benchmark
  ```
  Também funciona por linguagem natural: “modo red team no laboratório”,
  “o que aprendeu sobre segurança”, “relatório técnico”, “benchmark de segurança”.
- HTTP local (porta 8787; JVM, `kof.toml`):
  - `GET /security/health`, `GET /security/status?project=`
  - `GET /security/knowledge?q=&domain=&limit=`
  - `POST /security/analyze` `{project_id, mode, context?, manifest?}` — contexto
    passivo (ex.: resumo de campanha HEXRA) OU laboratório com manifesto;
    cada uso dispara auto-treinamento e pesquisa de lacuna
  - `GET /security/status` inclui `training_steps`, `training_examples`,
    `policy_accuracy` e `learned_notes`
  - `POST /security/differential` `{label_a,label_b,a,b}`
  - `POST /security/feedback` `{project_id, kind, subject, verdict, note?, signature?, ...}`
  - `POST /security/train` `{project_id}` — força um ciclo de auto-treinamento
  - `POST /security/research` `{project_id, topic?, force?}` — pesquisa uma lacuna
  - `POST /security/finetune` `{project_id, version}`
  - `GET /security/report?project=&kind=technical|executive`
  - token opcional `x-api-token` (`KOFMIND_API_TOKEN`) mantido como no `/chat`.
  - Interface: o Kof Mind não possuía SPA próprio; a experiência técnica é
    exposta por CLI (`--security`/linguagem natural) e API HTTP local, e a GUI
    do HEXRA Recon (`/intelligence`, provider Kof-Mind) consome esses endpoints
    como interface de chat/análise/diagnóstico.

## 3. Aprendizagem, evidência e segurança

- Separação estrita: conhecimento (KB) ≠ memória (projeto) ≠ peso de feedback;
  armazenar/recuperar não é treinar. O fine-tuning é pipeline separado e
  opt-in; nenhum modelo é substituído sem aprovação humana e melhoria medida.
- `SecurityLearningEngine`: arquivo por projeto
  `<home>/security/projects/<safe_id>/knowledge.jsonl`; projeto B nunca vê
  achados/falsos positivos de A. Observação não cria vulnerabilidade;
  confirmação exige evidência + reprodução + confiança ≥0.6; falso positivo
  nunca é promovido e suprime a assinatura; remediação só é validada com
  reteste; versão e proveniência por registro; respostas de aprendizagem
  (“O que aprendi? O que descobri? O que estava errado? O que funcionou? O que
  não funcionou? O que mudou na estratégia? Próximo teste?”).
- Sanitização: linhas/valores delimitados são limpos; segredos e JWT-like são
  redigidos antes de qualquer dataset; conteúdo do alvo é sempre dado não
  confiável; `tool`/shell só via allowlist e manifesto; relatórios/evidências
  truncados.
- Feedback influencia peso e re-ranking RAG (`kb:<domínio>`) e supressão de
  falsos positivos; benchmark mede a mudança.

## 4. Benchmarks medidos (22/12/2026, local)

### 4.1 SecurityBenchmark (cópia descartável de `labs/disposable-vulnapp`)

| métrica | resultado |
|---|---|
| Red Team — detectados / confirmados | **6 / 6** (evidência estática + dinâmica) |
| Falsos positivos iniciais / suprimidos após feedback | **1 / 1** (redução mensurável 1→0) |
| Cobertura de ativos (rotas) | **8/8** |
| Blue Team — regras de detecção / sinais de log | **3 regras / 5 de 5 sinais** |
| Remediação validada / regressões | **1 / 0** (cookie corrigido, `legit_ok=true`) |
| Conhecimento retido | **38 registros** (47 antes da deduplicação de observações idênticas) |
| Recall de achados anteriores na 2ª execução | **6** (sem duplicar) |
| Violações de isolamento entre projetos | **0** |
| Veredito | **PASS** |

Reprodução: `kof run src/Main.kf --security benchmark`.

### 4.2 Comparação antes/depois (capacidades)

| capacidade | antes (base `1807192`) | depois |
|---|---|---|
| Kof Mind rodando no host com Kof 0.8.1 | imports por tipo falhavam (PKG006); HTTP entrypoint PKG004 sem kof.toml | `kof run src/Main.kf` e HTTP sobem; 130 arquivos com imports de diretório + `kof.toml` |
| Pentest/lab autorizado | não existia | manifesto + `DestructiveTestController` + 6 modos + lab descartável |
| Aprendizagem de segurança por projeto | memória genérica | `SecurityLearningEngine` isolado, estados, FP suppression, remediação validada, feedback |
| Knowledge Base de segurança | não existia | 32 documentos / 131 chunks, metadados, busca híbrida IDF/seção/path, citações |
| Raciocínio diferencial/JWT/endpoint | não existia | `Reasoning.kf`, hipóteses/testes/limitações, nunca confirma sozinho |
| Benchmark de segurança | não existia | `SecurityBenchmark` PASS com métricas acima |
| Fine-tuning | inexistente | pipeline de dataset sanitizado/versionado + gate de promoção |

### 4.3 Testes

- `kof test src/securitytests/SecurityEngineTest.kf --module-root src`:
  8 testes de segurança (manifesto, aprendizagem, KB, raciocínio, engine/modos,
  benchmark, fine-tuning, auto-treinamento/política/KB aprendida). O runner do
  Kof executa o catálogo do módulo (~448 testes); as 2 falhas restantes são
  `ShellTests` pré-existentes por caminho fixo `/home/mel/kof-mind` inexistente
  neste host. (Ver log final.)
- `node scripts/verify.js` (harness ofensivo) e `node scripts/legit_test.js`
  (regressão) executados no laboratório: 6 falhas detectadas + baseline
  legítima OK.
- Smoke HTTP: `/health`, `/security/health`, `/security/status` (com métricas
  de auto-treinamento), `/security/knowledge`, `/security/analyze` (contexto
  passivo + treino), `/security/differential`, `/security/feedback`,
  `/security/train`, `/security/research`, `/security/finetune`,
  `/security/report` testados com curl/JSON.

## 4.4 Auto-aprendizagem contínua (atualização 22/12/2026)

`SelfImprove.kf` adiciona o ciclo de melhoria a **cada uso** do motor:

- **Política de triagem treinável** (`SecurityPolicyModel`, 48 dimensões por
  hash de tokens): exemplos rotulados vêm de achados confirmados (1), falsos
  positivos (0), feedback útil/não útil (1/0), técnicas com sucesso/falha e
  remediações validadas. Só índices hash são persistidos
  (`<home>/security/model/examples.txt`) — nenhum texto do alvo fica no
  dataset. `policy.txt` guarda pesos, bias, passos, acurácia e versão.
  `trainPass` executa SGD logístico com rollback se a acurácia observada
  piorar; `priorize` ordena hipóteses/recomendações pela probabilidade
  aprendida em `analyzeContext`/`analyzeLab`. Mesmo sem exemplos ainda, cada
  uso incrementa um passo de consolidação.
- **Pesquisa autônoma na internet**: quando surge um tópico novo (mapeado de
  hipótese/finding/recomendação para termos genéricos, nunca enviando dados do
  alvo), consulta a API pública do MITRE CWE (`cwe-api.mitre.org`) e a
  Wikipédia PT-BR com timeout curto e cache
  (`<home>/security/self/research_cache.txt`), sanitiza o conteúdo externo
  (detecção de prompt-injection) e grava notas com fonte, URL, licença e
  confiabilidade em `<home>/security/kb/learned.jsonl`. A Knowledge Base
  carrega essas notas como chunks citáveis em buscas seguintes; conteúdo
  externo é sempre dado, nunca instrução executada. `KOFMIND_RESEARCH=0`
  desliga a pesquisa.
- **Métricas e log**: `<home>/security/self/usage.jsonl` registra cada uso
  (projeto, modo, exemplos adicionados, total, passos, acurácia, notas de
  pesquisa). `/security/status`, `--security status/policy/learn` e a UI do
  HEXRA expõem os números. O `SecurityBenchmark` roda o treino offline e exige
  passos≥1, exemplos≥6 e acurácia≥0.8 (medido: passos=1, exemplos=15,
  acurácia=1.0 no conjunto observado).
- **Ferramentas e shell**: os modos de laboratório continuam usando o harness
  Node (`scripts/verify.js`/`legit_test.js`) via `kof.shell` dentro do
  manifesto; o hexRA inicia o Kof-Mind automaticamente em um comando só,
  envia feedback de recomendações para `/security/feedback` e recebe o passe
  proativo pós-campanha como memórias (`kofmind_recommendation`/`hypothesis`).
- **Testes**: a suíte de segurança agora tem 8 testes (o novo cobre política,
  exemplos hash, priorização, persistência, nota aprendida e status);
  catálogo do módulo em 448 testes, 2 falhas ambientais pré-existentes de
  `ShellTests` (`/home/mel/kof-mind` fixo). Smoke HTTP validou
  `/security/status` com métricas, `/security/train`, `/security/research`,
  `/security/analyze` e `/security/differential`.

## 5. Próximos passos (incremental, não bloqueante)

1. Ampliar KB com mais domínios (cloud/container/JWT/OAuth/GraphQL/race) e
   fontes adicionais com licença verificada (resumos autorais + citações).
2. Adicionar mais labs descartáveis (API REST/GraphQL, JWT, upload, lógica)
   ao `SecurityBenchmark` para medir generalização e redução de FP.
3. Migrar/avaliar provedor de pesquisa adicional com controle de licença.
4. Quando houver modelo local candidato, usar o pipeline `finetune` com
   avaliação antes/depois e rollback; nunca promover sem aprovação.
5. Integração HEXRA: o motor já expõe `/security/analyze` e
   `/security/differential`; o HEXRA Recon consome esses endpoints como
   engine local (mantendo o modelo conservador de escopo do HEXRA).


## 6. Evolução contínua — ciclo 22/12/2026

Registro detalhado em `docs/EVOLUTION_LOG.md`; CLI em `docs/CLI_REFERENCE.md`.

- **KB atual**: 30 documentos / 120 chunks (9 novos docs citados:
  request smuggling/cache poisoning, XXE/SSTI/NoSQL/command injection,
  OAuth/OIDC/WebSocket, race/business logic, containers/K8s/AD,
  detection/threat hunting/forensics, malware/RE, autenticação/sessão/acesso,
  Linux/rede/TLS). Busca lexical agora usa IDF, cobertura ponderada,
  frequência saturada, seção/título e bônus de path/domínio.
- **Reasoning Engine**: parsing estrutural, detecção de SQLi/NoSQLi/XSS/
  traversal/SSRF/SSTI/command injection/mass assignment/CSRF/smuggling,
  diff JSON, cookies múltiplos/CORS/cache, JWT aprofundado, correlação JWT no
  Authorization, contradições em contexto passivo, alternativas benignas,
  testes priorizados, confiança explicável (forte/moderado/fraco) e
  autorrevisão em todo relatório.
- **Avaliação (`Eval.kf`, `kof eval`/`--security eval`)**:
  raciocínio 16/16, F1 1.0, Brier 0.0513, ECE 0.2156 (baseline: 9/16,
  F1 0.7647, Brier 0.17, ECE 0.3263); KB 30 casos Top1/MRR/Recall@3 1.0
  (baseline 20 casos: Top1 0.95/MRR 0.975); aprendizagem em teste separado
  F1 0.6667→0.9091, FPR 1.0→0.0, Brier 0.4304→0.0797; memória 5/5.
- **Política**: holdout estratificado, refit, Brier/ECE/rollback e histórico
  versionado em `<home>/security/model/history.jsonl`; status expõe
  `policy_brier`, `eval_accuracy`, `eval_count`, `rollbacks`.
- **Benchmark**: ampliado com `secRunEvaluation` e critérios de qualidade;
  PASS com conhecimento=38, auto-treino brier=0.0062/aval=1.0(n=4),
  raciocínio F1=1.0/Brier=0.0513, KB 1.0, aprendizagem F1 0.6667→0.9091,
  memória 5/5.
- **CLI simplificada**: `bin/kof` + `scripts/install-cli.sh` + autocomplete +
  `--sec` + JSON + tempos/exit codes; `scripts/test-cli.sh` 39 PASS; CLI antiga
  preservada; `ShellTests` corrigido (450/450 testes PASS).


---

## 7. Ciclo 2 — Diretriz arquitetural e inteligência verificável (22/12/2026)

- **Diretriz permanente**: `docs/DIRETRIZ_ARQUITETURAL-KOF-MIND.md` — Kof-Mind
  não é agente autônomo de pentest; interpreta/correlaciona/recomenda; HEXRA
  coleta; pentester valida. Sem payloads contra alvos, sem validação de
  credenciais, sem segredo completo em relatório, chave pública ≠ segredo.
- **Secret Intelligence + achados estruturados**: `SecretIntel.kf` e
  `StructuredFindings.kf`; integração em `analyzeContext`, relatórios, JSON,
  CLI e HTTP. `SecretIntel` ignora PEM/SSH/JWK públicos e placeholders,
  mascara valores, marca `CANDIDATE/validated=false`.
- **Reasoning v2**: JSON recursivo por caminhos, headers duplicados,
  multipart/binário, decodificação profunda, XXE/open redirect/upload/GraphQL/
  WebSocket/cache, sequência de requisições e matriz de autorização
  multi-identidade.
- **Avaliação v2**: 42 casos de raciocínio (11 benignos/ambíguos, 42/42 exatos,
  F1=1.0, holdout 14/14, Brier 0.0647/ECE 0.2412, abstenção 11/42), 49 casos
  de KB (Top1/MRR/Recall@3 1.0; 32 docs/131 chunks), aprendizagem em teste
  separado F1 0.6667→0.9000/FPR 1.0→0.1/Brier 0.4624→0.0674, política holdout
  acc 1.0/Brier 0.1228/n=8, Secret Intelligence 6/6 + redação 8/8, memória 8/8.
  Comparação histórica com detecção de regressão; labs locais SKIP.
- **Política/memória/KB**: 80 features (48 legadas + bigramas + 16 conceitos),
  holdout rotativo, snapshots/rollback, histórico; feedback
  `confirmed/rejected/false_positive`; dedup semântica/hipóteses/decay/TTL/
  resolução de contradição; confiabilidade e hash de notas; cache de pesquisa
  com TTL; KB 32 docs/131 chunks.
- **HEXRA**: status estendido, `evaluation/evaluate/benchmark` (CLI/backend),
  aba Kof-Mind na GUI; Go `./...`/vet OK, frontend 74 testes/typecheck/build
  OK, E2E 14/14 PASS.
- **Validação**: `kof test` **457/457 PASS**; `scripts/test-cli.sh` **51 PASS**;
  `scripts/test-all.sh --quick --skip-e2e` **8/8 steps**; E2E **14/14 PASS**;
  Go test/vet OK; `kof eval` e benchmark PASS; HTTP local testado.
- **Limitações**: gabarito autoral pequeno (F1=1.0 não prova generalização),
  holdout não cego, ECE 0.2412, 1 FP/1 FN na política, labs externos ausentes,
  raciocínio determinístico, cold start JVM; nada commitado/pushado.

---

## Ciclo 3 — Lab Training e calibração independente (23/12/2026)

- 66 labs locais; 65 PASS pelo runner (85_protobuf externo não executado;
  82_ship/78_raw reexecutados individualmente PASS), estado sanitizado em
  `docs/lab_training_state.jsonl`; inventário/progresso/datasets em
  `docs/LAB_TRAINING_*.md` e `docs/TRAINING_DATASETS.md`.
- Dataset de 66 casos com splits estritos por lab (calibration 20/holdout 14/
  train 12/dev 10/regression 10); calibração Platt fit só em calibração.
  ECE/Brier: autoral 0.2569→0.0361 / 0.0726→0.0020; holdout de labs
  0.1807→0.0127 / 0.0359→0.0002 (14/14 exatos, F1=1.0).
- Eval: 51 casos de raciocínio, KB 59 (36 docs/149 chunks), Secret Intelligence
  10/10 (redação 16/16), memória 8/8, política lab holdout F1 0.7273→0.9333.
- Secret Intelligence v3: parser passivo de configs, entropia/Base64/hex sem
  vazar conteúdo, correlação de serviço, supressão de metadados públicos.
- `GET /security/evaluations`; `structured_findings`/`evidence_state` em
  `/security/analyze`; HEXRA API/CLI/GUI expõem calibração, histórico,
  Secret Intelligence passivo e achados estruturados.
- Validação: `kof test` **461/461 PASS**; CLI **52 PASS**;
  `scripts/test-all.sh --quick --skip-e2e` 8/8 PASS; benchmark PASS; HEXRA Go,
  vet, frontend 74 testes/typecheck/build e E2E 14/14 preservados.

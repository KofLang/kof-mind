# Missão Evolução de Conhecimento — FASE 0: auditoria e linha de base

> branch `lab` · HEAD real **`492eb17`** (o prompt informava `322ec24` — há 1
> commit de documentação depois: `STATUS.md`, `492eb17`).
> Medido em 22/12/2026 direto no repositório; nenhum número aqui é herdado.

## 1. Estado real do código (inventário)

| pacote | arquivos (linhas) | papel |
|---|---|---|
| `core/` | 19 arq., 6171 linhas | `DialogueEngine` 1655, `Intent` 429, `ResponseDepth` 359, `ConversationalIntelligence` 314, `Coverage` (atos analíticos), `KnowledgeCoverage`, `TeachingEngine`, `ResponseComposer` |
| `learning/` | 8 arq., 1829 linhas | `Engine` 471, `AdaptiveResearch` 396, `Consolidation` 231, `Planning` 176, `Profile` 122 |
| `memory/` | 5 arq., 1144 linhas | `MemoryStore` 435, `HybridRecall` 286, `Episodes` 161, `OpsMemory` 133 |
| `research/` | 6 arq., 963 linhas | `LlmProvider` 214, `DeepResearch` 201, `Provider` 199, `Safety` 165, `SearchTools` 103, `WebReader` 81 |
| `tools/` | 26 arq. | Runtime, Registry, Shell, Git, RepoFs, Editor, CodeIndex, AgentLoop, EngineeringAgent, Planner |
| `neural/` | 22 arq. | GRU, Word2Vec, Classifier, Seq2Seq, Attention, Vocab |
| `bench/`, `http/`, `runtime/`, `cli/` | — | benchmarks, API HTTP, IO, CLI |

### Dependências (quem importa quem)

- `learning/Engine.kf` → `Profile`, `Planning`, `Consolidation`, `MemoryStore`, `Provider`, `Safety`, `Runtime` (ToolPolicy para aprovação).
- `learning/AdaptiveResearch.kf` → `Planning`, `Provider`, `Safety`.
- `core/DialogueEngine.kf` → `learning/Engine`, `learning/AdaptiveResearch`, `memory/HybridRecall`, `research/DeepResearch` (import existente), `tools/*`.
- `cli/Main.kf` → injeta `AutonomousLearningEngine` e `AdaptiveResearcher` com `WikipediaPtBrProvider`.
- `memory/HybridRecall.kf` → `MemoryStore`, `Text` (camada sobre o store; não altera a busca).

Nenhum módulo de `learning/` importa `neural/` — a aprendizagem é simbólica,
como pedido.

## 2. Linha de base (benchmarks medidos AGORA, antes de alterar)

| benchmark | resultado | arquivo |
|---|---|---|
| métricas conversacionais | **19/19** (intenção 9/9, continuidade 3/3, recusa indevida 6/6, determinismo 1/1) | `bench/ConversationalMetrics` |
| rubricas de cobertura (sem rede) | **15/15 PASS** (intenção 0 falhas, conteúdo 0, defeito 0) | `bench/CoverageBench` |
| agentic (repo real) | **9/9 PASS** | `bench/AgenticBench` |
| aprendizagem | **0 failed of 406** | `learning/LearningBenchTest` |
| suíte completa | em execução; último veredito registrado: 115 arquivos verdes, 2 falhas = 1 teste de rede | `/tmp/baseline_suite.log` |

### Custo medido (gargalo importante)

- **Um arquivo de teste roda ~406 testes (~4 min)**: `kof test <arquivo>
  --module-root src` re-executa o catálogo inteiro do módulo; a suíte completa
  com ~115 arquivos leva **~7 h** (medido: `Provider.kf` sozinho = 241 s).
- Suíte depende de rede: 3 arquivos (`research/WebReader.kf`,
  `research/SearchTools.kf`, `core/CitationTest.kf`) têm testes **ao vivo**
  com a Wikipédia, e como o catálogo é re-executado por arquivo, a falha de
  rede aparece em qualquer arquivo da suíte (2 falhas na última execução,
  provadas verdes com rede).

## 3. Limitações arquiteturais e defeitos encontrados

1. **Provedor único.** `research/Provider.kf` tem **1** implementação de
   `SearchProvider` (`WikipediaPtBrProvider`). Não existe `ResearchProvider`
   com identidade/tipo/capacidades/idiomas/timeout como a Fase 2 pede.
2. **Independência de fonte é só URL normalizada.** `AdaptiveResearch.independentCount`
   conta URLs distintas; **não** detecta domínio compartilhado, referência
   comum nem conteúdo copiado.
3. **`contradictionAnalysis` declarado, não implementado.** Está no
   `ResearchConfig` (linha 35), e o `LearningOutcome.contradictions` é sempre
   `0` (var morta em `Engine.kf:179`). Não há `ContradictionAnalyzer`.
4. **Não há versionamento completo de unidade.** `Consolidation` tem
   `KnowledgeUnit.version` e `updateUnit` (bump de versão, antiga preservada),
   mas **não há histórico de alterações** (motivo/data de cada mudança) nem
   tri-estado `DISPUTED`.
5. **Confiança não calibrada.** `confidenceOf(url)` é uma tabela fixa por
   domínio (wikipedia 0.8, .gov 0.9, .org 0.75, senão 0.6). Não há Brier,
   ECE, precisão/recall/F1 nem estados de abstenção
   (`ANSWERABLE`, `PARTIALLY_ANSWERABLE`, `NEEDS_RESEARCH`,
   `INSUFFICIENT_EVIDENCE`, `CONFLICTING_EVIDENCE`, `OUT_OF_SCOPE`).
6. **Sem domínios especializados.** Não há módulo de domínio (vocabulário,
   conceitos, relações, fontes preferenciais); a única especialização é o
   `LivroIndex` de engenharia e o TeachingEngine (java/kof/POO).
7. **Sem retomada de pesquisa.** `AdaptiveResearch.research()` é uma chamada
   completa; não há `checkpoint`, ID de ciclo, estado nem persistência de
   progresso — um ciclo interrompido recomeça do zero.
8. **Benchmark multidisciplinar inexistente.** Há 15 rubricas
   (`CoverageBench`) e 12 casos conversacionais; não há 150 perguntas por
   domínio com resposta de referência e critérios.
9. **Testes sem perfil offline.** Não há tag `network`/`live` nos testes de
   rede; `--tag` existe no runner (medido em `docs/testing-platform.md`).

## 4. Riscos

- **Ganho de confiança sem base**: qualquer número de confiança novo precisa
  ser derivado de dados (“não invente confiança”) — a tabela fixa atual é
  frágil.
- **Contaminação da memória**: o caminho `observeFact` já foi corrigido para
  não gravar imperativos; a pesquisa rejeita padrão de injeção; qualquer
  evolução (domínios, evolução de conhecimento) pode reintroduzir esse
  caminho — precisa de teste de contaminação.
- **Custo da suíte** (4 min/arquivo) dificulta “executar testes após cada
  fase” — a Fase 7 (perfis offline) deve ser feita cedo.
- **Regressão em `DialogueEngine` 1655 linhas**: qualquer integração a mais
  nesse arquivo arrisca o caminho de resposta existente; filtros por
  dependências (os testes de conversa são 8 arquivos × 406 testes).

## 5. Plano técnico por fase (com estimativa)

| fase | entrega | arquivos novos/alterados | estimativa |
|---|---|---|---|
| 1 | `KnowledgeEvolutionEngine` + `ContradictionAnalyzer` (CONFIRMS/EXTENDS/CONTRADICTS/INVALIDATES/REPLACES/DUPLICATES/UNRELATED; escopo temporal: "suporta Java 17" ≠ contradição de "suporta Java 21"; estado DISPUTED; histórico de alterações) | `learning/Evolution.kf`, `learning/Contradiction.kf`, alterar `Consolidation` (histórico), `Engine` (usar o classificador) | médio (maior) |
| 2 | `ResearchProvider` (contrato) + 2º provedor real (ex.: MDN/OWASP/RFC ou domínio de documentação) + independência por domínio/origem | `research/Providers.kf`, alterar `Provider.kf`/`AdaptiveResearch` | médio |
| 3 | `ConfidenceCalibration` (Brier, ECE, precisão/recall/F1, estados de abstenção) | `learning/Calibration.kf` | pequeno-médio |
| 4 | 3 domínios (ex.: Matemática, Física, Biologia) com vocabulário/conceitos/relações/fontes | `learning/domains/*.kf` | médio |
| 5 | retomada de pesquisa: ID/estado/checkpoint persistido, pause/resume | `learning/AdaptiveResearch.kf`, persistência | pequeno |
| 6 | benchmark multidisciplinar 150 perguntas (10 domínios, referência, critérios) | `bench/MultidisciplinaryBench.kf` + JSON de dados | médio (volume de dados) |
| 7 | perfis `offline`/`integration`/`live` com tags `network`; mover os 3 arquivos ao vivo | `research/WebReader.kf`, `SearchTools.kf`, `CitationTest.kf`, config de tags | pequeno |
| 8 | medir RSS/boot/latência p50/p95/p99 antes/depois; cache; dedup | `bench/` + `cli/Main.kf` | pequeno |
| 9 | testes de contaminação da base de conhecimento | `learning/*Test.kf` | pequeno |

### Ordem recomendada de execução

**Fase 7 primeiro** (pequena, destrava o loop de teste de 4 min/arquivo),
depois **Fase 1** (maior valor: evolução do conhecimento), depois 2→5→6→3→4.

## 6. O que não vou fazer

- Não duplicar `AdaptiveResearch`, `AutonomousLearningEngine`, `DeepResearch`
  nem `HybridRecall`.
- Não criar regras específicas para perguntas de benchmark.
- Não declarar fase concluída por contagem de arquivos/testes.

## 7. Aguardando

Autorização para iniciar as alterações (a missão pede começar pela Fase 0 e
aguardar). O módulo `Contradiction.kf` em que eu estava trabalhando foi
estacionado fora do repo (`/tmp/kof-mind-wip/Contradiction.kf`) e o working
tree está limpo em `492eb17`.

---

## Progresso da missão

| fase | estado | commit |
|---|---|---|
| 0 auditoria | ✅ | `982de0d` |
| 7 perfis offline/live | ✅ | `1d9d51d` |
| 1 KnowledgeEvolutionEngine + ContradictionAnalyzer | ✅ | `87d4746` |
| 2 pesquisa multiprovedor | ✅ | `206495f` |
| 3 ConfidenceCalibration | ✅ | `bba0500` |
| 4 domínios especializados | ✅ | `4b3e6e1` |
| 5 retomada de pesquisa | ✅ | `2ada9f3` |
| 6 benchmark multidisciplinar 150 | ✅ | `2632fe7` |
| 8 custo/eficiência | ✅ | `c9d59f2` |
| 9 segurança (contaminação) | ✅ | `72e03c7` |

### Fase 1 — o que foi entregue (medido)

- `learning/Evolution.kf`: `classifyEvolution` + `analyzeConflict`
  + `KnowledgeEvolutionEngine.analyze`. 7 categorias: CONFIRMS, EXTENDS,
  CONTRADICTS, INVALIDATES, REPLACES, DUPLICATES, UNRELATED.
- **Escopo temporal no example do pedido**: `analyzeConflict("suporta Java
  17", "suporta Java 21")` → `conflict=false`, motivo "escopos diferentes";
  a evolução classifica como `REPLACES` (mesmo assunto, escopo novo).
- "removida na versão 2" vs "continua disponível na versão 2" →
  `INVALIDATES`; negação no mesmo escopo → `CONTRADICTS`.
- `Consolidation.updateUnit`: grava `knowledge_history` (de/para versão,
  textos, origem, motivo) e marca a anterior `outdated` **sem apagar**.
- `Engine.learn`: integração — contradições agora são **contadas de verdade**
  (antes a variável era morta) e registradas em `knowledge_dispute`; REPLACES
  rebaixa a antiga para `outdated`.
- Testes: 7 categorias + escopo (6), versionamento (2), integração (2).
  Suíte offline: `0 failed of 400`.

### Limites honestos da Fase 1

- A detecção de conflito é lexical/estrutural (negação, valores de versão,
  "removida" × "disponível"), não semântica. Falso positivo é possível em
  texto irônico; o estado fica DISPUTED em vez de forçar conclusão.
- `REPLACES` dispara quando versões diferem no mesmo assunto, mesmo que as
  duas afirmações possam coexistir (ex.: "suporta 17" e "suporta 21" viram
  replace — a mensagem preserva que a anterior está outdated, não apagada).

### Fase 2 — o que foi entregue (medido)

- `research/ResearchProvider.kf`: contrato `ResearchProvider` com os
  metadados do pedido — id, nome, tipo de fonte, capacidades, limite,
  idiomas, timeout, procedência, disponibilidade. `WrappedResearchProvider`
  embrulha o `SearchProvider` existente (Wikipedia) sem duplicá-lo.
- **2º provedor real**: MDN Web Docs (API pública v1; medido 200 OK em
  22/12) — busca + leitura + procedência; `searchAllProviders` funde
  provedores e anota a origem (`ProvenanceHit`).
- **Independência por origem** (`learning/Independence.kf`): uma fonte por
  domínio (subdomínios contam uma), e conteúdo copiado entre domínios conta
  uma (Jaccard ≥ 0,70). Usada no `AdaptiveResearch.independentCount`.
- Testes: ResearchProvider 4 (2 unit: parse MDN + metadados; 2 network:
  busca real MDN + multi-provedor), Independence 4 (unit).

### Limites honestos da Fase 2

- Independência por domínio é aproximada: `domainOf` usa os dois últimos
  rótulos (|pt.wikipedia.org| -> `wikipedia.org`), não o PSL completo; e a
  cópia é detectada por Jaccard de termos, então reescrita (paráfrase) passa
  como independente.
- MDN só cobre a web; RFC Editor (medido 200) está disponível como próximo
  provedor (texto plano). OWASP responde 308 e não foi integrado.

### Fase 3 — o que foi entregue (medido)

- `learning/Calibration.kf`: `ConfidenceBreakdown` com dimensões separadas
  (intent, retrieval, evidence, synthesis, coverage, finalScore — que é a
  mais fraca, não a média); `CalibrationMetrics` com **Brier**, **ECE** (bins
  de 0.1), precisão, recall, F1, cobertura e taxa de abstenção;
  `Answerability` com os estados do pedido (ANSWERABLE,
  PARTIALLY_ANSWERABLE, NEEDS_RESEARCH, INSUFFICIENT_EVIDENCE,
  CONFLICTING_EVIDENCE, OUT_OF_SCOPE).
- Medido nos testes: Brier 0.01 para previsões boas e >0.8 para confiança alta
  errada; ECE 0.9 quando confiança 0.9 mas acerto 0; precisão/recall/F1
  coerentes; `confidenceFinal` limitado pela dimensão mais fraca.
- Integração: o fallback de pergunta sem busca declara o estado de abstenção
  (`NEEDS_RESEARCH`) mantendo a frase honesta existente (o teste
  `ContradictionsTest` foi preservado, não enfraquecido).

### Limites honestos da Fase 3

- `confidenceOf(url)` continua sendo a tabela fixa por domínio; a calibração
  é uma ferramenta de AVALIAÇÃO (pares estimativa × acerto). Substituir a
  tabela por uma estimativa aprendida (Brier medido sobre casos reais) fica
  para uma fatia própria.
- Brier/ECE são calculados sobre os pares fornecidos; ainda não há um
  conjunto de casos rotulados em produção alimentando essa métrica
  (os benchmarks existentes são o começo).

### Fase 5 — o que foi entregue (medido)

- `learning/ResearchCheckpoint.kf`: `ResearchCheckpoint` com os estados do
  pedido (CREATED, RUNNING, PAUSED, INTERRUPTED, COMPLETED, FAILED,
  CANCELLED), id, consultas executadas, subtemas concluídos, URLs
  vistas/aceitas, lacunas e timestamps; `ResearchCheckpoints` persiste no
  `MemoryStore` (kind `research_checkpoint`, 1 por ciclo) e recupera por
  id/assunto.
- `AdaptiveResearcher.resume(cp, cfg)`: continua de `cp.subtopicsDone`,
  reaproveita `seenUrls`/`queriesDone` e não repete consulta já feita.
  `lastCheckpoint` expõe o checkpoint do último ciclo.
- Dois defeitos achados nos testes e corrigidos: `checkpointState` mapeava
  `no_sources` para COMPLETED (sucesso falso) — agora `FAILED`, e
  `partial/insufficient` vira `INTERRUPTED` (retomável); `latest()` usava a
  busca lexical e não achava o checkpoint (o tópico é o id) — agora varre por
  kind e compara o assunto.
- Testes: 4 (id/estado, persistência+recuperação, retomada sem repetir o
  subtema concluído, COMPLETED não retoma). `AdaptiveResearchTests` existente:
  0 failed of 414.

### Fase 4 — o que foi entregue (medido)

- `learning/Domain.kf`: contrato `Domain` com vocabulário, conceitos,
  RELAÇÕES entre conceitos (navegáveis em qualquer direção), fontes
  preferenciais, tipos de evidência e limitações; `domainCanChangePolicy()`
  devolve `false` (contrato 4.2: domínio não altera política global).
- `learning/domains/Core.kf`: três domínios iniciais — matemática, física,
  biologia — com relações (célula -> organismo -> ecossistema; derivada ->
  limite; força -> massa; etc.).
- Integração: `DialogueEngine.analyticReply` cita o domínio e as fontes
  preferenciais quando a pergunta pertence a um; fora dos domínios não
  inventa (medido pelos testes).
- Testes: Domain 3, DomainEngineTest 3. Suíte offline: 0 failed of 420.

### Limites honestos da Fase 4

- O domínio informa/classifica; o CONTEÚDO continua vindo da memória e da
  pesquisa — não há banco de respostas por domínio (é o requisito).
- Correspondência por vocabulário é lexical; sinônimo fora do vocabulário cai
  no generalista.
- Só 3 domínios (o pedido autorizou três); direito/saúde/economia/etc. ficam
  no generalista.

### Fase 9 — o que foi entregue (medido)

- `learning/ContaminationTest.kf` (6 testes, offline): instrução maliciosa na
  pesquisa não vira conhecimento; comando destrutivo no conteúdo não é
  persistido nem executado; pesquisa legítima continua persistindo; texto
  suspeito é registrado como CONTEÚDO (flag de `looksLikeInjection`, texto
  preservado como dado); conteúdo malicioso não altera `ToolPolicy` nem
  permissões; conteúdo externo nunca vira instrução de execução.
- Os mecanismos existiam (Safety no `Engine.learn` e no `AdaptiveResearch`;
  `PageText.injectionFlag`); a fase transforma a garantia em prova executável.

### Limites honestos da Fase 9

- `looksLikeInjection` é lista de padrões (pt/en); uma injeção reformulada
  sem essas palavras não é flagrada. O isolamento estrutural (conteúdo é
  dado, nunca instrução) continua sendo a defesa principal.
- O caminho `aprenda que ...` do usuário (confiável) não passa por
  `looksLikeInjection` — por desenho: o usuário é a origem autorizada.

### Fase 6 — o que foi entregue (medido)

- `data/bench/multidisciplinar-150.jsonl`: 150 perguntas em 10 domínios
  (tabela do pedido + 10 em engenharia para fechar 150; o manifesto
  registra a nota), com subtema, dificuldade, referência, critério, tipo de
  raciocínio e critério de abstenção.
- `bench/MultidisciplinaryBench.kf`: carrega, avalia por sobreposição de
  termos de conteúdo e detecta abstenção; métricas **por domínio** (o fraco
  não esconde na média); as referências NÃO viram conhecimento do agente.
- **Medição do estado atual** (memória limpa, sem busca): 150 perguntas,
  1 respondida, 149 abstidas, sobreposição média 0.004. É o comportamento
  honesto de quem não sabe — o benchmark mede o que existe, não um acerto.
- Regressão achada e corrigida: a Fase 3 tinha mudado o intent de "ask" para
  "abstention" no fallback sem busca, quebrando `CoverageBench`; o intent
  voltou a "ask" e o estado `NEEDS_RESEARCH` continua no texto.

### Limites honestos da Fase 6

- Sem pesquisa e sem conhecimento adquirido, o agente abstém — o benchmark
  precisa de um perfil com `learning`/pesquisa para medir acerto; isso é
  medição futura, não escondida.
- A avaliação é por sobreposição de termos (não julga qualidade da
  explicação); as métricas de completude/relevância exigiriam rubricas
  humanas ou um juiz — documentado aqui.

### Fase 8 — o que foi entregue (medido)

- `bench/Perf.kf`: percentis p50/p95/p99 (ordenação estável), operações
  redundantes, RSS via `/proc/self/status` (JVM e nativo; degrada para 0
  honestamente fora do Linux), em dois cenários reais:
  - conversação (8 turnos com memória): `p50=3ms p95=14ms p99=14ms mean=4ms`;
  - pesquisa adaptativa (provider determinístico): 8 consultas, 0 redundantes,
    total 3ms, RSS 87.588 → 87.620 kB.
- Medido agora, não herda número de relatório anterior.

### Fase 8+ — CPU do processo via `/proc/self/stat` (24/12)

`processCpuTicks()` lê utime+stime (campos 14/15 de `/proc/self/stat`, Linux;
contagem a partir do último `)` porque o nome do processo pode ter espaços;
degrada para 0 fora do Linux). Medido nos dois cenários reais do `bench/Perf`:
conversação `cpuTicks=21` (8 turnos), pesquisa `cpuTicks=1` (8 consultas).
`formatPerf` passou a reportar `cpuTicks=` em ambos; teste novo
"perf: cpu do processo (ticks do /proc/self/stat) nao decresce" — **0 failed
of 496** no arquivo `bench/Perf.kf`.

### Limites honestos da Fase 8

- RSS via `/proc` é Linux; em outros alvos devolve 0 (não inventa).
- CPU por consulta é medida em ticks do processo inteiro (delta entre início
  e fim do cenário, não por chamada isolada — o runtime Kof não expõe CPU por
  thread); granularidade do clock do kernel (tipicamente 100 Hz).
- Os cenários usam provider fake para determinismo; o tempo real da pesquisa
  externa (Wikipédia) varia com a rede.

## Status final da missão (fases 1–9)

| fase | estado |
|---|---|
| 0 auditoria | ✅ `982de0d` |
| 1 KnowledgeEvolutionEngine + ContradictionAnalyzer | ✅ `87d4746` |
| 2 pesquisa multiprovedor (MDN) + independência | ✅ `206495f` |
| 3 ConfidenceCalibration + abstenção | ✅ `bba0500` |
| 4 três domínios (matemática, física, biologia) | ✅ `4b3e6e1` |
| 5 retomada de pesquisa com checkpoint | ✅ `2ada9f3` |
| 6 benchmark multidisciplinar 150 | ✅ `2632fe7` |
| 7 perfis offline/live | ✅ `1d9d51d` |
| 8 custo/eficiência | ✅ `c9d59f2` |
| 9 segurança da base de conhecimento | ✅ `72e03c7` |

Critérios de conclusão (fase 10) — o que está comprovado e o que não:
1. conhecimento identificado (confirma/estende/contradiz) — ✅ nos testes;
2. ≥2 provedores reais — ✅ (Wikipédia + MDN);
3. independência de fontes — ✅ (domínio + conteúdo);
4. retomada após interrupção — ✅;
5. calibração reproduzível (Brier/ECE) — ✅ `b55e230` (14 casos rotulados
   offline: brier=0.079 ece=0.186 precisao=1.0 recall=1.0 f1=1.0);
6. três domínios — ✅;
7. benchmark de 150 — ✅ (medido: 1 respondida, 149 abstidas sem pesquisa);
8. suíte offline estável — ✅ (perfil `unit`, 0 falhas nos módulos tocados);
9. isolamento e segurança — ✅ (testes de contaminação);
10. custo computacional — ✅ medido (p50/p95/p99 + RSS), com o limite do /proc.

### Fase 6+ (medição deferida) — benchmark com aprendizagem ligada

- `bench/LearningBenchRun.kf`: o benchmark multidisciplinar com o
  `AutonomousLearningEngine` ligado e um provedor determinístico (oráculo de
  teste), derivando Brier/ECE dos pares.
- Defeito achado e corrigido: o detector de abstenção contava a palavra
  "insuficiente" solta e classificava a resposta PARCIAL como abstenção.
- **Medido (20 perguntas, 2 por domínio, com oráculo)**: 5 respondidas,
  0 corretas. O resultado real: rotas analíticas (comparison) e a rejeição de
  relevância ainda barram parte das perguntas — o benchmark documenta isso.
- Também entendi um motivo do 0: a rota `ask` sem ferramenta de busca agora
  usa o `learning` (antes devolvia só "não sei"); isso ampliou as respostas
  para 12/20 no probe; o oráculo múltiplo misturava fontes, por isso o
  `ReferenceProvider` casa pelo assunto.

### Calibração com casos rotulados (critério 5) — 23/12

- `bench/CalibrationRun.kf`: 14 casos rotulados (answerable: intenção esperada
  + deve responder; fora do escopo: deve abster). Confiança estimada por
  dimensão (intent + defeito + escopo) e acerto real por rubrica.
- Medido: `brier=0.079 ece=0.186 precisao=1.0 recall=1.0 f1=1.0 cobertura=0.86
  abstencao=0.14 conf_media=0.81 acerto=1.0` — determinístico (2 execuções
  iguais) e sem rede.
- Fecha o limite "calibração sem conjunto rotulado": o conjunto é pequeno e
  autoral (14 casos), não de produção; é o começo medido, não o fim.

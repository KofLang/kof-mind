# Expansão de inteligência geral — auditoria (17/12/2026)

> branch `lab` @ `23a78bc` · diagnóstico medido executando o `DialogueEngine`
> (sem rede, para isolar falhas de composição/recuperação das de pesquisa).

## Método

12 perguntas representativas passaram pelo motor real com uma memória semeada
("fotossíntese é ...") e um `ToolRegistry` sem busca online — então o que
aparece é falha de composição/roteamento, não de rede.

| pergunta | intent | tamanho | resposta | veredito |
|---|---|---|---|---|
| o que é fotossíntese? | ask | 98 | "Segundo o que sei: fotossintese e o processo..." | ✅ correto |
| explique a fotossíntese em detalhes | teach_request | 197 | "não tenho lição montada para 'fotossintese em detalhes'" | ❌ **assunto poluído** + sem explicação a partir do que sabe |
| qual a diferença entre mitose e meiose? | ask | 95 | "não sei e não tenho busca" | ⚠ **comparação sem caminho próprio** (vira pergunta factual) |
| por que o céu é azul? | ask | 95 | idem | ⚠ causal sem caminho |
| como funciona uma bateria de lítio? | ask | 95 | idem | ⚠ mecanismo sem caminho |
| vantagens e desvantagens de energia solar | ask | 95 | idem | ⚠ análise sem caminho |
| como configurar um servidor nginx? | ask | 95 | idem | ⚠ "como fazer" sem caminho |
| o que é uma árvore binária de busca? | **research** | 63 | "O que você quer que eu pesquise?" | ❌ **classificação errada** ("busca"→verbo de pesquisa) |
| explique design patterns de forma aprofundada | teach_request | 221 | "não tenho lição montada" | ❌ assunto poluído |
| **compare REST e GraphQL** | **fact** | 116 | "Entendi. Guardei como informação sua: Compare rest é graphql" | ❌ **grava fato falso** |
| qual a capital da Austrália? | ask | 95 | "não sei" | ⚠ sem pesquisa (por design neste teste) |
| como fazer um bolo de cenoura? | ask | 95 | idem | ⚠ "como fazer" |

## As 10 perguntas da auditoria, respondidas

1. **Respondidas corretamente:** saudação, identidade, data/hora, cálculo,
   fatos ensinados (`aprenda que`) e recuperados por cobertura de sujeito,
   lições com roteiro (java/kof/POO), pesquisa explícita, engenharia (Fases A–H),
   aprendizagem autônoma (com provedor).
2. **Sem tratamento adequado:** comparação, causalidade, "como fazer",
   vantagens/desvantagens, pedido explícito de profundidade, e explicação de um
   assunto que está na memória mas não tem roteiro de aula.
3. **Falsos positivos:** `fact` engole frases que começam com verbo no
   imperativo ("compare X e Y" vira fato); `research` sequestra assuntos com a
   palavra *busca* ("árvore binária de busca"); `teach_request` carrega o
   modificador de profundidade dentro do assunto.
4. **Conhecimento não recuperado:** `knowledge` (aprendido) só é usado como
   resposta quando a pergunta é formulada como ensinamento; uma pergunta
   explicativa não reusa as unidades de conhecimento já adquiridas.
5. **Respostas curtas por compositor:** o `ResponsePlan` existe, mas só duas
   rotas o usam (ensino, clarificação); as demais respostas são strings
   concatânicas de 1–3 linhas. Não há níveis de profundidade.
6. **Respostas curtas por falta de evidência:** sim — sem pesquisa, 95
   caracteres de aviso. É honesto, mas não há resultado parcial.
7. **Pesquisa que termina cedo:** `websearch` devolve ≤ 3 trechos e o motor
   usa o primeiro; não há iteração por lacuna (o `AutonomousLearningEngine` tem
   decomposição, mas o caminho de pergunta comum não o usa).
8. **Ferramentas fora do Planner:** `shell`, `git`, `repofs`, `code` ficam no
   ToolRegistry mas o Planner legado só conhece calculator/filesystem/websearch.
   (O `EngineeringAgent` cobre engenharia por outro caminho.)
9. **Contaminação da memória:** `observeFact` é a única rota que grava afirmação
   do usuário automaticamente para qualquer frase `fact` — inclusive
   "compare REST e GraphQL". A aprendizagem autônoma já rejeita irrelevante,
   mas essa rota não filtra.
10. **Duplicação:** `DeepResearch` (política de evidência) e o
    `AutonomousLearningEngine` (coleta/consolidação) têm sobreposição parcial;
    `synthesisOf` reimplementa formatação. Nenhum dos dois é usado pelo caminho
    de pergunta comum.

## Mapa de componentes que serão modificados

| arquivo | mudança | risco |
|---|---|---|
| `core/ResponseComposer.kf` | **novo** `ResponseDepth` (Level 1–5), escolha determinística de profundidade, compositor que monta seções completas | baixo (novo código, testável puro) |
| `core/ConversationalIntelligence.kf` | `subjectOf` remove modificadores de profundidade; atos `comparison`/`causal`/`howto`/`analysis`; `explain` sem roteiro usa o que sabe | médio |
| `core/Intent.kf` | "busca" só é verbo de pesquisa no início ou após conector (não em "árvore de busca") | médio |
| `core/DialogueEngine.kf` | `observeFact` não grava imperativos; rotas novas consultam memória → conhecimento → pesquisa; profundidade explícita | médio |
| `learning/Profile.kf` | parâmetros de qualidade de resposta (defaultDetailLevel, minimumAnswerCompleteness, ...) | baixo |
| `research/` + `learning/` | pesquisa adaptativa por lacuna (sem duplicar `DeepResearch`) | alto — fica para fatia própria |

## Ordem das fatias (uma por commit)

- **B1** — `ResponseDepth` + compositor de resposta completa + perfil de qualidade.
- **B2** — distinção fina de atos: comparação, causal, "como fazer", análise;
  assunto sem modificador de profundidade; "explique X" usando conhecimento.
- **B3** — correção da classificação (`research` só com verbo) e bloqueio do
  `observeFact` para imperativos.
- **B4** — `KnowledgeCoverageAnalyzer`: o que falta, o que existe, se pesquisa.
- **B5** — benchmark de cobertura com rubricas (> 40 perguntas sem rede).

## Restrições respeitadas

- Sem LLM, sem Transformers, sem banco de respostas prontas.
- O classificador de intenção continua o ponto de entrada.
- Determinismo: toda escolha de profundidade e de rota é por regra explícita.
---

## Resultado das fatias B1–B5 (medido, 17/12)

| fatia | entrega | commit |
|---|---|---|
| B1 | `ResponseDepth` (Levels 1–5) + `FullAnswer`/`renderAnswer` + `ResponseProfile` | `ed51d67` |
| B2+B3 | atos `comparison`/`causal`/`howto`/`mechanism`/`analysis`; `stripDepthModifiers`; `research` só com verbo; `observeFact` não grava imperativo | `409d8ee` |
| B4+B5 | `KnowledgeCoverageAnalyzer` integrado ao fallback + benchmark de rubricas | `8c36d9d` |

### Antes → depois, pelo CLI real (as mesmas perguntas da auditoria)

| pergunta | antes | agora |
|---|---|---|
| compare REST e GraphQL | `fact` → gravava *"Compare rest é graphql"* | `comparison` → pede critérios, oferece pesquisa; **nada gravado** |
| por que o céu é azul? | "Não sei ... (assunto desconhecido)" | `causal` → explica a lacuna e oferece pesquisa do mecanismo |
| como configurar um servidor nginx? | idem | `howto` → pede o procedimento verificado ou oferece documentação |
| como funciona uma bateria? | idem | `mechanism` |
| o que é uma árvore binária de busca? | `research` → "O que você quer que eu pesquise?" | `ask` normal |
| explique a fotossíntese em detalhes | lição *"fotossintese em detalhes"* | assunto limpo → usa o que já sabe / aprende |
| vantagens e desvantagens de energia solar | `ask` genérico | `analysis` |

### Medições

- **Auditoria (antes):** 12 perguntas — 1 correta, 11 com defeito de rota/
  composição; 1 delas **gravava fato falso** na memória.
- **Benchmark de rubricas (depois, sem rede):** 15/15 PASS — intenção 0
  falhas, conteúdo 0, defeito 0 (`bench/CoverageBench.kf`).
- **Regressão:** ConversationSuite, TranscriptFixes, EngineTests,
  CoverageEngineTest, ApprovalConversation — `0 failed of 385`.

### Limites honestos desta entrega

- Os atos analíticos **respondem com o que há na memória**; quando não há,
  oferecem pesquisa em vez de inventar. A resposta completa nível 3–5 depende
  de conhecimento/pesquisa real; os níveis estão implementados e testados,
  mas só ficam ricos quando a fonte existe.
- `renderAnswer` já corta por limite e evita redundância; a seção de evidências
  só aparece em nível 5 (pesquisa), então respostas locais não citam fontes
  externas — por desenho.
- A pesquisa adaptativa por lacuna (parâmetros `researchDepth`,
  `minimumSubtopicCoverage`, `stopWhenSufficient`, retomada) **não entrou**
  neste incremento: é a próxima fatia e exige integrar
  `AutonomousLearningEngine` ao caminho de pergunta comum sem duplicar
  `DeepResearch`.
- Recuperação híbrida (sinônimos/relações) também ficou para depois; hoje a
  busca é lexical com cobertura por tipo.

### Suíte completa (execução de ~7h17, commit 4b0eea8)

- **115 arquivos verdes, 2 com falha.**
- As 2 falhas são o **mesmo** teste de rede ao vivo da Wikipédia
  (`websearch tool retorna linhas citáveis`, `pesquisa cita a fonte`),
  embutido em `NeuralBridge.kf` e `DialogueBank.kf`; os dois passam isolados
  com 0 falhas quando a rede está de pé (`0 failed of 386` cada).
- Por pacote: bench 8/0, cli 1/0, core 32/1, http 3/0, learning 6/0,
  memory 5/0, neural 22/0, research 6/0, runtime 3/1, tools 28/0. As duas
  falhas de arquivo são o teste de rede acima.
- Aumento de testes nesta missão: 386 mensagens de suíte (era 333) —
  +12 ResponseDepth, +10 CoverageClassification, +7 CoverageEngine,
  +6 KnowledgeCoverage, +1 CoverageBench, +6 atos/Coverage.

---

## Fatias B6–B8 (18/12): pesquisa adaptativa por lacuna e recuperação híbrida

| fatia | entrega | commit |
|---|---|---|
| B6 | `learning/AdaptiveResearch.kf` — pesquisa que itera por subtemas, mede cobertura, gera complementares e para com motivo explícito | `b5070f0` |
| B7 | `memory/HybridRecall.kf` — sinônimos PT-BR declarados + radical simétrico + filtro por tipo, sobre o MemoryStore | `0defc74` |
| B8 | integração no DialogueEngine (`coveredKnowledge`, `answerQuestion`, `research`) e CLI | `d0589dc` |

### O que a pesquisa adaptativa faz (medido)

- Config com `maximumIterations`, `maximumSources`, `maximumSubtopics`,
  `minimumIndependentSources`, `minimumRelevance`, `minimumSubtopicCoverage`,
  `stopWhenSufficient`, `allowPartialResults`, `contradictionAnalysis`.
- Ciclo: consulta por subtema → cobertura → consultas complementares para o
  que faltou (ex.: `X exemplos`, `X riscos e limitações`) → repete.
  Nunca repete a mesma consulta (verificado: 0 duplicadas).
- Resultado só é `complete` com cobertura ≥ piso e fontes independentes ≥
  mínimo; senão `partial`/`insufficient`/`no_sources` com motivo e lacunas.
- Rejeita fonte com padrão de injeção.

### Recuperação híbrida (medido)

- sinônimo: "automóvel" recupera "carro" (antes: não).
- flexão: "bactérias" recupera "bacteria" (antes: não; o radical antigo
  gerava "bacteri" != "bacteria" e "carr" != "carro").
- filtro por tipo (`knowledge` vs `declarative`) e ordenação determinística
  (score desc, id asc).
- defeito achado no caminho: "sao" não era stopword e virava o sujeito da
  pergunta "o que são bactérias?"; auxiliares adicionados a `isStopword`.

### Limites honestos

- A expansão de sinônimos é uma tabela PT-BR **declarada** (não embedding);
  cobre ~35 grupos comuns. Termo fora da tabela volta à busca lexical.
- O radical corta um sufixo plural; formas irregulares não casam.
- A pesquisa adaptativa usa o único provedor aberto medido (Wikipédia PT);
  assunto fora dela dá `no_sources`, não invenção.
- `contradictionAnalysis` está no config e é aceito, mas a detecção de
  contradição entre fontes ainda não foi implementada (fica para a próxima
  fatia, junto com retomada de pesquisa interrompida).

### Suíte ao final das fatias

- testes novos: AdaptiveResearchTests 9, HybridRecall 6,
  HybridIntegrationTest 5 — **0 failed of 406** nos módulos.
- regressão de conversa (8 arquivos): 0 failed of 406 cada.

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
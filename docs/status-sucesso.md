# Critério de sucesso — estado medido

> 15/12/2026 · todos os itens abaixo têm prova executada (`kof test`, `kof run`,
> `kof build --target native`)

## Núcleo (fases 1–7)

| requisito | estado | prova |
|---|---|---|
| conversação coerente em PT-BR | ✅ | EngineTests 8 cenários; REPL real |
| memória entre sessões | ✅ | sessão 1 ensina, sessão 2 (novo processo) responde |
| recuperação de conhecimentos | ✅ | recall "o que você sabe", busca por similaridade |
| pesquisa externa | ✅ | provedor Wikipédia PT-BR live (UA medido), tool websearch |
| consulta opcional ao Gemini | ✅ | GeminiProvider REST + grounding opt-in; sem chave → offline honesto |
| aprendizado de conhecimento | ✅ | "aprenda que ..." → declarativo com origem/confiança; contradição → hipótese |
| execução de ferramentas | ✅ | calculator, filesystem confinado, http, memória; auditoria JSONL |
| planejamento multi-etapas | ✅ | Planner UNDERSTAND→…→RESPOND, replan de websearch→webreader |
| encadeamento de tarefas | ✅ | "calcule X e salve no arquivo Y" (ChainTests/PlannerWire) |
| funcionamento sem internet | ✅ | sem rede: memória + regras + calculadora; HTTP cai em erro honesto |
| sem Transformers | ✅ | GRU, Word2Vec skip-gram, softmax — todos em Kof puro |
| API HTTP | ✅ | POST /chat, GET /health, /memory (smoke ao vivo) |
| benchmarks | ✅ | docs/benchmarks.md (motor ~2.7ms/turno, rede ~0.05ms) |
| execução nativa | ✅ | binário x86-64: 8,5 MB RSS, 60 ms (contornos #1228-#1231) |

## Agente (fase 8+)

| capacidade | estado | prova |
|---|---|---|
| decisão autônoma (decompor objetivo e executar) | ✅ | `/objetivo qual a capital do Ceará e calcule 7*6` → 2 passos ([user] memória, [ferramentas] 42.0) |
| auto-consulta à internet quando não sabe | ✅ | `DialogueEngine.lookUp`; agente pesquisa e declara falha honesta |
| sessões longas (compactação) | ✅ | LongSession 2 testes (20→6 turnos, janela preservada) |
| multicontexto (chat/código/revisão/opinião) | ✅ | `Mode` 5 testes; E2E no CLI |
| revisor sênior de código Kof | ✅ | `Reviewer` 5 testes; revisou arquivo real do GitHub (258 linhas, 6 funções, 5 testes) |
| revisão por arquivo ou URL | ✅ | `revise caminho/x.kf` e `revise https://…` medidos |
| ferramenta de código (criar/ler/compilar) | ✅ | `CodeTool` 2 testes, `process.run` sem shell, confinado |
| corpus Kof para exemplos | ✅ | 856 blocos reais (idioms/exemplos/learn), com origem |
| recusa honesta sem inventar | ✅ | AntiRefusalTest 3 + CodeRetriever: sem match → diz que não tem |
| permissão para efeitos externos | ✅ | `/permitir write` medido (recusa sem, grava com) |

## Qualidade neural (medida)

| métrica | valor | como |
|---|---|---|
| validação de intenções | 0.877 | split 1/5 estratificado, 388 frases |
| holdout externo (frases nunca vistas) | 20/20 | `Holdout` |
| BPTT na GRU | +0.063 dev (0.797→0.859) | ablação controlada, mesma divisão |
| estabilidade | 200 épocas sem NaN, clipping 1.0 | `NumericStability` |
| busca em 5000 entradas | 113 → 42 ms (1ª) / 30 ms (difusa) | índice invertido |

## Limitações honestas

- **Não gera código novo**: devolve o bloco real mais próximo do corpus com a
  origem e manda compilar. Sem token em comum, recusa.
- **Não é um modelo de linguagem**: conversa sobre o que aprendeu/pesquisou;
  composição por regras+memória, não geração livre de frases.
- Respostas conversacionais do banco (318 pares PT-BR) são reais e citadas;
  não são geradas pelo decoder (que continua na fila).
- Corpus de linguagem: 29 artigos CC BY-SA (~140 KB) + 856 blocos de Kof.
- Validação 0.877 em 388 frases; a generalização acompanha o volume de dados.

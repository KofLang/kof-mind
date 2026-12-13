# Critério de sucesso — estado medido

> 13/12/2026 · todos os itens abaixo têm prova executada (`kof test`, `kof run`, `kof build --target native`)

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
| funcionamento sem internet | ✅ | sem rede: memória + regras + calculadora; repo HTTP cai em erro honesto |
| sem Transformers | ✅ | GRU, Word2Vec skip-gram, softmax — todos em Kof puro |
| API HTTP | ✅ | POST /chat, GET /health, /memory (smoke ao vivo) |
| benchmarks | ✅ | docs/benchmarks.md (motor ~2.7ms/turno, rede ~0.05ms) |
| execução nativa | ✅ | `kof build src/Main.kf --target native` roda sessão completa: 8,5 MB RSS, 60 ms (contornos de #1228-#1231 documentados) |

## Limitações honestas

- Validação da rede neural 0.59 em dataset de 160 frases; a generalização
  cresce com o corpus, não com arquitetura (GRU está correta e treina).
- Respostas geradas por regras+memória+composição — o agente NÃO é um modelo
  de linguagem; conversa sobre o que sabe e pesquisa o que não sabe.
- Corpus de 12 artigos CC BY-SA; dados em `data/corpus` + manifesto.

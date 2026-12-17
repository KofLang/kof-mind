# Aprendizagem autônoma — 16/12/2026

> branch `lab` · commits `191ce26`, `c9a23f4`
> tudo medido executando o código e o CLI com a Wikipédia real.

## O que foi reutilizado (nada duplicado)

| componente existente | uso |
|---|---|
| `research/Provider` (`SearchProvider`, `ProviderHit`) | coletor injetável — Wikipédia no runtime, FakeProvider nos testes |
| `research/Safety` (`looksLikeInjection`, `sanitizeExternalText`) | conteúdo externo é DADO; injeção não vira conhecimento nem instrução |
| `memory/MemoryStore` (`remember`, `search`, `byKind`) | persistência confirmada (kinds `knowledge`, `episodic_learning`) |
| `core/ConversationalIntelligence` | ato `teach_request` aciona a aquisição |
| `core/DialogueEngine` | orquestração conversacional |

## Módulos novos (`kofmind.learning`)

- **Profile.kf** — todos os parâmetros do pedido (learningMode on_demand,
  researchDepth standard, minimumSources 2, maximumSources 12,
  maximumResearchIterations 5, minimumRelevance 0.70, minimumConfidence 0.75,
  persistAutomatically, requireHumanApproval, allowKnowledgeInference,
  refreshPolicy, knowledgeTTL, maxMemoryPerTopic), validateProfile e
  independência de fonte por URL normalizada.
- **Planning.kf** — decomposição em subtemas (prompt injection: definição,
  mecanismo, direta, indireta, ataques a agentes, exfiltração, isolamento,
  mitigação, testes) e relevância real com componentes explícitos
  (tema/frase/cobertura). OGM, novela e astronomia são rejeitados como
  irrelevantes para "prompt injection".
- **Consolidation.kf** — Evidence com tipo e estado (candidate/supported/
  verified/disputed/rejected/outdated), KnowledgeUnit com proveniência e
  versão, deduplicação, atualização versionada (a antiga é preservada).
  Persistência só conta como salva depois de reler o id no store.
- **Engine.kf** — ciclo completo: lacuna, plano, coleta, relevância,
  consolidação, persistência confirmada, validação por recuperação,
  registro (episodic_learning); learnedStatus lê o registro real.
- **LearningBenchTest.kf** — 10 cenários do pedido com coletor determinístico.

## Prova pelo CLI real (`kof run src/Main.kf`, Wikipédia ao vivo)

```
me ensina fotossintese -> Aprendi sobre fotossintese (10 unidades, 10 fontes aceitas)
ja aprendeu?           -> Sim, aprendi sobre fotossintese. complete, 10 fontes,
                          confianca 0.8, validacao 100/100.

me ensina kubectl      -> Nao consegui aprender sobre kubectl: pesquisa nao
                          retornou fontes.
ja aprendeu?           -> Tentei aprender sobre kubectl. insufficient, 0 fontes,
                          nada foi persistido.
```

A Wikipédia PT não tem "kubectl" (medido: totalhits=0) — o agente declarou a
limitação em vez de inventar.

## Defeitos achados pela validação real (corrigidos)

| sintoma | causa | correção |
|---|---|---|
| "já aprendeu?" dizia "Sim, aprendi" após falha total | status não distinguia sucesso de tentativa | "Tentei aprender" quando outcome não é complete/partial |
| assunto perdia preposição ("risoto de cogumelos" para "risoto cogumelos") | filtro removia "de" em qualquer posição | só remove scaffolding à esquerda |
| após 10 unidades, "já aprendeu?" dizia "não aprendi" | as unidades knowledge empatavam e empurravam o registro fora dos 10 | learnedStatus busca direto por kind + tópico |

## Limites honestos

- A coleta real usa a Wikipédia PT-BR (único provedor aberto medido
  disponível); assuntos fora dela resultam em "insufficient", não invenção.
- learningMode assisted/autonomous e requireHumanApproval agora PAUSAM a
  consolidação: a síntese é persistida como `knowledge_pending`, nunca como
  conhecimento, e o usuário decide com "sim"/"não". Ver seção abaixo.
- O tipo fino da unidade (risco/mitigação/exemplo) é por regra simples sobre
  o título da fonte.

## Suíte completa (execução de ~7h33, commit c9a23f4)

- 100 arquivos verdes, 8 com falha.
- As 8 falhas são UM teste de rede ao vivo (Wikipédia:
  `provedor wikipedia responde ao vivo`, `pesquisa cita a fonte`,
  `websearch tool`) que a suíte embute em cada arquivo e que falhou por
  ConnectException durante a execução longa. Com rede de pé, os 9 arquivos
  afetados (AutonomousAgent, EngineTests, CitationTest, OpsMemoryTests,
  AgentPlanTests, ChainTests, CodeTool, EngineeringAgentTests, FileSystem)
  passam com 0 falhas.
- `kofmind.learning`: 5 arquivos, 0 falhas (Profile 4, Planning 6,
  Consolidation 4, Benchmark 10, Engine via integração).
- Nenhuma falha de lógica de aprendizagem, memória, neural ou ferramentas.

## Aprovação humana na consolidação (incremento 17/12)

O perfil `assisted` (ou qualquer modo com `requireHumanApproval`) pausa
**antes** de persistir. A síntese é guardada como `knowledge_pending` — não é
conhecimento — e a decisão do usuário a converte ou a descarta:

| decisão | efeito |
|---|---|
| `approve` | persiste as unidades e registra o ciclo `complete` |
| `reject` | remove TODAS as pendências do assunto, nada é gravado |
| silêncio | a pendência fica recuperável entre sessões |

Medido pelo CLI (`KOFMIND_LEARNING_MODE=assisted`, Wikipédia ao vivo):

```
me ensina fotossintese -> Pesquisei sobre fotossintese e preparei esta sintese
                          (nada foi gravado ainda): ...
sim                    -> Guardei o conhecimento sobre fotossintese (10 unidades).
ja aprendeu?           -> Sim, aprendi. complete, 10 fontes, validacao 100/100.
```

Defeitos achados e corrigidos nesta fatia:
- a pendência do ciclo anterior não era removida ao rejeitar (vazava)
- `já aprendeu?` relatava o ciclo **antigo** (`awaiting-approval`) depois de
  aprovar; agora o ciclo mais recente do assunto vence.

Testes: `learning/ApprovalTests.kf` (6) e `core/ApprovalConversationTest.kf`
(4), cobrindo pausa, persistência da pendência, approve, reject, decisão
indevida e estado final consistente.

## Suíte completa com a aprovação (execução de ~7h02, commit e9a5312)

- 107 arquivos verdes, 3 com falha.
- As 3 falhas são o **mesmo** teste de rede ao vivo (Wikipédia) que a suíte
  embute em cada arquivo: `pesquisa cita a fonte`, `provedor wikipedia
  responde ao vivo`, `resposta desconhecida cita Wikipédia`. Apareceram em
  `CitationTest`, `Planning` e `RepoFs`; os três passam isolados com rede
  (`0 failed of 343` cada).
- Por pacote: bench 6/0, cli 1/0, core 27/1, http 3/0, learning 5/1,
  memory 5/0, neural 22/0, research 6/0, runtime 4/0, tools 27/1 — as duas
  falhas de core/learning e tools são o teste de rede acima.
- Nenhuma falha de lógica de aprendizagem, aprovação, conversa, neural ou
  ferramentas.

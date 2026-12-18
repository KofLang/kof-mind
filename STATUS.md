# kof-mind — status, auditoria e evolução

> branch `lab` · HEAD `322ec24` · atualizado 18/12/2026
> Todos os números abaixo foram medidos executando o código; nada foi inferido.

---

## 1. O que foi implementado (checklist do prompt original)

| # | item | estado | onde |
|---|---|---|---|
| 1 | core: intenção → memória → ferramentas, resposta PT-BR | ✅ | `core/DialogueEngine.kf`, `core/Intent.kf`, `core/ConversationalIntelligence.kf`, `core/ResponseComposer.kf`, `core/ResponseDepth.kf` |
| 2 | memória episódica/conversacional + expiração + fato × hipótese | ✅ | `memory/MemoryStore.kf`, `memory/Episodes.kf` (`expireOlderThan`, `recallWithPrecedence`), `memory/HybridRecall.kf` |
| 3 | Planner com os 8 estados, permissões, encadeamento | ✅ | `tools/Planner.kf` (`enum PlanState` + `{resultado}` + `Permissions`), `tools/Runtime.kf` (autorização central por operação) |
| 4 | WebSearch/WebReader no registry + Gemini opcional offline | ✅ | `research/SearchTools.kf`, `research/LlmProvider.kf` (OfflineProvider sem chave) |
| 5 | neural: subpalavra, Word2Vec, GRU, classificador, dataset com manifesto, treino reprodutível | ✅ | `neural/` (22 arquivos), `data/train/MANIFESTO.md` |
| 6 | benchmarks + build nativo | ✅ com ressalva | `bench/`, binário nativo 1,5 MB; catálogos do boot desligáveis (Kof4j#1237) |
| 7 | CLI em `src/kofmind/cli/Main.kf` + API HTTP | ✅ | `cli/Main.kf` (+ entrypoint fino `src/Main.kf`), `http/HttpApi.kf` (sessão isolada + token) |

### Módulos além do checklist (pedidos posteriores)

- `learning/` — aprendizagem autônoma: perfil configurável, planejamento por subtemas, **relevância real** (rejeita conteúdo impertinente), consolidação com proveniência/versão, persistência confirmada, aprovação humana, **pesquisa adaptativa por lacuna**.
- `tools/` de engenharia — ToolRuntime, Shell (allowlist), Git (sem destrutivo), RepoFs, Editor cirúrgico com hash, CodeIndex incremental, AgentLoop com limites e detecção de ciclo, EngineeringAgent.
- `core/Coverage.kf` — atos analíticos (comparação, causal, como fazer, mecanismo, análise).
- `core/KnowledgeCoverage.kf` — mede o que se sabe/falta antes de declarar desconhecimento.

### CLI, o que funciona hoje

```
me ensina java                       -> lição em 6 passos, com continuidade
me ensina fotossíntese               -> pesquisa, aprende, sintetiza (Wikipédia ao vivo)
já aprendeu?                         -> lê o registro real do ciclo
compare REST e GraphQL               -> comparação com critérios (não grava fato falso)
por que o céu é azul?                -> causal, declara a lacuna e oferece pesquisa
o que é árvore binária de busca?     -> pergunta normal (não vira pesquisa)
pesquise sobre fotossíntese          -> 6 consultas, 3 fontes aceitas, 50% cobertura, parcial honesto
KOFMIND_LEARNING_MODE=assisted       -> pausa e pede "sim"/"não" antes de gravar
```

---

## 2. Auditoria de falhas (o que estava errado e foi corrigido)

| defeito | impacto | correção | prova |
|---|---|---|---|
| **"compare REST e GraphQL" gravava "Compare rest é graphql" na memória** | fato falso persistido | imperativo não vira fato; rota analítica própria | `CoverageEngineTest` |
| GRU: reset gate `r ⊙ bhn` no forward e `dz` com sinal invertido | modelo não era GRU canônica | equações corrigidas; `wx/ux` mortos removidos | `GruGradCheck` erro **5,1e-11** |
| `ToolRegistry.execute()` não checava política | **bypass de autorização** em chamadas diretas | guard central por operação | `GuardTests` |
| `HttpApi` com engine único compartilhado | sem isolamento por usuário | `SessionTable` por `X-Session` + token | `ApiSessionTest` |
| "vários cores" — `charAt` O(índice) no nativo | boot nativo de 380 s | catálogos configuráveis; **0,01 s / 7 MB** | Kof4j#1237 |
| `time.formatInstantIso` ausente no nativo | binário não compilava | `time.todayIso()` | Kof4j#1236 |
| "já aprendeu?" dizia "Sim, aprendi" após falha total | mentia sobre sucesso | "Tentei aprender" | `ApprovalConversationTest` |
| "bactérias" não recuperava "bacteria"; radical "bacteri"≠"bacteria" | memória "surda" a flexão | radical simétrico | `HybridRecall` |
| "são" não era stopword → virava sujeito | cobertura errada | auxiliares em `isStopword` | `HybridIntegrationTest` |
| resposta telegráfica para pergunta complexa | qualidade | `ResponseDepth` N1–N5 | `ResponseDepth` 12 testes |
| "então pesquisa", "árvore de busca" | rota errada | verbo de pesquisa só no início/após auxiliar | `CoverageClassificationTest` |

### Falhas abertas / limites honestos

- **Pesquisa só tem um provedor real** (Wikipédia PT-BR). Fora dela: `no_sources`, não invenção.
- **`contradictionAnalysis` no config, sem implementação ainda.**
- **Retomada de pesquisa interrompida** não existe.
- **Lições** (TeachingEngine) existem para java, kof e orientação a objetos; outros assuntos vão para pesquisa.
- **Sinônimos** são tabela declarada (~35 grupos), não embedding; termo fora da tabela volta à busca lexical.
- **`Time`/`date` no nativo** só via `todayIso` + aritmética de ms.
- **Testes de rede ao vivo** (Wikipédia) são instáveis durante suítes longas — provados verdes quando a rede está de pé.

---

## 3. Resultados dos testes (medidos)

| conjunto | resultado |
|---|---|
| métricas conversacionais (`bench/ConversationalMetrics`) | **19/19** — intenção 9/9, continuidade 3/3, recusa indevida 6/6, determinismo 1/1 |
| benchmark de cobertura (`bench/CoverageBench`, rubricas, sem rede) | **15/15 PASS** — intenção 0 falhas, conteúdo 0, defeito 0 |
| benchmark agentic (repo real) | **9/9 PASS** |
| aprendizagem (`rolling`) | benchmark 10/10, aprovação 6/6, integração 5/5 |
| pesquisa adaptativa | 9/9 (parada explícita, lacunas, sem consulta repetida, injeção rejeitada) |
| recuperação híbrida | 6/6 + integração 5/5 |
| suíte completa (última execução concluída) | **115 arquivos verdes, 2 falhas = 1 teste de rede**, provados verdes com rede |
| GRU | gradiente analítico × numérico: **5,1e-11**; dev **0,877** |

Observação: a suíte completa re-executa todos os ~406 testes por arquivo (~7 h). A execução em curso estava em `neural/Attention` com **0 falhas**.

---

## 4. Evolução real

```
Dia 1   core PT-BR + memória + ferramentas + pesquisa        (fases 1–4)
        neural em Kof puro: GRU, Word2Vec, classificador     (fase 5)
        benchmarks + nativo 8,5 MB                           (fase 6)
        CLI + API HTTP                                       (fase 7)

Missão auditoria (12/16)
        GRU corrigida e provada por gradiente numérico; bypass de
        autorização fechado; API com sessão isolada

Missão conversacional (12/16)
        camada pragmática (ensino × aprendizado × armazenamento),
        TeachingEngine real, estado de atividade, mensagens curtas
        ("continua", "não entendi") tratadas em contexto

Missão aprendizagem (12/16)
        perfil, planejamento, relevância que rejeita OGM/novela para
        "prompt injection", consolidação com proveniência, validação
        por recuperação, benchmark 10/10; depois aprovação humana

Missão cobertura (12/17)
        auditoria de 12 perguntas: 11 com defeito, 1 gravando fato falso
        → atos analíticos, ResponseDepth N1–N5, KnowledgeCoverageAnalyzer,
          benchmark de rubricas 15/15

Missão pesquisa/recuperação (12/18)
        pesquisa que itera por lacuna e nunca declara completo sem cobertura
        recuperação por sinônimo e flexão no motor
```

### Comparação direta (antes → agora, medido pelo CLI)

| pergunta | antes | agora |
|---|---|---|
| compare REST e GraphQL | grava fato falso | comparação, oferece critérios/pesquisa |
| por que o céu é azul? | "Não entendi" | causal, declara limite |
| o que é árvore binária de busca? | pesquisa errada | pergunta normal |
| me ensina fotossíntese | "não tenho lição" | pesquisa, aprende, sintetiza |
| pesquisar assunto complexo | 3 trechos, "pronto" | 6 consultas, cobertura + lacunas, parcial honesto |
| boot nativo | ~380 s | 0,01 s (sem catálogos) |

---

## 5. O que falta para o critério de sucesso completo

1. Detecção de contradição entre fontes e retomada de pesquisa.
2. Mais domínios especializados além de engenharia (o generalista cobre o resto por pesquisa).
3. Provedor de pesquisa adicional (hoje só Wikipédia PT-BR).
4. Suíte completa estável sem depender da rede (mover testes ao vivo para um perfil opcional).
5. Benchmark multidisciplinar de 150 perguntas (existem 15 + 16 + métricas; falta o volume pedido).

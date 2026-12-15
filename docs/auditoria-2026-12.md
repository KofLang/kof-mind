# Auditoria técnica — 15/12/2026

> baseline: commit `3b01b4f` (branch `lab`) · suíte antes: 60 arquivos verdes
> todas as afirmações abaixo foram medidas no código real, não inferidas.

## Mapa do projeto

| módulo | arquivos | papel |
|---|---|---|
| `core` | Text, Intent, Facts, Context, Mode, DialogueEngine, AutonomousAgent, LongSession, Reviewer, NeuralBridge | motor de diálogo, modos, agente |
| `memory` | MemoryStore, Episodes | JSONL, índice invertido, episódica, consolidação |
| `tools` | ToolSpec, Calculator, FileSystem, HttpClient, MemoryTool, CodeTool, Planner, Audit | contratos, execução, permissões |
| `research` | Provider, WebReader, Safety, LlmProvider, SearchTools, DeepResearch | busca, leitura, verificação |
| `neural` | Vec, Vocab, Gru, Word2Vec, Classifier, Dataset, Holdout, Trainer, Seq2Seq, Attention, CodeRetriever | rede em Kof puro |
| `runtime` | Json, Fs, HttpApi, LivroIndex | IO, API HTTP, índice do livro |

## Matriz de problemas (severidade × impacto)

| # | problema | severidade | impacto funcional | impacto em desempenho | estado |
|---|---|---|---|---|---|
| 1 | **GRU: reset gate aplicado errado no forward** (`r ⊙ bhn` em vez de `r ⊙ (Un·h + bhn)`) | **crítico** | o modelo não era uma GRU canônica | — | ✅ CORRIGIDO |
| 2 | **GRU: `dz` com sinal invertido no backward** (`n - hPrev` em vez de `hPrev - n`) | **crítico** | gradiente do portão de atualização apontava para o lado errado | — | ✅ CORRIGIDO |
| 3 | **GRU: parâmetros mortos `wx`/`ux`** (inicializados, contados em `paramCount`, nunca usados) | alto | contagem de parâmetros inflada e vetores de snapshot inúteis | memória e JSON de snapshot maiores | ✅ REMOVIDOS |
| 4 | **`bptt` nunca era validado** numericamente | crítico | o erro 1/2 passou despercebido desde a Fase 5 | — | ✅ teste de gradiente criado (`GruGradCheck`) |
| 5 | **Ablação BPTT media um modelo errado** (dev 0.859 vinha da GRU quebrada) | alto | número registrado em benchmarks era de um modelo não canônico | — | ✅ REMEDIDO: dev 0.877 com GRU correta |
| 6 | API HTTP: engine único compartilhado entre sessões | alto | sem isolamento real por usuário | — | ⏳ Fase A/segurança |
| 7 | Seq2Seq colapsa com > 1 par | médio | não gera respostas de conversação | — | ⏳ documentado, experimento isolado |
| 8 | Atenção: `v` e `Ua` não recebem gradiente analítico | médio | o mecanismo lê certo mas não "aprende a olhar melhor" | — | ⏳ Fase F |
| 9 | Consulta ao livro por pergunta re-tokeniza 18 capítulos | baixo | latência do motor 2,7 → 37 ms/turno | sim, medido | ⏳ Fase E |
| 10 | `DeepResearch` ainda não consulta fontes ao vivo (decide sobre evidência) | médio | a política existe, a coleta multi-fonte está pendente | — | ⏳ Fase D |

## O que a auditoria confirmou no código

### GRU (`neural/Gru.kf`)

**Forward, antes** (`step`):
```kof
var nGate = addVecs(nPre, elementMul(r, this.bhn))   // r só no bias
```
A equação canônica exige `r ⊙ (Un·h + bhn)`. O `Un·h` ficava fora do reset gate,
ou seja, **o reset gate não resetava nada relevante**.

**Backward, antes**:
```kof
var dzI = dhi * (n[i] - hPrev[i]) * z[i] * (1.0 - z[i])   // sinal invertido
```
`h' = (1-z)·n + z·hPrev` ⇒ `∂h'/∂z = hPrev - n`. O sinal estava trocado.

**Parâmetros mortos:** `wx` e `ux` eram sorteados, somados em `paramCount()` e
serializados no snapshot, mas `step()` nunca os lia. Removidos: `paramCount()`
do `Gru(5,8)` caiu de 456 para 352.

**Prova de correção** (`neural/GruGradCheck.kf`): o gradiente ANALÍTICO agora
confere com o NUMÉRICO (diferença finita central) com **pior erro 5.1e-11** em
`uz`, `ur`, `uhn`, `bzn`, `bhn`, `bz`. Há também um teste semântico: com `r`
forçado a 0, `n` deixa de depender do estado anterior.

**Efeito nos modelos treinados** (medido na suíte):
- dev do classificador: **0.877** (antes 0.859 com a GRU quebrada);
- holdout externo: 19/20 (inalterado);
- a suíte neural inteira (197 testes) passa.

## Próximas fases (ordem de dependência)

- **A** (em andamento): segurança HTTP — isolamento por sessão e autorização no
  ponto de execução.
- **B**: motor determinístico — política central, planos estruturados,
  abstinência com limiares calibrados.
- **C**: memória — recuperação híbrida, consolidação episódica, indexação
  incremental do livro e do repositório.
- **D**: especialização em desenvolvimento — Git, testes, logs, diagnóstico.
- **E**: eficiência — cache, lazy loading, latência p50/p95/p99.
- **F**: neural — atenção com gradiente real; decidir o que fica e o que sai.
## Transcritos de conversa (15/12) — defeitos de rota medidos

Dois transcritos reais (`kof-mind` no terminal) mostraram o motor errando a
**rota** da mensagem antes de qualquer rede neural entrar. Todos os casos
abaixo têm teste RED em `core/TranscriptFixesTest.kf` e estão corrigidos.

| sintoma medido | causa no código | correção |
|---|---|---|
| "entao estuda sobre red team ai" → *"Anotado mentalmente"* | `classifyIntent` só reconhecia verbo de pesquisa em 1ª posição | `researchVerbIndex`: o verbo pode estar em qualquer posição ("estuda", "pesquisa", "investiga") |
| "entao pesquisa sobre red team" → *"Anotado mentalmente"* | idem: "pesquisa" não era o 1º token | idem |
| pesquisa de assunto buscava a frase inteira ("entao pesquisa") | query = texto cru da entidade | `subjectQuery`: remove verbos/scaffolding e pesquisa só o assunto |
| "quero saber sobre red team" → *"Anotado mentalmente"* | sem intent de pedido de assunto | `isTopicRequest` → intent `ask` |
| "linguagem kof" → *"Não entendi bem"* | consulta nominal (1–5 palavras) caía em `unknown` | `isNominalQuery` → intent `ask`; fallback de assunto (`isShortTopic`) com pergunta deduzida |
| "voce disse bom dia por causa do corpus ou por que viu a hora?" → pesquisa **"habeas corpus"** | a frase inteira (11 tokens) ia para a Wikipédia | `metaAnswer`: pergunta sobre a própria decisão é respondida com a origem real (regras/memória/pesquisa/corpus), `tool=meta` |
| "eu nao pedi isso" → *"Não entendi bem"* | reclamação não tinha rota | `isCorrection` → intent `correction`, reconhece sem anotar |
| "programa um hello world" → *"Anotado mentalmente"* | `detectMode` exigia verbo + substantivo de código | "programa/programe/faz um programa" → modo `code` |
| "escreva aqui no chat" → *template "escreva notas.txt"* | qualquer `act:filesystem_write` recebia o mesmo texto | exige nome de arquivo com extensão; sem ele, recusa escrever |

### O que **não** é atendido pelos transcritos

- "red team" pesquisado na Wikipédia devolve hit por substring ("blue team"); a
  ranking de resultados da Wikipédia não é do agente. A coleta multi-fonte com
  quórum existe em `DeepResearch` mas ainda não está plugada ao turno (Fase D).
- `-selena`/`-habeas corpus` são o mesmo problema: query larga demais. A
  correção acima reduz a query ao assunto; a verificação de fonte continua na
  Fase D.

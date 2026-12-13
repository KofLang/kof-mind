# Fase 8 — Ciclo A: Diagnóstico técnico do Kof Mind

> 13/12/2026 · baseline: commit c3dc05f (branch lab) · todas as sondas foram
> executadas contra o sistema real (`kof test`), nenhuma é estimada.

## 1. Medições de linha de base (sondas reais)

| capacidade | medição | veredito |
|---|---|---|
| paráfrase da mesma pergunta (4 formulações, fato ensinado) | **0/4** | quebra total |
| follow-up contextual ("E a largura dele?", "Quem descobriu isso?") | **0/2** — viram "Anotado. Vou lembrar: ..." | quebra total |
| negação ("não me lembre nada sobre futebol") | interpretada como statement | ausente |
| ambiguidade ("banco", "ele") | fallback genérico / armazena "ele" como fato | ausente |
| raciocínio multi-hop (200 W × 30 dias × 24 h × R$/MWh) | "Não sei responder" | ausente |
| generalização de intenção (holdout externo) | 0.95 | boa (classificação, não compreensão) |
| validação interna de intenção | 0.84 | ok |
| latência motor / inferência neural | 2,7 ms / 0,05 ms | ok |

## 2. Gargalos identificados (ordenados por impacto)

### G1 — Recuperação indexada só no tópico; entidades invisíveis (CRÍTICO)

Medido: fato "a capital do parana é curitiba" tem score 0.142 para a busca
"curitiba" e 0.283 para "capital parana" — ambos abaixo do piso 0.34 de
`firstDeclarative`. Pior: `subjectCovers` exige que a pergunta contenha TODOS
os tokens de conteúdo do tópico — quem pergunta pela ENTIDADE ("Onde fica
Curitiba?") nunca casa com o fato cujo sujeito é "a capital do Paraná".
Causa raiz das 4 paráfrases. O índice é `topic`; o campo `entities` é
gravado mas nunca consultado na recuperação.

### G2 — A GRU não treina: é um extrator de features congelado (CRÍTICO)

`Classifier.trainEpoch` atualiza `wOut`, `bOut` e os embeddings por uma
aproximação (`gradH` projetado nas primeiras dimensões, com mismatch
`embDim`/`hidden` tolerado por `j2 < embDim && j2 < hidden`). Os pesos da GRU
(`wx wz wr whn ux uz ur uhn b*`) nunca recebem gradiente — BPTT não existe.
A rede "neural" do motor é, hoje, um MLP sobre embeddings + GRU aleatória fixa.
Este é o maior subuso da arquitetura neural.

### G3 — Word2Vec treinado mas órfão (ALTO)

O skip-gram treina no corpus real e produz vizinhos semânticos corretos
("rio" → amazonas, afluentes), mas o classificador treina seus próprios
embeddings do zero em 339 frases. Não há carregamento de pesos nem ponte
Word2Vec → Classifier. A semântica distribuída medida não chega ao motor.

### G4 — Resolução de referência é decorativa (ALTO)

`resolveReference`: se a frase tem ≤6 tokens e contém "isso/ele/...",
PREPENSA o último tópico. Não rastreia entidades nomeadas, não distingue
"ele" (pessoa) de "ele" (objeto), não resolve possessivos ("dele").
Medido: "E a largura dele?" virou fato novo. O classificador ainda marca
follow-ups como `statement/fact` porque não há noção de "pergunta dependente".

### G5 — Respostas são templates com procedência não declarada na saída (MÉDIO)

`compose` devolve texto pronto; o `Reply` tem `toolUsed` mas não distingue
`template` de `memória` de `neural` de `pesquisa`. Para a Fase 8 ("a origem
de cada resposta deve ser identificável") falta um campo `origin` no Reply.

### G6 — Assimilação de pesquisa guarda lixo (MÉDIO)

`autoLearnFromSearch` grava as 3 primeiras linhas do snippet como conhecimento
semântico. Medido no E2E: "veja Região hidrográfica do São Francisco. Para a
bacia sedimentar..." virou FATO com confiança 0.75. Desambiguação e texto
recortado no meio da frase entram na memória como verdade.

### G7 — Negação e tempo verbal não são modelados (MÉDIO)

`extractFacts` procura cópula por token exato; negação ("não", "nunca") é
stopword — "A capital não é Paris" extrairia "capital é paris" como fato
positivo. Tempo verbal ("era", "será") indiferenciado. (Parcialmente mitigado
pelo `looksCopular`, mas a negação nunca entra na representação.)

### G8 — Dataset é de frases isoladas, não de diálogos (MÉDIO)

339 linhas `text→label`. Nada de pares (pergunta, resposta), follow-ups,
reformulações. O critério "aprender a relação entre turnos" não tem dados.

### G9 — Planner não decompõe perguntas complexas (BAIXO p/ Fase 8)

`splitTasks` corta por conectores fixos. "Pesquise três computadores antigos
e compare seus consumos" vira UMA busca; não há variáveis nomeadas entre
passos nem operador "comparar".

### G10 — Gemini existe mas o motor nunca o chama (BAIXO)

`LlmProvider`/`GeminiProvider` implementados e testados, porém o
`DialogueEngine` não tem ponto de integração — o provedor fica morto no build.

## 3. Onde cada sintoma do enunciado se materializa

| sintoma | local no código |
|---|---|
| reconhece palavras | `Intent.classifyIntent` (listas de verbos/interrogativas), `MemoryStore.search` (Jaccard) |
| frases predefinidas | `DialogueEngine.dispatch` (if-chain), respostas de greeting/thanks |
| similaridade ≠ compreensão | G1: token-set sobre topic; sinônimos ("localização" vs "fica") não pontuam |
| perde contexto | G4; `ConversationContext` guarda só último tópico |
| responde sem compreender | G6: snippet vira fato; "Anotado mentalmente" para tudo que não casa |
| inventa informação | não medido invenção direta; risco real em G6 (recorte vira fato) |
| respostas rígidas | templates fixos por intenção (G5) |
| aprendizado sem melhoria mensurável | G2: GRU congelada — treinar mais épocas só move a camada final |
| neural subutilizada | G2 + G3 |
| simbólico pode ajudar | G7 (negação/tempo), G9 (decomposição), G1 (índice de entidades) |

## 4. Decisões do plano de ataque (ciclos B–F)

1. **Ciclo B (compreensão):** índice de entidades na memória (cada token de
   conteúdo do texto E do tópico vira chave → resolve G1 sem rede); ligar
   Word2Vec ao classificador como embeddings inicializados (G3); representar
   negação/tempo no `FactPattern` (G7).
2. **Ciclo C (contexto):** tracker de entidades com gênero/número; follow-up
   interrogativo detectado por estrutura; resolução de "ele/dele/isso" por
   entidade recente (G4).
3. **Ciclo D (geração):** BPTT na GRU do classificador (G2); decoder
   recorrente experimental (encoder-decoder seq→seq) treinado em dataset de
   diálogos novos (G8); campo `origin` no Reply (G5).
4. **Ciclo E (raciocínio):** decomposição de perguntas em sub-objetivos com
   variáveis; assimilação de pesquisa com extração de sentença-completa e
   descarte de desambiguação (G6); ponto de integração do Gemini (G10).
5. **Ciclo F (avaliação):** suíte de benchmark da seção 9 do enunciado com
   split dev/eval sem vazamento; relatório histórico baseline→ciclo-F.

## 5. Métricas de comparação (baseline travado neste commit)

paráfrase 0/4 · follow-up 0/2 · negação 0/1 · raciocínio 0/1 ·
holdout 0.95 · dev 0.84 · motor 2,7 ms · neural 0,05 ms · nativo 8,5 MB.

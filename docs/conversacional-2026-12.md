# Inteligência conversacional — 16/12/2026

> branch `lab` · commits `4ff3f0a`, `832279b`, `1e19db6`
> tudo abaixo foi medido executando o código, não inferido.

## Problemas reproduzidos (antes da correção)

Pelo próprio `DialogueEngine`, não por relato:

| entrada | antes | causa |
|---|---|---|
| "cara me ensina java" | `statement` → "Anotado mentalmente..." | não existia ato de ensino; o classificador só conhecia a forma |
| "mas quero que você me ensine" | `unknown` → "Não entendi..." | reformulação não era reconhecida |
| "quero aprender java" | `statement` (anotação) | idem ao primeiro |
| "aprenda java" | `learn` (armazenamento bruto) | "aprenda" sem complemento factual era tratado como memória |
| "tristeza" | `ask` → fallback de assunto desconhecido | sem política emocional |

## Camadas entregues

### `core/ConversationalIntelligence.kf` — camada pragmática
`interpretAct(normalized, ruled, activity)` devolve `CommunicationAct`
(intenção principal, secundárias, assunto, confiança, motivo). Determinística,
auditável. Distinções garantidas por teste:

- `teach_request` — "me ensina X", "me explica X", "explique X", "quero aprender X"
- `learn` — armazenamento, **só** com complemento factual ("aprenda que ...", "guarde que ...")
- "aprenda X" (sem "que") → `teach_request`, não `learn`
- `continue_lesson`, `practice`, `clarify_concept`, `follow_up`
- `emotional_disclosure` — declaração de sentimento
- `greeting` — "tudo bem?", "quero conversar"

### `core/Context.kf` — estado estruturado
`ConversationContext` ganhou `activity`, `activitySubject`, `activityStep`,
`goal`, `pending` + `startTeaching/advanceTeaching/endActivity`.

### `core/TeachingEngine.kf` — modo de ensino real
Roteiros por assunto (Java 6 passos, Kof 4, orientação a objetos 3), cada um
com título, explicação, exemplo de código e verificação. Avança um passo por
vez; mesmo assunto continua, assunto novo recomeça; `clarify` reformula;
`anotherExample` dá outro exemplo do passo atual; `exercise` propõe prática.

### `core/ResponseComposer.kf` — plano de resposta
`ResponsePlan` (intenção, objetivo, resposta direta, explicação, exemplo,
evidência, ressalva, próximo passo, nível) e `composeResponse`, que monta o
texto só com as partes presentes — sem template fixo repetido.

### `core/DialogueEngine.kf` — integração
`conversationalReply()` roda antes do dispatch de forma: ensino, continuação,
esclarecimento, prática, subtópico e emoção têm tratamento próprio; o
armazenamento reconhecido pela camada pragmática vai para a rota de memória.

## Prova pelo CLI real (`kof run src/Main.kf`)

Conversa A:
```
cara me ensina java                -> Passo 1 de 6 — estrutura de um programa Java
mas quero que você me ensine       -> Passo 2 de 6 — variáveis e tipos
quero aprender java                -> Passo 3 de 6 — condicionais
aprenda java                       -> Passo 4 de 6 — laços
```

Conversa B:
```
tristeza -> Tristeza é um sentimento que vale a pena olhar com calma.
            Você quer conversar sobre o que ele significa, entender quando
            ele costuma aparecer, ou falar de algo que está sentindo?
```

## Métricas medidas (`bench/ConversationalMetrics.kf`)

| categoria | resultado |
|---|---|
| precisão de intenção comunicativa | 9/9 |
| continuidade de contexto | 3/3 |
| recusa indevida evitada | 6/6 |
| determinismo da conversa | 1/1 |

A métrica achou um defeito real ("me dá outro exemplo" sem aula ativa virava
"não entendi"), já corrigido como `clarification`.

## Limites honestos

- Lições existem para java, kof e orientação a objetos; outros assuntos
  recebem o limite explicado + oferta de pesquisa (nunca curso inventado).
- O detector de ato comunicativo é por regras explícitas, não semântico;
  frases fora dos padrões caem no classificador de forma original.
- A profundidade didática é por passos fixos bem definidos, não adaptativa ao
  desempenho do usuário (registrar progresso existe; ajustar nível não).
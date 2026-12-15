# Manifesto do dataset kof-mind

Toda amostra carrega `fonte` e `licenca`. Proibido: conteúdo sem licença,
dados pessoais, conteúdo de login.

## intents-ptbr.jsonl

| campo | significado |
|---|---|
| text | frase em português brasileiro |
| label | intent: greeting farewell thanks identity learn recall ask act research fact statement unknown |

- **Origem:** escrita nesta linha (autoral), 13/12/2026 (160 frases na 1ª rodada + 160 na ampliação).
- **Licença:** GPL-3.0 (mesma do repositório).
- **Uso:** treino do classificador de intenções (mind-neural) e testes.

## wikipedia-ptbr-*.txt

- **Origem:** extratos da API pública da Wikipédia em português
  (`action=query&prop=extracts&explaintext=1&exintro=1`), consultados em
  13/12/2026, com User-Agent identificável.
- **Licença:** CC BY-SA 4.0 + GFDL (texto da Wikipédia).
- **Uso:** corpus real para o modelo de linguagem (skip-gram/GRU) e testes
  de leitura. Atribuição: Wikimedia Foundation / contribuidores da Wikipédia.

## dialogos/chatterbot-ptbr.jsonl

| campo | significado |
|---|---|
| pergunta / resposta | par de diálogo PT-BR |
| categoria | greetings, conversations, money, history_brasil, proverbs, ... |
| fonte / licenca | procedência obrigatória |

- **Origem:** chatterbot-corpus, dados de português (12 arquivos, deduplicados).
- **Licença:** BSD-3-Clause.
- **Atribuição:** Gunther Cox / contribuidores do chatterbot-corpus.
- **Uso:** respostas conversacionais diretas e treino de diálogo.

### Ampliação com rótulos NATURAIS (14/12/2026)

49 frases do chatterbot com rótulo inequívoco pela categoria
(greetings→greeting, suggestions→act, games→research; licença BSD-3-Clause,
fonte registrada em `intents-corpus-natural.jsonl`).

Medido: dev 0.859 → **0.877**; holdout externo 19/20 → **20/20**.

O mesmo corpus com rótulos ARBITRÁRIOS (compliment→thanks, trivia→fact…)
**piorou** dev de 0.859 para 0.645 — descartado como experimento negativo.

## livro/livro-engenharia.jsonl

| campo | significado |
|---|---|
| capitulo / titulo | estrutura do livro |
| texto | capítulo completo (texto extraído do PDF) |
| fonte / licenca | procedência obrigatória |

- **Origem:** "O Guia Amina do Java: Como se Tornar Dev de Verdade",
  Melissa M. Santos, 2026 — PDF em `~/Documentos/`.
- **Licença:** autoral do mantenedor; uso autorizado neste projeto.
- **Uso:** corpus de engenharia (conceitos, decisões, trade-offs, diálogos
  de mentoria) para memória indexada e treino.

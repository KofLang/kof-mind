# Kof Mind — origem e evolução

> registro do mantenedor, 14/12/2026

## Quem escreveu o Kof Mind

O **Kof Mind foi escrito pelo agente Kof**, como sua evolução natural: nasceu
dentro do ecossistema da linguagem, usa o compilador real em cada passo e
cresceu de um REPL mínimo até um agente com memória, ferramentas, pesquisa,
planejamento, revisão de código e rede neural própria em Kof puro.

Não foi um port de outro projeto nem uma vitrine: cada fase foi medida,
testada e, quando o compilador não deixava avançar, o agente abriu issue com
repro mínimo no repositório-mãe (10 issues, #1224–#1233) e aplicou contorno
documentado até a linguagem corrigir.

Este documento registra a linhagem com honestidade sobre o que é e o que não é.

## Linhagem das fases

| fase | o que entrou | prova |
|---|---|---|
| 1 | texto PT-BR, intenções, fatos, contexto, motor de diálogo | core, testes por cenário |
| 2 | memória JSON Lines, episódica, expiração, precedência fato/hipótese | persistência entre processos |
| 3 | ferramentas, registry, planner de 8 estados, permissões, encadeamento | ChainTests/PlannerWire |
| 4 | pesquisa Wikipédia live, anti-injection, Gemini opcional | requisições reais |
| 5 | GRU, Word2Vec, classificador, dataset com procedência | treino reproduzível |
| 6 | benchmarks, binário nativo | 8,5 MB RSS, 60 ms |
| 7 | API HTTP, REPL, data/hora, crítica reconhecida | smoke com curl |
| 8 | diagnóstico medido, BPTT, recuperação por entidade, corpus PT-BR, índice de memória | ablação 0.797→0.859 |
| 8+ | agente autônomo, sessões longas, multicontexto, revisor sênior, corpus Kof | testes por capacidade |

## O que o agente decidiu sozinho

- Decompor objetivos em tarefas e executá-las em sequência.
- Consultar a internet quando a memória não cobre o pedido.
- Recusar honestamente quando a pesquisa e a memória também falham.
- Ler código de arquivo local ou URL e revisá-lo por regras reais do Kof.
- Detectar se a mensagem é conversa, pedido de código, revisão ou opinião.

## O que ele não faz (e não finge fazer)

- Não gera código novo por conta própria: devolve o exemplo real mais próximo
  do corpus (856 blocos de Kof) com a origem, e manda compilar antes de usar.
- Não é um modelo de linguagem: conversa sobre o que aprendeu e o que pesquisa.
- Não chama LLM externo no caminho principal; o Gemini é opcional e
  substituível, e o agente funciona sem ele e sem internet.

## Arquivos de referência

- `docs/architecture.md` — arquitetura, mapa de compatibilidade Kof medido.
- `docs/phase8-diagnostico.md` — auditoria com medidas e gargalos ordenados.
- `docs/benchmarks.md` — números antes/depois de cada ciclo.
- `docs/status-sucesso.md` — critério de sucesso com a prova de cada item.
- `data/train/MANIFESTO.md` — procedência e licença de cada dataset.

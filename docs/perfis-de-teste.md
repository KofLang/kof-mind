# Perfis de teste (Fase 7 da missão Evolução de Conhecimento)

> branch `lab` · medido 22/12/2026 · números de tag/custo atualizados 24/12/2026

## Problema antes

Os 5 testes que falam com a Wikipédia ao vivo estavam misturados no
catálogo. Como `kof test <arquivo> --module-root src` **re-executa o catálogo
inteiro do módulo** em cada arquivo, uma falha de rede aparecia em qualquer
arquivo da suíte (2 falhas na última execução completa) e confundia
regressão de lógica com instabilidade de rede.

## Desenho

O runner filtra por TAG **por inclusão** (`--tag a,b` = união; negação ainda
não existe — medido em `docs/testing-platform.md`). Então:

- **todos** os 417 testes ganharam a tag `unit`;
- os **5** testes que tocam a rede trocaram `unit` por `network`:
  - `research/WebReader.kf` — "provedor wikipedia responde ao vivo", "extract de artigo conhecido"
  - `research/SearchTools.kf` — "websearch tool retorna linhas citáveis (rede)", "webreader tool devolve trecho (rede)"
  - `core/CitationTest.kf` — "pesquisa cita a fonte e a URL", "resposta à pergunta desconhecida cita Wikipédia"

Perfis:

| perfil | comando | o que roda |
|---|---|---|
| **offline** (padrão, gate de CI) | `scripts/test-profile.sh offline` | `--tag unit` → 533 testes, sem rede |
| **slow** | `scripts/test-profile.sh slow` | `--tag slow` → os 2 benchmarks pesados (150 perguntas, learning com oráculo), opt-in |
| **live** | `scripts/test-profile.sh live` | `--tag network` → os 8 de rede (Wikipédia/MDN/CWE ao vivo) |
| **sandbox** | `scripts/test-profile.sh sandbox` | `--tag sandboxcompile` → o teste que compila um `.kf` real dentro do sandbox (`CodeTool.kf`) |
| **all** | `scripts/test-profile.sh all` | tudo |
| **file** (loop de dev) | `scripts/test-profile.sh file src/kofmind/bench/Perf.kf` | um arquivo só, `--tag unit` (ou a tag passada como 3º argumento); valida que o arquivo existe |

Contagem medida em 24/12: 551 `test` declarados em `src/` — 533 `unit`,
8 `network` (CitationTest 2, ResearchProvider 2, SearchTools 2, WebReader 2),
2 `slow` e 1 `sandboxcompile` (CodeTool: compila um `.kf` real no sandbox).

## Medido

- `kof test src/kofmind/core/CitationTest.kf --module-root src --tag unit`
  → **0 failed of 400** (sem tocar a rede).
- `kof test src/kofmind/research/WebReader.kf --module-root src --tag network`
  → **os testes de rede, 0 failed** (não executa os offline).
- `--tag unit` e `--tag network` são disjuntos: os de rede não aparecem no
  offline e os offline não aparecem no live.
- 24/12 — perfil offline num arquivo (`bench/Perf.kf`, catálogo atual de 504
  testes): **0 failed of 495 em 366 s (~6 min por arquivo)**, com cenários
  reais medidos: conversa p50=6ms p95=22ms p99=22ms; pesquisa 8 consultas
  0 redundantes 3ms; heap 98280→100356.

## Custo que continua sendo gargalo (Fase 8)

Cada arquivo executa o **catálogo inteiro** do módulo (~500 testes, ~6 min/
arquivo em 24/12). Com ~175 arquivos em `src/`, a suíte offline completa
passa de 15 h. O ganho da Fase 7 é que ela **não depende mais de rede** e
que o perfil live isola os 8 testes de rede.

Para desenvolver sem pagar esse custo, use o arquivo diretamente e só a
tag `unit`: `scripts/test-profile.sh file <arquivo.kf>` (equivale a
`kof test <arquivo> --module-root src --tests-only --tag unit`) — medido em
`runtime/Fs.kf`: 2 testes, 0 failed, 3 s. A suíte
completa fica para o fechamento de unidade (ver `docs/coordenacao/FRENTES.md`
sobre não rodar dois `kof test` ao mesmo tempo no mesmo `/tmp`).

## Nota para os testes offline

`research/WebReader.kf:75 "readPage sinaliza injeção sem executar"` é
offline (usa HTML literal), continua em `unit`. Os provedores falsos usados
pelos testes de aprendizagem (`FakeProvider`, `TopicProvider`) também são
`unit`: a arquitetura de provedor injetável já permite testar sem rede.

## Por que a tag `slow` (23/12)

Medido: o benchmark multidisciplinar de 150 perguntas (`bench13`) e o
benchmark com learning (`bench13b`) levam ~305 s cada. Eles saíram do
perfil `unit` (gate de CI rápido) para a tag `slow` — opt-in:
`scripts/test-profile.sh slow`. O perfil offline continua cobrindo o resto
(438 testes em vez de 440) e os dois `slow` continuam passando quando
pedidos (`0 failed of 2`).

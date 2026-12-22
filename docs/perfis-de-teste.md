# Perfis de teste (Fase 7 da missão Evolução de Conhecimento)

> branch `lab` · medido 22/12/2026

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
| **offline** (padrão, gate de CI) | `scripts/test-profile.sh offline` | `--tag unit` → 412 testes, sem rede |
| **slow** | `scripts/test-profile.sh slow` | `--tag slow` → os benchmarks pesados (150 perguntas, learning com oráculo), opt-in |
| **live** | `scripts/test-profile.sh live` | `--tag network` → os 5 de rede |
| **all** | `scripts/test-profile.sh all` | tudo |

## Medido

- `kof test src/kofmind/core/CitationTest.kf --module-root src --tag unit`
  → **0 failed of 400** (sem tocar a rede).
- `kof test src/kofmind/research/WebReader.kf --module-root src --tag network`
  → **os 5 testes de rede, 0 failed, em 10 s** (não executa os 400 offline).
- `--tag unit` e `--tag network` são disjuntos: os 5 de rede não aparecem no
  offline e os 412 offline não aparecem no live.

## Custo que continua sendo gargalo (Fase 8)

Cada arquivo executa ~400 testes (~4 min/arquivo): a suíte offline inteira
ainda é longa. O ganho da Fase 7 é que ela **não depende mais de rede** e
que o perfil live roda em ~10 s.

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

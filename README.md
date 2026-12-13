# kof-mind

Uma mente pensante feita em Kof.

Agente conversacional em português do Brasil, híbrido neural + simbólico,
sem Transformers. Memória persistente, ferramentas, pesquisa externa real e
planejamento em múltiplas etapas.

## Estado

| fase | estado |
|---|---|
| 1 — core conversacional | em andamento (texto, intenções, contexto) |
| 2 — memória | base landed (JSON Lines, busca, consolidação) |
| 3 — ferramentas | base landed (registry, calculator, filesystem, http, memória, auditoria) |
| 4 — pesquisa | provedor Wikipédia PT-BR live + sanitização anti-injection |
| 5 — neural | pendente |
| 6 — otimização | pendente |

Arquitetura: [docs/architecture.md](docs/architecture.md).

## Rodar

```bash
~/Kof4j/bin/kof test src --tests-only --module-root src   # suíte
```

## Toolchain

Kof (`~/Kof4j/bin/kof`). Issues de bloqueio do compilador são abertas em
[KofLang/Kof4j](https://github.com/KofLang/Kof4j) com repro medido.

# kof-mind

Uma mente pensante feita em Kof.

Agente conversacional em português do Brasil: arquitetura híbrida simbólica
(regras + memória + ferramentas) e neural (em construção, sem Transformers),
com memória persistente, pesquisa externa real e planejamento multi-etapas.

## Rodar

```bash
kof run src/Main.kf                      # REPL interativo
kof run src/Main.kf --once "quem é você?" # uma resposta e sai
kof test src --tests-only --module-root src   # suíte completa
```

Estado em `~/.kofmind` (ou `$KOFMIND_HOME` / config `kofmind.home`).
Provedor Gemini é opcional: `KOFMIND_GEMINI_KEY` ou config `kofmind.gemini.key`;
sem chave o agente roda offline com memória + ferramentas.

## Demonstração

```
você> aprenda que a capital do Brasil é Brasília
kof-mind> Aprendi 1 fato(s): A capital do brasil é brasília. Fonte: você (confiança 0.6).
você> qual é a capital do Brasil?
kof-mind> Segundo o que sei: A capital do brasil é brasília (fonte: user).
você> calcule 234 multiplicado por 18
kof-mind> Resultado: 4212.0.
você> pesquise Recife
kof-mind> - Recife: ... (https://pt.wikipedia.org/wiki/Recife)
```

## Estado das fases

| fase | estado |
|---|---|
| 1 — core conversacional | ✅ texto, intenções, contexto, fatos, motor de diálogo |
| 2 — memória | ✅ JSON Lines, busca, consolidação; episódica/expiração em andamento |
| 3 — ferramentas | ✅ registry tipado, calculator, filesystem confinado, http, planner com estados e permissões |
| 4 — pesquisa | ✅ provedor Wikipédia PT-BR live, sanitização anti-injection, Gemini opcional |
| 5 — neural | em andamento: tokenizador, Word2Vec, GRU, dataset PT-BR |
| 6 — otimização | pendente |

Arquitetura e mapa de compatibilidade com Kof: [docs/architecture.md](docs/architecture.md).

## Issues de bloqueio abertas no Kof

Repros medidos em [KofLang/Kof4j](https://github.com/KofLang/Kof4j):

- [#1224](https://github.com/KofLang/Kof4j/issues/1224) — `http.get(url)` com URL variável + código depois crasha o backend JVM.
- [#1225](https://github.com/KofLang/Kof4j/issues/1225) — `val` como nome dá PARSE037 genérico.
- [#1226](https://github.com/KofLang/Kof4j/issues/1226) — escrita/append seguinte a `delete` em helper some do disco.
- [#1227](https://github.com/KofLang/Kof4j/issues/1227) — `kof run/build` sem `--module-root`.

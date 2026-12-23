# kof-mind

Uma mente pensante feita em Kof.

Agente conversacional em português do Brasil: arquitetura híbrida simbólica
(regras + memória + ferramentas) e neural (GRU + Word2Vec em Kof puro, sem
Transformers), com memória persistente, pesquisa externa real e planejamento
em múltiplas etapas.

## Rodar

O CLI vive em `src/kofmind/cli/Main.kf`; `src/Main.kf` na raiz é o entrypoint
fino que o aciona (Kof4j#1227: `kof run` exige o arquivo de entrada na raiz do
módulo). O servidor HTTP é um entrypoint separado (`src/kofmind/http/Main.kf`),
porque `kof.web` não existe no driver native (Kof4j#1159 WEB001).

```bash
kof run src/Main.kf                        # REPL interativo
kof run src/Main.kf --once "quem é você?"  # uma resposta e sai
kof run src/Main.kf --neural               # relatório da rede + amostras
kof run src/Main.kf --bench                # benchmarks de latência
kof run src/Main.kf --debug "pergunta"     # diagnóstico: intenção, fonte, hits da memória
kof run src/kofmind/http/Main.kf --serve 8787   # API HTTP (POST /chat, GET /health, /memory)
kof build src/Main.kf --target native --output build/native   # binário nativo (1,5 MB)
build/native/Default/Main                  # roda o binário
kof test src --tests-only --module-root src   # suíte
```

### Desempenho no binário nativo (medido 16/12)

O driver native interpreta o código sem JIT; operar em strings grandes custa
proporcional à posição (Kof4j#1237/charAt). Carregar os catálogos no boot custa:
diálogos 5,9 s, corpus Kof 46 s, livro 328 s. Por isso, no nativo cada catálogo
é ligável por variável e a busca continua disponível sem o índice carregado:

| variável | default | efeito |
|---|---|---|
| `KOFMIND_DIALOGOS` | ligado | banco de diálogos (76 KB) |
| `KOFMIND_CORPUS` | ligado | corpus de Kof (348 KB) |
| `KOFMIND_BOOK` | ligado | livro de engenharia (271 mil chars) |

No nativo, `KOFMIND_DIALOGOS=0 KOFMIND_CORPUS=0 KOFMIND_BOOK=0` dá boot de
**0,01 s / 7 MB** com conversa e ensino funcionando (medido). No JVM tudo é
instantâneo e fica ligado.

Estado em `~/.kofmind` (ou `$KOFMIND_HOME` / config `kofmind.home`).
Provedor Gemini é opcional: `KOFMIND_GEMINI_KEY` ou config `kofmind.gemini.key`;
sem chave o agente roda offline com memória + ferramentas (nunca finge LLM).

## Demonstração real (medida)

```
você> aprenda que a capital do Brasil é Brasília
kof-mind> Aprendi 1 fato(s): A capital do brasil é brasília. Fonte: você (confiança 0.6).
você> qual é a capital do Brasil?
kof-mind> Segundo o que sei: A capital do brasil é brasília (fonte: user).
você> qual é a capital do Japão?          # não sabe: vai à pesquisa, não responde o Brasil
kof-mind> Não encontrei na minha memória. Pesquisei na Wikipédia e encontrei: - Japão: ...
você> calcule 234 multiplicado por 18
kof-mind> Resultado: 4212.0.
você> pesquise energia solar
kof-mind> - Energia solar: aquecimento solar, a energia solar fotovoltaica ... (https://pt.wikipedia.org/wiki/Energia_solar)
```

Memória sobrevive a reinícios; cada turno vira memória episódica; fatos
ensinados (declarativo) têm precedência sobre conhecimento de pesquisa.

## Arquitetura

| módulo | responsabilidade |
|---|---|
| `kofmind.core` | texto, intenções, fatos, contexto, motor de diálogo, ponte neural |
| `kofmind.memory` | JSON Lines, busca, consolidação, episódica, expiração, precedência |
| `kofmind.tools` | registry tipado, calculator, filesystem, http, memória, auditoria, planner |
| `kofmind.research` | Wikipédia PT-BR live, anti-injection, provedor Gemini opcional |
| `kofmind.neural` | vocabulário subpalavra, GRU, Word2Vec skip-gram, classificador treinável |
| `kofmind.runtime` | helpers de FS e API HTTP |
| `kofmind.bench` | benchmarks executáveis |

Detalhes e mapa de compatibilidade com Kof: [docs/architecture.md](docs/architecture.md).
Benchmarks: [docs/benchmarks.md](docs/benchmarks.md).

## Estado das fases

| fase | estado |
|---|---|
| 1 — core conversacional | ✅ texto, intenções, contexto, fatos, motor |
| 2 — memória | ✅ persistência, busca, episódica, expiração, precedência |
| 3 — ferramentas | ✅ registry, calculator, filesystem, http, planner com 8 estados e permissões |
| 4 — pesquisa | ✅ Wikipédia live, sanitização anti-injection, Gemini opcional |
| 5 — neural | ✅ GRU + Word2Vec + classificador (20k params, treino ~1s), dataset com procedência |
| 6 — otimização | ✅ benchmarks; binário nativo x86-64 roda (8,5 MB RSS, 60 ms) |
| 7 — encadeamento | ✅ Planner multi-passo com permissões ligado ao motor |
| 8 — evolução da inteligência | ✅ diagnóstico, BPTT (+0.063 dev), corpus PT-BR, índice de memória, resposta completa, cobertura, pesquisa adaptativa e aprendizagem: [docs/phase8-diagnostico.md](docs/phase8-diagnostico.md), [docs/cobertura-2026-12.md](docs/cobertura-2026-12.md), [docs/evolucao-conhecimento-fase0.md](docs/evolucao-conhecimento-fase0.md) |
| 8+ — agente | ✅ decisão autônoma, sessões longas, multicontexto, revisor sênior, corpus Kof (856 blocos) |

## Issues de bloqueio abertas no Kof

Repros medidos em [KofLang/Kof4j](https://github.com/KofLang/Kof4j):

- [#1224](https://github.com/KofLang/Kof4j/issues/1224) — `http.get(url)` com URL variável + código depois crasha o backend JVM.
- [#1225](https://github.com/KofLang/Kof4j/issues/1225) — `val` como nome dá PARSE037 genérico.
- [#1226](https://github.com/KofLang/Kof4j/issues/1226) — escrita/append seguinte a `delete` em helper some do disco.
- [#1227](https://github.com/KofLang/Kof4j/issues/1227) — `kof run/build` sem `--module-root`.
- [#1228](https://github.com/KofLang/Kof4j/issues/1228) — nativo: `json.decode<Record>` de outro pacote não linka.
- [#1229](https://github.com/KofLang/Kof4j/issues/1229) — nativo: `List.join` de pacote de lib não linka.
- [#1230](https://github.com/KofLang/Kof4j/issues/1230) — nativo: `readLine()` devolve null.
- [#1231](https://github.com/KofLang/Kof4j/issues/1231) — nativo: `main(args)` recebe lista vazia.
- [#1232](https://github.com/KofLang/Kof4j/issues/1232) — JVM: `print()` sem newline antes de `readLine()` não aparece.
- [#1233](https://github.com/KofLang/Kof4j/issues/1233) — JVM: VerifyError com `for` sobre `List<Double>` + helper.

## Documentos e missões

- [STATUS.md](STATUS.md) — checklist, auditoria de falhas, resultados medidos e evolução real.
- [docs/evolucao-conhecimento-fase0.md](docs/evolucao-conhecimento-fase0.md) — missão **Evolução de Conhecimento**: auditoria da Fase 0, linha de base e as fases 1–9 (KnowledgeEvolutionEngine/ContradictionAnalyzer, multiprovedor MDN, calibração + abstenção, três domínios, retomada de pesquisa, benchmark de 150 perguntas, perfis offline/live, custo medido, testes de contaminação) com commit e medição de cada uma.
- [docs/perfis-de-teste.md](docs/perfis-de-teste.md) — perfis `offline` (tag `unit`), `slow` (benchmarks pesados), `live` (tag `network`) e `scripts/test-profile.sh`.
- [docs/cobertura-2026-12.md](docs/cobertura-2026-12.md), [docs/conversacional-2026-12.md](docs/conversacional-2026-12.md), [docs/aprendizagem-2026-12.md](docs/aprendizagem-2026-12.md), [docs/auditoria-agentic-2026-12.md](docs/auditoria-agentic-2026-12.md) — missões anteriores com suas provas.

## Testes por perfil

```bash
scripts/test-profile.sh offline   # tag unit: rápido, sem rede (gate de CI)
scripts/test-profile.sh slow      # benchmarks pesados (150 perguntas, learning)
scripts/test-profile.sh live      # tag network: Wikipédia/MDN ao vivo
scripts/test-profile.sh all       # tudo
```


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

## Offensive Security Intelligence (Kof Mind)

O Kof Mind agora possui a especialização **SecurityEngineeringEngine**
(`src/kofmind/security/`) seguindo `kof.md`: manifesto de laboratório
(`labs/disposable-vulnapp/lab.manifest.json`), `SecurityLearningEngine`
isolado por projeto, Knowledge Base local (`knowledge/`, 36 documentos/149
chunks com citações e metadados), Reasoning Engine (análise diferencial,
endpoint, JWT, contexto passivo), modos `RECON/RED_TEAM/BLUE_TEAM/PURPLE_TEAM/
FORENSICS/REMEDIATION`, `DestructiveTestController`, `SecurityBenchmark` e
pipeline opcional de fine-tuning com gate manual.

**Auto-aprendizagem a cada uso (22/12/2026)** — `SelfImprove.kf`: cada
análise/feedback/contexto/diferencial treina uma política logística de triagem
(exemplos rotulados com features hash, sem texto do alvo; rollback por
acurácia), prioriza hipóteses/recomendações e, quando há lacuna nova, pesquisa
na internet (MITRE CWE e Wikipédia, com cache e sanitização) adicionando notas
citáveis à Knowledge Base aprendida. Métricas em `/security/status`
(`training_steps`, `training_examples`, `policy_accuracy`, `learned_notes`).
O HEXRA Recon inicia este motor automaticamente (um comando só) e envia
feedback de recomendações para `/security/feedback`.

**Evolução contínua (22/12/2026)** — nova bateria `secRunEvaluation`
(`Eval.kf` + CLI `kof eval`/`--security eval`): raciocínio com auto-revisão,
correlação estrutural, detecção de contradições e confiança explicável; KB
ponderada por IDF/seção/path (32 documentos/131 chunks no ciclo 2); política logística
com split holdout, Brier, histórico versionado e rollback; deduplicação de
memória; benchmark expandido com critérios de qualidade; 450/450 testes PASS.
Ver [`docs/EVOLUTION_LOG.md`](docs/EVOLUTION_LOG.md).

**Ciclo 2 (22/12/2026 — diretriz + inteligência verificável)** — a diretriz
permanente está em [`docs/DIRETRIZ_ARQUITETURAL-KOF-MIND.md`](docs/DIRETRIZ_ARQUITETURAL-KOF-MIND.md):
HEXRA coleta; Kof-Mind interpreta/correlaciona/recomenda; o pentester valida
manualmente (sem pentest autônomo nem payloads contra alvos). Entregue:

- **Secret Intelligence** (`SecretIntel.kf`): detecta chaves privadas,
  credenciais cloud, tokens API, JWT, credenciais em URL e atribuições
  genéricas; **ignora chave pública PEM/SSH/JWK, certificado e placeholder**;
  mascara valores e nunca valida credenciais (`CANDIDATE`, `validated=false`).
- **Achados estruturados** (`StructuredFindings.kf`): campos obrigatórios
  (id, categoria, ativo, evidência, descrição, hipótese, impacto, confiança,
  informação faltante, validação manual, ferramentas, sintaxe sugerida,
  prioridade).
- **Reasoning v2**: JSON recursivo por caminhos, headers duplicados,
  multipart/binário, decodificação profunda, XXE/open redirect/upload/GraphQL/
  WebSocket/cache, análise de sequência de requisições e matriz de autorização
  multi-identidade.
- **Avaliação v2**: 42 casos de raciocínio (11 benignos/ambíguos; 42/42
  exatos; holdout 14/14; F1=1.0), 49 de KB (Top1/MRR/Recall@3=1.0), política em
  teste separado (F1 0.6667→0.9000, Brier 0.4624→0.0674), Secret Intelligence
  6/6 com redação 8/8, memória 8/8; métricas por classe, calibração/ECE,
  abstenção, comparação histórica e `SKIP` explícito para labs ausentes.
- **Política/memória/KB**: 80 features (48 legadas + bigramas + conceitos),
  holdout rotativo, snapshots e rollback manual, feedback
  `confirmed/rejected/false_positive`; dedup semântica/dedup de hipóteses,
  decay/TTL e resolução de contradição; KB com bônus de confiabilidade,
  dedup por hash e cache de pesquisa com TTL (**32 docs/131 chunks**).
- **HEXRA**: status expõe `policy_brier`, `eval_accuracy`, `eval_count`,
  `rollbacks` e última avaliação; `hexra intelligence evaluation|evaluate|
  benchmark`; GUI `/intelligence` com aba **Kof-Mind** (métricas, calibração,
  labs, botões de avaliação/benchmark). Contratos antigos preservados.
- **CLI/automação**: `--quiet`, `--format text|json|md`, `kof sec secrets|
  sequence|matrix|projects|policy history|policy rollback`, completions
  Bash/Zsh/Fish, `scripts/maintenance.sh`, `scripts/test-all.sh`, CI.
- **Validação**: catálogo Kof **457/457 PASS**; CLI **51 PASS**; E2E HEXRA
  **14/14 PASS**; Go test/vet e frontend 74 testes/typecheck/build OK;
  benchmark PASS; smoke integrado HEXRA+Kof-Mind OK.

**CLI simplificada** (wrapper `bin/kof`, instale com `./scripts/install-cli.sh`):

```bash
kof sec status [projeto]      kof sec red [projeto]
kof sec blue [projeto]        kof sec purple [projeto]
kof sec forensic [projeto]    kof sec train [projeto]
kof ask "Analise esta requisicao HTTP"
kof analyze [projeto]         kof diff /tmp/a.http /tmp/b.http
kof jwt <token>               kof research "SQL injection"
kof policy                    kof bench
kof eval [--json]             kof report [technical|executive]
kof sec secrets "<texto>"     kof sec sequence <arq>
kof sec matrix <arq>          kof sec policy history|rollback <v>
kof eval --format json        kof sec status --quiet
kof lab status|red|blue       kof test
```

Todos os comandos antigos (`kof run src/Main.kf --security ...`) continuam
válidos. Referência completa: [`docs/CLI_REFERENCE.md`](docs/CLI_REFERENCE.md).

Pré-requisito de build neste checkout: `kof.toml` (`[sources] app = "src"`) e
imports de diretório (`import kofmind.<pkg>.*`) — ver
[`docs/kof-security-2026-12.md`](docs/kof-security-2026-12.md) (auditoria da
Etapa 0, decisões, comandos, rotas HTTP e benchmarks medidos).

```bash
# CLI de segurança
kof run src/Main.kf --security status disposable-vulnapp
kof run src/Main.kf --security red disposable-vulnapp
kof run src/Main.kf --security blue disposable-vulnapp
kof run src/Main.kf --security benchmark
kof run src/Main.kf --security train
kof run src/Main.kf --security policy

# API HTTP local (JVM)
kof run src/kofmind/http/Main.kf --serve 8787
curl -s http://127.0.0.1:8787/security/status?project=disposable-vulnapp
curl -s -X POST http://127.0.0.1:8787/security/analyze \
  -H 'Content-Type: application/json' \
  -d '{"project_id":"campanha","mode":"RED_TEAM","context":"GET /api/users 401"}'
```

**Ciclo 3 — Lab Training, calibração independente e exposição no HEXRA (23/12/2026)** — treinamento
contínuo sobre os **66 laboratórios locais** (65 PASS executados pelo runner; `85_protobuf` externo
não executado; zero containers `hc-lab-*` remanescentes; duas falhas transitórias do lote reexecutadas
com PASS e preservadas no histórico). Entregue:

- **Dataset sanitizado** (`data/security/lab_training_cases.jsonl` +
  `src/kofmind/security/LabTrainingData.kf`): 66 casos derivados de documentação
  dos labs, **splits estritos por laboratório** (`calibration` 20, `holdout` 14,
  `train` 12, `dev` 10, `regression` 10), sem flags/segredos.
- **Calibração independente (Platt)** ajustada apenas no split `calibration`
  (`fit_cases=20`, `leakage_free=true`): ECE autoral **0.2569→0.0361** (Brier
  0.0726→0.0020) e ECE no **holdout de labs** **0.1807→0.0127** (14/14 exatos,
  F1=1.0); política em holdout de labs F1 **0.7273→0.9333**.
- **Reasoning/Eval ampliados**: 51 casos autorais (11 benignos/ambíguos; F1=1.0),
  KB **59 casos** (Top1=1.0; **36 docs/149 chunks**), Secret Intelligence
  **10/10** com redação **16/16**, memória 8/8.
- **Secret Intelligence v3**: parser passivo de configs (dotenv/JSON/YAML/INI/
  TOML), entropia/Base64/hex como metadado seguro, correlação de serviço e
  supressão de metadados públicos/JWK; achados sempre `CANDIDATE`.
- **HEXRA**: `structured_findings`/`evidence_state` em API/chat/GUI;
  `POST /api/intelligence/secrets`, `GET /api/intelligence/evaluations`;
  CLI `hexra intelligence secrets|history`; aba **Kof-Mind** com calibração,
  histórico, formulário passivo de segredos e achados estruturados.
- **Documentação persistente**: `docs/LAB_TRAINING_INVENTORY.md` (66 labs),
  `docs/LAB_TRAINING_PROGRESS.md`, `docs/TRAINING_DATASETS.md` e scripts
  reproduzíveis em `scripts/lab_training/`.
- **Validação**: suíte Kof **461/461 PASS**, CLI **52 PASS** (após novo caso de
  parser de config), `scripts/test-all.sh --quick --skip-e2e` 8/8 steps,
  benchmark PASS, HEXRA Go/vet + frontend 74 testes/typecheck/build + E2E 14/14.
  Limitações: dataset pequeno/derivado de documentação curada; calibração não
  prova generalização universal; `VALIDATION` permanece manual.

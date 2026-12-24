# kof-mind — status, auditoria e evolução

> branch `lab` · HEAD `510f219` · atualizado 24/12/2026
> Todos os números abaixo foram medidos executando o código; nada foi inferido.

---

## 1. O que foi implementado (checklist do prompt original)

| # | item | estado | onde |
|---|---|---|---|
| 1 | core: intenção → memória → ferramentas, resposta PT-BR | ✅ | `core/DialogueEngine.kf`, `core/Intent.kf`, `core/ConversationalIntelligence.kf`, `core/ResponseComposer.kf`, `core/ResponseDepth.kf` |
| 2 | memória episódica/conversacional + expiração + fato × hipótese | ✅ | `memory/MemoryStore.kf`, `memory/Episodes.kf` (`expireOlderThan`, `recallWithPrecedence`), `memory/HybridRecall.kf` |
| 3 | Planner com os 8 estados, permissões, encadeamento | ✅ | `tools/Planner.kf` (`enum PlanState` + `{resultado}` + `Permissions`), `tools/Runtime.kf` (autorização central por operação) |
| 4 | WebSearch/WebReader no registry + Gemini opcional offline | ✅ | `research/SearchTools.kf`, `research/LlmProvider.kf` (OfflineProvider sem chave) |
| 5 | neural: subpalavra, Word2Vec, GRU, classificador, dataset com manifesto, treino reprodutível | ✅ | `neural/` (22 arquivos), `data/train/MANIFESTO.md` |
| 6 | benchmarks + build nativo | ✅ com ressalva | `bench/`, binário nativo 1,5 MB; catálogos do boot desligáveis (Kof4j#1237) |
| 7 | CLI em `src/kofmind/cli/Main.kf` + API HTTP | ✅ | `cli/Main.kf` (+ entrypoint fino `src/Main.kf`), `http/HttpApi.kf` (sessão isolada + token) |

### Módulos além do checklist (pedidos posteriores)

- `learning/` — aprendizagem autônoma: perfil configurável, planejamento por subtemas, **relevância real** (rejeita conteúdo impertinente), consolidação com proveniência/versão, persistência confirmada, aprovação humana, **pesquisa adaptativa por lacuna**.
- `tools/` de engenharia — ToolRuntime, Shell (allowlist), Git (sem destrutivo), RepoFs, Editor cirúrgico com hash, CodeIndex incremental, AgentLoop com limites e detecção de ciclo, EngineeringAgent.
- `core/Coverage.kf` — atos analíticos (comparação, causal, como fazer, mecanismo, análise).
- `core/KnowledgeCoverage.kf` — mede o que se sabe/falta antes de declarar desconhecimento.

### CLI, o que funciona hoje

```
me ensina java                       -> lição em 6 passos, com continuidade
me ensina fotossíntese               -> pesquisa, aprende, sintetiza (Wikipédia ao vivo)
já aprendeu?                         -> lê o registro real do ciclo
compare REST e GraphQL               -> comparação com critérios (não grava fato falso)
por que o céu é azul?                -> causal, declara a lacuna e oferece pesquisa
o que é árvore binária de busca?     -> pergunta normal (não vira pesquisa)
pesquise sobre fotossíntese          -> 6 consultas, 3 fontes aceitas, 50% cobertura, parcial honesto
KOFMIND_LEARNING_MODE=assisted       -> pausa e pede "sim"/"não" antes de gravar
```

---

## 2. Auditoria de falhas (o que estava errado e foi corrigido)

| defeito | impacto | correção | prova |
|---|---|---|---|
| **"compare REST e GraphQL" gravava "Compare rest é graphql" na memória** | fato falso persistido | imperativo não vira fato; rota analítica própria | `CoverageEngineTest` |
| GRU: reset gate `r ⊙ bhn` no forward e `dz` com sinal invertido | modelo não era GRU canônica | equações corrigidas; `wx/ux` mortos removidos | `GruGradCheck` erro **5,1e-11** |
| `ToolRegistry.execute()` não checava política | **bypass de autorização** em chamadas diretas | guard central por operação | `GuardTests` |
| `HttpApi` com engine único compartilhado | sem isolamento por usuário | `SessionTable` por `X-Session` + token | `ApiSessionTest` |
| "vários cores" — `charAt` O(índice) no nativo | boot nativo de 380 s | catálogos configuráveis; **0,01 s / 7 MB** | Kof4j#1237 |
| `time.formatInstantIso` ausente no nativo | binário não compilava | `time.todayIso()` | Kof4j#1236 |
| "já aprendeu?" dizia "Sim, aprendi" após falha total | mentia sobre sucesso | "Tentei aprender" | `ApprovalConversationTest` |
| "bactérias" não recuperava "bacteria"; radical "bacteri"≠"bacteria" | memória "surda" a flexão | radical simétrico | `HybridRecall` |
| "são" não era stopword → virava sujeito | cobertura errada | auxiliares em `isStopword` | `HybridIntegrationTest` |
| resposta telegráfica para pergunta complexa | qualidade | `ResponseDepth` N1–N5 | `ResponseDepth` 12 testes |
| "então pesquisa", "árvore de busca" | rota errada | verbo de pesquisa só no início/após auxiliar | `CoverageClassificationTest` |

### Falhas abertas / limites honestos

- **Pesquisa só tem um provedor real** (Wikipédia PT-BR). Fora dela: `no_sources`, não invenção.
- **`contradictionAnalysis` no config, sem implementação ainda.**
- **Retomada de pesquisa interrompida** não existe.
- **Lições** (TeachingEngine) existem para java, kof e orientação a objetos; outros assuntos vão para pesquisa.
- **Sinônimos** são tabela declarada (~35 grupos), não embedding; termo fora da tabela volta à busca lexical.
- **`Time`/`date` no nativo** só via `todayIso` + aritmética de ms.
- **Testes de rede ao vivo** (Wikipédia) são instáveis durante suítes longas — provados verdes quando a rede está de pé.

---

## 3. Resultados dos testes (medidos)

| conjunto | resultado |
|---|---|
| métricas conversacionais (`bench/ConversationalMetrics`) | **19/19** — intenção 9/9, continuidade 3/3, recusa indevida 6/6, determinismo 1/1 |
| benchmark de cobertura (`bench/CoverageBench`, rubricas, sem rede) | **15/15 PASS** — intenção 0 falhas, conteúdo 0, defeito 0 |
| benchmark agentic (repo real) | **9/9 PASS** |
| aprendizagem (`rolling`) | benchmark 10/10, aprovação 6/6, integração 5/5 |
| pesquisa adaptativa | 9/9 (parada explícita, lacunas, sem consulta repetida, injeção rejeitada) |
| recuperação híbrida | 6/6 + integração 5/5 |
| suíte completa (última execução concluída) | **115 arquivos verdes, 2 falhas = 1 teste de rede**, provados verdes com rede |
| suíte offline completa (`--tag unit`, 23/12, `670076d`) | **155 passed, 0 failed, 2 skipped** (ver §Integração do PR security) |
| GRU | gradiente analítico × numérico: **5,1e-11**; dev **0,877** |

Observação: a suíte completa re-executa todos os testes do módulo (~500 em
24/12) por arquivo (~6 min/arquivo; ~175 arquivos → ~17 h). Para o dia a dia,
`kof test <arquivo> --module-root src --tag unit` (§docs/perfis-de-teste.md).

---

## 4. Evolução real

```
Dia 1   core PT-BR + memória + ferramentas + pesquisa        (fases 1–4)
        neural em Kof puro: GRU, Word2Vec, classificador     (fase 5)
        benchmarks + nativo 8,5 MB                           (fase 6)
        CLI + API HTTP                                       (fase 7)

Missão auditoria (12/16)
        GRU corrigida e provada por gradiente numérico; bypass de
        autorização fechado; API com sessão isolada

Missão conversacional (12/16)
        camada pragmática (ensino × aprendizado × armazenamento),
        TeachingEngine real, estado de atividade, mensagens curtas
        ("continua", "não entendi") tratadas em contexto

Missão aprendizagem (12/16)
        perfil, planejamento, relevância que rejeita OGM/novela para
        "prompt injection", consolidação com proveniência, validação
        por recuperação, benchmark 10/10; depois aprovação humana

Missão cobertura (12/17)
        auditoria de 12 perguntas: 11 com defeito, 1 gravando fato falso
        → atos analíticos, ResponseDepth N1–N5, KnowledgeCoverageAnalyzer,
          benchmark de rubricas 15/15

Missão pesquisa/recuperação (12/18)
        pesquisa que itera por lacuna e nunca declara completo sem cobertura
        recuperação por sinônimo e flexão no motor
```

### Comparação direta (antes → agora, medido pelo CLI)

| pergunta | antes | agora |
|---|---|---|
| compare REST e GraphQL | grava fato falso | comparação, oferece critérios/pesquisa |
| por que o céu é azul? | "Não entendi" | causal, declara limite |
| o que é árvore binária de busca? | pesquisa errada | pergunta normal |
| me ensina fotossíntese | "não tenho lição" | pesquisa, aprende, sintetiza |
| pesquisar assunto complexo | 3 trechos, "pronto" | 6 consultas, cobertura + lacunas, parcial honesto |
| boot nativo | ~380 s | 0,01 s (sem catálogos) |

---

## 5. O que falta para o critério de sucesso completo

> **Atualização 24/12** — os 5 itens desta lista foram entregues na missão
> Evolução de Conhecimento (`docs/evolucao-conhecimento-fase0.md`):
> 1. contradição entre fontes e retomada de pesquisa → `learning/Evolution.kf`
>    (ContradictionAnalyzer) + `learning/ResearchCheckpoint.kf` (✓);
> 2. mais domínios → `learning/domains/Core.kf` (matemática, física, biologia) (✓);
> 3. provedor adicional → `research/ResearchProvider.kf` (`MdnResearchProvider`) (✓);
> 4. testes sem rede → perfis `offline` (tag `unit`) e `live` (tag `network`)
>    (`scripts/test-profile.sh`; `docs/perfis-de-teste.md`) (✓);
> 5. benchmark de 150 → `data/bench/multidisciplinar-150.jsonl` + `bench/MultidisciplinaryBench.kf` (✓).

O que continua aberto (limites honestos, ver `docs/REMAINING_LIMITATIONS.md`
e fins de `docs/evolucao-conhecimento-fase0.md`): contradição é lexical;
independência de fontes é domínio + Jaccard; calibração tem 14 casos
rotulados (brier=0.079 ece=0.186); benchmark 150 sem pesquisa responde 1 e
abstém 149; suíte completa leva ~17 h (~6 min/arquivo, catálogo re-executado
por arquivo); `qemu`/native cross e TLS são limitações de ambiente/runtime.

---

## Especialização Offensive Security Intelligence (22/12/2026)

- Novo pacote `src/kofmind/security/` (`Models`, `Support`, `Manifest`,
  `KnowledgeBase`, `Knowledge`, `Reasoning`, `Analysis`, `Engine`, `Finetune`,
  `Benchmark`) integrado ao `DialogueEngine`, CLI (`--security ...`) e API HTTP
  (`/security/health|status|knowledge|analyze|differential|feedback|finetune|report`).
- `labs/disposable-vulnapp`: laboratório descartável com manifesto, 6 falhas
  plantadas, candidato ruidoso, harness ofensivo e teste de regressão.
- `knowledge/`: 32 documentos / 131 chunks autorais com metadados de fonte,
  licença, versão e confiabilidade; busca híbrida local com citações e
  re-ranking por feedback.
- Build no Kof 0.8.1: imports de diretório + `kof.toml` (`[sources] app = "src"`).
- Benchmark local: **PASS** (6/6 confirmados, FP 1→0 após feedback, remediação
  validada sem regressão, 5/5 sinais de log, isolamento entre projetos,
  auto-treinamento: passos=1/exemplos=15/acurácia=1.0).
- `SelfImprove.kf` (auto-aprendizagem a cada uso): política logística treinada
  online com exemplos hash, priorização de hipóteses/recomendações, pesquisa
  MITRE CWE + Wikipédia com cache e notas citáveis em `<home>/security/kb/learned.jsonl`;
  `/security/status|train|research`, CLI `--security train|research|policy`.
- Suíte de segurança: 8 testes PASS; catálogo 448 testes, 2 falhas ambientais
  pré-existentes de `ShellTests` (`/home/mel/kof-mind`).
- Documento completo: `docs/kof-security-2026-12.md`.


---

## Evolução contínua — ciclo 22/12/2026

- **Testes**: 450/450 PASS (`0 failed of 450`) — `ShellTests` com path
  dinâmico (`KOFMIND_TEST_ROOT`/`PWD`), novo teste de gates da avaliação e
  teste de holdout/histórico/rollback da política.
- **Reasoning Engine**: extração estrutural de HTTP/JSON/params/headers,
  SQLi/NoSQLi/XSS/traversal/SSRF/SSTI/command injection/mass assignment/CSRF/
  smuggling, JWT (`alg/exp/nbf/iss/aud/claims`), contradições em contexto
  passivo, alternativas benignas, testes priorizados e autorrevisão em todo
  relatório. Avaliação: 16/16, F1 0.7647→1.0, Brier 0.17→0.0513, ECE
  0.3263→0.2156.
- **Knowledge Base**: busca lexical IDF/cobertura/seção/path + 9 novos docs
  citados (30 docs / 120 chunks; antes 21/90); avaliação 30 casos com Recall@3
  1.0, MRR 1.0, Top1 1.0 (antes 20 casos: MRR .975, Top1 .95).
- **Aprendizagem**: `SecurityPolicyModel` com split holdout estratificado,
  refit em todos os exemplos, Brier/precision/recall, gate contra regressão,
  `rollbacks`, histórico `<home>/security/model/history.jsonl`; avaliação
  antes/depois: F1 0.6667→0.9091, FPR 1.0→0.0, Brier 0.4304→0.0797; o modelo
  do usuário não é alterado pela avaliação.
- **Memória**: deduplicação de observações idênticas (conhecimento do
  benchmark 47→38 sem perder achados/FP).
- **Benchmark**: expandido com `secRunEvaluation` e critérios de
  raciocínio/KB/aprendizagem/memória; continua PASS com bloco `Avaliacao`.
- **CLI**: wrapper `bin/kof` (comandos curtos `kof sec ...`, `kof ask`,
  `kof analyze`, `kof diff`, `kof jwt`, `kof learn/train/research/policy`,
  `kof bench`, `kof eval`, `kof report`, `kof lab`, `kof test`), `--sec` no
  CLI Kof, `--json`, tempo real, exit codes, instalação local
  (`scripts/install-cli.sh`) e autocomplete; `scripts/test-cli.sh` 39 PASS.
  CLI antiga preservada.
- **Documentos**: `docs/EVOLUTION_LOG.md` (ciclos, métricas, limitações,
  próximos passos), `docs/CLI_REFERENCE.md` (comandos novos e antigos),
  `docs/kof-security-2026-12.md`.


---

## Ciclo 2 — 22/12/2026 (diretriz + inteligência verificável)

- **Diretriz**: `docs/DIRETRIZ_ARQUITETURAL-KOF-MIND.md` registra a fronteira
  permanente (HEXRA coleta; Kof-Mind interpreta/correlaciona/recomenda;
  pentester valida; sem pentest autônomo, sem payloads contra alvos, sem
  validar credenciais, sem chave pública como segredo, sem segredo completo em
  relatório).
- **Secret Intelligence** (`SecretIntel.kf`): 6 classes de candidatos, redação
  de valores, `CANDIDATE/validated=false`, zeros FP em chave pública/placeholder;
  integrado a `analyzeContext`, CLI `kof sec secrets` e `POST /security/secrets`.
- **Achados estruturados** (`StructuredFindings.kf`): todos os campos exigidos
  pela diretriz; `structured_findings[]` em JSON/report e seção de relatório.
- **Reasoning v2**: parser JSON recursivo por caminho, headers duplicados,
  multipart/binário, decodificação profunda, XXE/open redirect/upload/GraphQL/
  WebSocket/cache, `secAnalyzeRequestSequence`, `secAnalyzeAuthorizationMatrix`.
- **Avaliação v2** (`Eval.kf`, `ConfidenceCalibration.kf`): 42 casos de
  raciocínio (11 benignos/ambíguos, 42/42 exatos, F1=1.0, holdout 14/14,
  abstenção 11/42, Brier 0.0647/ECE 0.2412), 49 casos de KB (Top1/MRR/Recall@3
  1.0), aprendizagem em teste separado (F1 0.6667→0.9000, FPR 1.0→0.1, Brier
  0.4624→0.0674; holdout interno acc 1.0/Brier 0.1228/n=8), Secret Intelligence
  6/6 + redação 8/8, memória 8/8. Relatório inclui `per_class`, calibração por
  faixa, `local_labs` (SKIP) e comparação histórica/regressão.
- **Política/memória/KB**: 80 features compatíveis com 48 legadas, holdout
  rotativo, snapshots `model/snapshots/v<N>.txt`, rollback manual, histórico;
  feedback `confirmed/rejected/false_positive`; dedup semântica de observações,
  dedup de hipóteses, decay/TTL e resolução FP/SUPPORTED; KB com bônus de
  confiabilidade, dedup por hash, cache de pesquisa com TTL; **32 docs/131
  chunks**; KB/cobertura de avaliação ampliadas.
- **HEXRA**: `SecurityStatusResponse`/`KofMindStatus` com Brier/avaliação/
  rollbacks/última avaliação; `SecurityEvaluation`/`SecurityEvaluate`/
  `SecurityBenchmark` no cliente/Registry; rotas backend
  `/api/intelligence/evaluation|evaluate|benchmark`; CLI `hexra intelligence
  evaluation|evaluate|benchmark`; aba **Kof-Mind** na GUI com métricas,
  calibração, labs e ações. Go `./...` e vet OK; frontend **74 testes**,
  typecheck/build OK; **E2E Playwright 14/14 PASS**.
- **CLI/operação**: flags `--quiet/--format`, comandos `secrets|sequence|
  matrix|projects|policy history|policy rollback`, completions Bash/Zsh/Fish
  com projetos dinâmicos; `scripts/maintenance.sh` (dry-run default),
  `scripts/test-all.sh`, CI nos dois repos.
- **Validação final**: `kof test` **457 testes, 0 failed**; CLI integration
  **51 PASS, 0 FAIL**; `scripts/test-all.sh --quick --skip-e2e` **8/8 steps**
  (CLI, eval gates, benchmark, maintenance, Go test/vet, frontend, smoke);
  E2E Playwright **14/14 PASS**; HTTP local e manutenção testados. Detalhes
  em `docs/EVOLUTION_LOG.md` (seção 8.4.1).
- **Limitações**: F1=1.0 em gabarito autoral pequeno (não generalização);
  holdout determinístico não cego; ECE 0.2412 (calibração honesta ainda
  imperfeita); política com 1 FP/1 FN em 20 casos de teste; labs locais
  externos ausentes (SKIP); raciocínio determinístico; cold start JVM ~6–8 s;
  nada commitado/pushado.

---

## Ciclo 3 — Lab Training e calibração independente (23/12/2026)

- **Labs locais**: 66 diretórios; **65 PASS** via `scripts/lab_training/run_labs.py`
  (tempos/evidências em `docs/LAB_TRAINING_PROGRESS.md`), zero containers
  `hc-lab-*` remanescentes; `85_protobuf` externo/não executado pelo runner.
  `82_ship` e `78_raw` falharam no lote e passaram na reexecução individual
  (histórico preservado).
- **Datasets/docs**: `data/security/lab_training_cases.jsonl` (66 casos, splits
  estritos por lab: 20 calibration/14 holdout/12 train/10 dev/10 regression),
  `src/kofmind/security/LabTrainingData.kf`,
  `docs/LAB_TRAINING_INVENTORY.md`, `docs/LAB_TRAINING_PROGRESS.md`,
  `docs/TRAINING_DATASETS.md`.
- **Calibração Platt**: fit só em `lab-calibration` (20/20 exatos,
  `leakage_free=true`). ECE/Brier: autoral 0.2569→0.0361 / 0.0726→0.0020;
  holdout de labs 0.1807→0.0127 / 0.0359→0.0002 (14/14 exatos).
- **Eval**: raciocínio 51/51, KB 59/59 (Top1=1.0, 36 docs/149 chunks), Secret
  Intelligence 10/10 (redação 16/16), política em holdout de labs
  F1 0.7273→0.9333.
- **Secret Intelligence v3**: parser passivo de configs, entropia/Base64/hex
  sem vazar conteúdo decodificado, correlação de serviço, supressão de
  metadados públicos; `CANDIDATE`/`validated=false`.
- **HEXRA**: novos campos/rotas/CLI/GUI e testes (Go/vet, frontend 74, E2E 14/14);
  ver `docs/EVOLUTION_LOG.md` §9 e `docs/TRAINING_DATASETS.md`.
- **Validação Kof**: `kof test` **461/461 PASS**; CLI **52 PASS**;
  `scripts/test-all.sh --quick --skip-e2e` **8/8 PASS**; benchmark PASS.

---

## Integração do PR security + reparo de imports (23/12/2026)

- `a61535b` — merge de `origin/main` (PR lunalully: security intelligence,
  `ab00c10`) no `lab`, mantendo fases 6/8/9 do lab e o pacote `security`
  (16 arquivos em `src/kofmind/security/`, `src/securitytests/SecurityEngineTest.kf`,
  `knowledge/`, `labs/disposable-vulnapp/`, `bin/kof`, `.github/workflows/ci.yml`).
- `9d1419f`, `389d2a2`, `7eb4def`, `e8f7f5b` — imports por arquivo restaurados
  (o PR trocou imports explícitos por wildcards e removia imports que o
  `kof test` por arquivo exige):
  - 15 arquivos de `src/kofmind/security/*.kf` ganharam `import kofmind.security.Support`
    (helpers `sec*` vivem em `Support.kf`; faltavam desde o PR);
  - `http/ApiSessionTest.kf` e `http/Main.kf` (+`HttpApi`), `tools/Git.kf`
    (+`ToolSpec`), `tools/GitTests.kf` (+`GitTool`), `tools/AgentLoopTests.kf`
    (+`AgentLoop`, `AgentPlan`, `Runtime`, `RepoFs`, `Git`, `Shell`), `tools/CodeIndex.kf`
    + `EditorTests.kf` (+`Editor`), benchmarks e 44 arquivos do lab.
- **Prova**: `kof check` em cada um dos **157 arquivos** de `src` — 0 erros;
  `GitTests` 0/442, `AgentLoopTests` 0/442, `ApiSessionTest` 0/460,
  `SecurityEngineTest` 0/450, `CoverageEngineTest`/`TranscriptFixes` 0/442.
- `lab` sincronizado com `main` (`e8f7f5b` em ambos; push em `23/12`).

- **Suíte offline completa (23/12, HEAD `670076d`, `--tag unit`)**:
  **155 arquivos passed, 0 failed, 2 skipped** (1/1 em `.`, 13/13 bench,
  1/1 cli, 34/34 core, 3/3 http, 19/19 learning, 1/1 learning/domains,
  6/6 memory, 22/22 neural, 7/7 research, 4/4 runtime, 15/15 security,
  28/28 tools, 1/1 securitytests; 45.7 Ms de parede, `cli/Main.kf` o mais
  lento com 428 s). Também: 17 testes de `Evolution`/`Independence` que
  estavam sem tag foram marcados `unit` (`670076d`).

---

## Integração do PR #1 (security/ressalvas2-hardening) e correções (24/12/2026)

- `382d874` — merge de `origin/lab` (PR #1 lunalully: `af21a43`/`6581fd6`) no
  `lab`: `ArtifactReview`/`ArtifactModels`/`ArtifactParsers`/`ArtifactCode`/
  `ArtifactWeb`/`ArtifactDependencies`/`ArtifactSecretsV4`/`ArtifactCorrelation`/
  `ArtifactSink`/`ArtifactEval`/`ArtifactTrainingData`/`EcosystemAnalysts`/
  `ReasoningEvidence`, `neural/ModelStore` + `neural/ModelPipeline`,
  `tools/Sandbox`, hardening de `HttpApi`/`Json`/`MemoryStore`/`Runtime`/`Shell`/
  `RepoFs`/`CodeTool`, KB `artifact-intelligence`, docs e scripts.
- `afdfcfa` — o PR trocou os imports explícitos por wildcard de pacote, que
  **não** resolve símbolo do próprio pacote no `kof test` por arquivo: 92
  arquivos ganharam os imports explícitos de irmãos; os módulos artifact
  ganharam imports entre si; `ArtifactReview.secRunArtifactReview` passou a
  aceitar `SecurityKnowledgeBase?` (testes/`ArtifactEval` passam `null`, SEM048
  antes); `EcosystemAnalysts(+Test)`, `ModelStore`, `ModelPipeline`, `GitTests`,
  `ShellTests`, `RepoFsTests` restaurados. **`kof check` nos 174 arquivos de
  `src`: 0 erros.**
- `8060c5d` — sandbox fail-closed quebrava com usuário perto de 1024 threads
  (JVM do `kof test`): `prlimit --nproc=1024` fazia `bwrap` falhar com
  `Creating new namespace failed: Resource temporarily unavailable` (o kernel
  conta CLONE_NEWUSER contra RLIMIT_NPROC). `sandboxNproc()` usa
  `ps -u <uid> -o nlwp=` (total de threads do usuário) + 1024, piso 1024, teto
  65536, override `KOFMIND_SANDBOX_NPROC`. Medido no `kof test`: nproc=2065
  (threads=1041) → bwrap exit=0; **ShellTests 0 failed/492** (antes 4 failed).
- Testes parciais pós-PR#1: `ArtifactReviewTest` 7/7 (os 4 failures do arquivo
  eram os 4 de Shell/Sandbox acima), `SecurityEngineTest` 0/450.

---

## Nativo: `json.encode(record)` de outro pacote (24/12/2026)

- **Defeito Kof4j #1240** (medido, repro mínimo): no alvo nativo,
  `json.encode(record)` devolve `{}` quando o record não está declarado na
  unidade de compilação da chamada (`CompilerDriver.classFieldsOrdered` só
  olha `currentUnit.declarations()`); no JVM os campos saem corretos. O
  binário nativo gravava `{}` no `memory.jsonl` (e o `decodeEntry` rejeitava
  as linhas).
- **Contorno em kof-mind**: `MemoryStore.encodeEntry(e)` monta a linha campo
  a campo com `json.encode(string)` para o escape (mesmo formato do JVM);
  `persistAppend`/`saveAllUnlocked` usam `encodeEntry`. Teste novo
  "memoria: encodeEntry monta a linha campo a campo e decodifica de volta" —
  `MemoryStore.kf` **0 failed of 493**.
- **Medido no nativo** (rebuild de `src/Main.kf` → 4,2 MB): `memory.jsonl`
  agora tem JSON real (`{"id":...,"kind":"declarative",...}`), RSS máximo
  **16,3 MB**, wall 1,60 s (4 turnos learn/ask/calculator).

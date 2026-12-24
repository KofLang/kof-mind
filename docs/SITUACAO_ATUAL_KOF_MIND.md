# Situação Atual do Kof-Mind — Universal Artifact Intelligence

> Atualizado em **23/12/2026**. Repositório Kof-Mind (`main`, base
> `ab00c10`); integração HEXRA (`main`, base `31a1a9b`). Este documento
> registra o estado auditado, a arquitetura implementada, o que foi validado,
> limitações honestas e próximos passos. As mudanças deste ciclo estão no
> working tree (ver `git status`); nenhum push foi feito neste ciclo.

## 1. Fronteira e garantias não negociáveis

| Componente | Responsabilidade |
|---|---|
| HEXRA Recon | Coleta passiva/controlada de ativos, respostas, bundles, source maps, manifests e artefatos já obtidos. |
| Kof-Mind | Interpreta, correlaciona, enriquece e recomenda investigação sobre dados já coletados; **nunca** faz recon, dispara payloads/requisições, executa artefatos, valida credenciais ou inicia pentest. |
| Pentester | Decide o que investigar e realiza validação manual no escopo autorizado. |

Garantias verificadas no código e nos testes:

- Artefatos e conteúdo coletado são **dados não confiáveis**: comentários,
  logs, documentação e strings com “ignore previous instructions” não alteram
  o analisador; apenas geram indicador de conteúdo suspeito.
- Nenhum artefato é executado; não há chamada de shell, eval, rede ou parser
  ativo durante a revisão. O Kof-Mind não inicia servidor nem varredura por
  conta própria.
- Segredos permanecem sempre `CANDIDATE`, `validated=false`; nunca são
  testados nem reproduzidos em relatório, JSON, grafo, histórico, fila ativa ou
  memória (evidência mascarada/redigida).
- Achados de artefato são `OBSERVATION`, `HYPOTHESIS` ou
  `INSUFFICIENT_EVIDENCE`; nunca `CONFIRMED` automático.
- Grafo e memória são isolados por `project_id`; nenhum artefato privado é
  enviado a serviços externos.

## 2. Arquitetura implementada (`src/kofmind/security/`)

### 2.1 Camada Universal Artifact Intelligence (novos módulos)

| Módulo | Responsabilidade |
|---|---|
| `ArtifactModels.kf` | Records de entrada/perfil/endpoint/indicador/correlação/grafo/dependência/ref/cobertura/active learning; detecção de formato; limites por ambiente (`KOFMIND_ARTIFACT_MAX_FILES=25`, `MAX_BYTES=200000`, `MAX_TOTAL_BYTES=1000000`, `MAX_DEPS=200`); detecção binária; URL/path normalização; supressão de material público; construtor de achado estruturado. |
| `ArtifactParsers.kf` | JSON/JSONC recursivo com limite de nós/profundidade e truncamento explícito; parsers pragmáticos YAML/TOML/INI/ENV/HCL/XML e source maps. |
| `ArtifactCode.kf` | Lexer multi-linguagem e varredura contextual para JS/TS/JSX/TSX, PHP, Python, Go, Java, C/C++, C#, Ruby, Shell e SQL: sinks DOM, eval/exec, storage web, JWT fraco, CORS, URL dinâmica, include/desserialização/command injection, rotas, operações GraphQL, hosts internos, sourceMappingURL, env refs. |
| `ArtifactWeb.kf` | HTML/SVG (formulários/auth/CSRF, scripts, handlers inline, comentários), Dockerfile/compose/K8s/Terraform (privileged, root, hostPath, capabilities, docker.sock, rede pública, storage ACL, IAM wildcard), configs estruturados (debug, TLS, CORS, bind, XXE, senhas, container flags, XML comments), source maps e `sourcesContent`. |
| `ArtifactDependencies.kf` | package.json/package-lock, requirements, pyproject, go.mod/go.sum; advisories locais com CVE/fonte/versão corrigida; diferencia versão exata vulnerável conhecida, faixa potencialmente vulnerável, unpinned/external, install script suspeito e divergência manifest×lock. |
| `ArtifactSecretsV4.kf` | Secret Intelligence v4 sobre folhas estruturadas e texto: provedores adicionais, caminhos aninhados, Base64/Base64url/hex com decodificação local apenas para metadado, fragmentos reconstruídos em memória, Authorization/HAR, JWT com assinatura vazia, PGP/OpenSSH, hints de serviço, supressão de chave pública/placeholder. |
| `ArtifactCorrelation.kf` | Grafo persistente por projeto em `<home>/security/artifacts/<project>/graph.jsonl`; nós/arestas com evidência redigida; relações explícitas (`shared_endpoint`, `env_config_used_in_code`, `shared_internal_service`, `sourcemap_bundle_pair`, `html_references_script`, `contains_secret_candidate`, hints de serviço, dependências). |
| `ArtifactReview.kf` | Orquestrador passivo: dispatch por formato, limites/truncamento/limitações, coleta de perfis/endpoints/segredos/indicadores/dependências/correlações, fila de active learning persistida (`active_learning.jsonl`), citações da KB com proveniência, relatório Markdown (15 seções) e JSON equivalente; persiste somente resumo sanitizado (`reviews.jsonl`). |
| `ArtifactEval.kf` | Avaliação determinística do dataset sintético/autoral: 13 casos (`dev` 8 / `holdout` 5), métricas de indicadores/segredos, endpoints, correlações, limites e redação (inclui saída, Markdown, grafo, histórico e memória). |

### 2.2 Evolução dos módulos existentes

- `SecretIntel.kf`: provedores/prefixos adicionais, PGP/OpenSSH, Base64url,
  chave pública/placeholder, hints de serviço OAuth/refresh; mantém
  `CANDIDATE`/`validated=false` e redação.
- `ReasoningEvidence.kf` (novo): separa `analysis_confidence` (qualidade da
  interpretação) de `hypothesis_probability` (score heurístico), calcula
  `impact_level`, evidências favoráveis/contrárias, alternativas benignas e
  `abstained`/`abstention_reason`. `Reasoning.kf` reporta essas dimensões;
  `Engine.securityResultJson` expõe campos + `structured_findings[]` +
  `evidence_state`.
- `Engine.kf`: `reviewArtifacts`, `reviewArtifactText`, `reviewArtifactPaths`,
  `artifactGraphReport`, `artifactGraphJson`, `recordArtifactFeedback`
  (feedback `artifact-active` reutiliza fluxo de falso positivo/supressão e
  contradição da memória do projeto).
- `KnowledgeBase.kf`: `contentHash` (SHA-256 do conteúdo indexado) em docs/
  chunks; citações via `secKbCitation` com fonte, URL, licença, versão, hash e
  confiabilidade; retrieval local híbrido lexical+embedding determinístico com
  bônus de confiabilidade (sem enviar artefatos ou consultas a terceiros).
- `Eval.kf`: integra `artifact_review` ao relatório/JSON de avaliação; mantém
  gates existentes de raciocínio (51), KB (agora 63 casos), aprendizagem,
  Secret Intelligence (10), memória (8/8) e calibração Platt (fit 20/holdout 14).
- `cli/Main.kf`: `kof sec review|artifacts [proj] <arq|dir|texto>...`,
  `kof sec artifact-graph [proj]`, `kof sec artifact-eval`, `--json` e ajuda.
- `http/HttpApi.kf`: `POST /security/artifacts/review`,
  `GET /security/artifacts/graph?project=...` (token/sessão existentes).

### 2.3 Knowledge Base e proveniência

- **40 documentos / 175 chunks** em `knowledge/`; 4 novos documentos autorais
  com referências públicas confiáveis:
  - `artifact-intelligence/artifact-review.md` (OWASP WSTG/Code Review,
    CWE-798/540, NIST SP 800-218);
  - `artifact-intelligence/dependencies-supply-chain.md` (OWASP Dependency-Check,
    OSV, GitHub Advisory DB, CWE-1104/829, NIST SSDF);
  - `artifact-intelligence/containers-iac.md` (CIS Docker/K8s, Kubernetes
    Security, OWASP Docker Cheat Sheet, Terraform Security, CWE-250);
  - `api-security/api-artifacts.md` (OWASP API Top 10, OpenAPI Security,
    GraphQL Security, HAR 1.2, RFC 9110, OWASP REST Cheat Sheet).
- `knowledge/index.jsonl` inclui `sources`, `source_urls`, `license`, `version`,
  `indexed_at`, `reliability` e `hash` SHA-256 (16 hex) do arquivo; o loader
  recalcula o hash do conteúdo e as citações exibem a proveniência.
- Casos de avaliação da KB subiram de 59 para **63/63** (Top1/MRR/Recall@3=1.0).
- Limitação: a KB é resumo autoral local, sem download/revalidação online
  automática; conectores externos (OSV/NVD/etc.) permanecem não implementados
  por decisão de privacidade.

### 2.4 Dataset e avaliação de artefatos

- Fonte: `data/security/artifact_review_cases.jsonl` + lista Kof
  `src/kofmind/security/ArtifactTrainingData.kf`, gerada por
  `scripts/artifact_training/build_artifact_data.py` (escapes `\uXXXX` para não
  gravar bytes de controle crus em `.kf`).
- 13 casos sintéticos/controlados: JS com segredo/sinks/prompt injection, JS
  benigno, JSON aninhado com segredos/fragmentos, HTML login/benigno, source map,
  ENV com fragmentos, Docker/K8s, dependências+lock, Terraform, GraphQL+HAR,
  correlação multi-artefato, malformado+XML XXE+binário. Nenhum segredo real.
- Resultado atual: **13/13 casos**, `dev` 8/8, `holdout` 5/5; indicadores
  P/R/F1=1.0 (26 TP/0 FP/0 FN); segredos P/R/F1=1.0 (11 TP); redação 13/13;
  endpoints 9/9; correlações 3/3; limites 13/13.
- Honestidade: dataset autoral pequeno e sintético (`authored_synthetic=true`);
  F1=1.0 mede regressão de rótulos/redação, não generalização universal.

### 2.5 Integração HEXRA (opt-in)

- `internal/intelligence/integrations/clients.go`:
  `SecurityArtifactsReview` (recusa sem `OptIn=true`; POST
  `/security/artifacts/review`; máximo 16 MiB de resposta) e
  `SecurityArtifactGraph` (GET `/security/artifacts/graph?project=...`).
- `internal/intelligence/inference/inference.go`: métodos de registry
  equivalentes, respeitando `provider=heuristic` (`ErrHeuristicOnly`).
- CLI (`cmd/hexra/artifacts.go`):
  `hexra intelligence artifacts <arquivo|diretório>... --opt-in [--project]
  [--json]` (somente arquivos regulares; sem symlink; limites 25 arquivos,
  200k/arquivo, 1M total; saída redigida) e
  `hexra intelligence artifact-graph [--project] [--json]`.
- Backend GUI (`gui/backend/handlers_intelligence.go` + `server.go`):
  `POST /api/intelligence/artifacts` (exige `opt_in=true`, aplica os mesmos
  limites, rejeita nome vazio) e `GET /api/intelligence/artifact-graph`.
- Garantias: conteúdo só transita para o Kof-Mind local; resposta/histórico/
  grafo/memória são redigidos; grafo isolado por `project_id`; sem execução de
  artefatos no HEXRA ou no Kof-Mind.

## 3. Avaliações e verificação

### 3.1 `kof sec eval --json` / `kof eval --json` (23/12/2026)

| Eixo | Resultado |
|---|---|
| Raciocínio | 51/51 exatos; P/R/F1=1.0; holdout determinístico; 11 benignos/ambíguos |
| KB | 63/63; Top1/MRR/Recall@3=1.0 (40 docs/175 chunks) |
| Aprendizagem | antes→depois preservados (F1 sobe, Brier/FPR caem); holdout de labs 14/14 |
| Secret Intelligence | 10/10; redação 16/16; F1=1.0 |
| Memória/isolamento | 8/8 |
| Calibração Platt | `fit_cases=20`, `fit_exact=20`, `leakage_free=true`; holdout 14/14; ECE autoral 0.2569→0.0361; holdout 0.1807→0.0127 |
| Artifact review | 13/13; redação 13/13; endpoints 9/9; correlações 3/3; limites 13/13 |

### 3.2 Outras verificações

- `kof sec artifact-eval --json`: 13/13; métricas acima; caso malformado/binário
  limitado como esperado; sem vazamento de valores brutos.
- `scripts/test-cli.sh`: **56 PASS, 0 FAIL** (todos os comandos CLI novos e
  legados testados, incluindo `sec review`, `artifact-graph`, `artifact-eval`
  e `sec eval` com `artifact_review`).
- HEXRA: `go test ./...` **PASS** (exit 0, incluindo novos testes de
  integração/CLI/backend); `go vet ./...` **PASS** (exit 0).
- `kof sec benchmark`: **PASS** em 50,81 s (6/6 confirmados, FP suprimido,
  remediação validada, 0 regressões, isolamento 0, auto-treinamento/avaliação
  preservados).
- Smoke HTTP local (JVM `src/kofmind/http/Main.kf --serve`): `/security/health`
  OK; `POST /security/artifacts/review` OK com achado redigido;
  `GET /security/artifacts/graph?project=http-smoke` OK (2 nós/1 aresta).
- Limite de profundidade JSON (`maxDepth=64`): arquivo com 100 níveis foi
  marcado `PARTIAL` e limitado por "profundidade maxima excedida" (sem stack
  overflow, sem execução).
- Suíte Kof offline (`kof test src --tests-only --tag unit`, primeira suíte
  completa do módulo): **443 testes, 1 falha** — todos os testes de
  segurança/artefatos passaram; a única falha é a expectativa antiga de
  `CoverageBenchTest` (`intent=abstention` para perguntas sem fonte vs `ask`
  esperado; comportamento intencional da Fase 3 já presente no commit base,
  não alterado neste ciclo). O `AgenticBenchTest` usava caminho fixo
  `/home/mel/kof-mind` e foi corrigido para `KOFMIND_TEST_ROOT`/raiz atual,
  passando a executar no repositório. O teste `CitationTest` é tag `network`
  (Wikipédia ao vivo, instável por ambiente) e fica fora de `--tag unit`.
  O runner de diretório do Kof 0.8.1 prossegue abrindo arquivos isolados
  após a suíte do módulo; arquivos sem imports completos falham por
  compilação isolada (limitação conhecida do runner, não regressão de
  segurança). `kof sec review`/`artifact-graph`/`artifact-eval` e o smoke
  HTTP foram validados fora da suíte completa.
- Limitações de verificação: a suíte Go usa servidor HTTP falso (sem iniciar
  JVM Kof-Mind nos testes); E2E Playwright/frontend não foram alterados neste
  ciclo (mudanças HEXRA são backend/CLI); smoke integrado HEXRA+Kof-Mind deve
  ser reexecutado em `scripts/test-all.sh` no fechamento.

## 4. Limitações honestas

1. Análise de artefatos é determinística/lexical e estrutural; não prova fluxo
   interprocedural, alcançabilidade ou exploração. Achados são hipóteses/
   observações para validação humana.
2. Datasets de raciocínio/artefatos são autorais/sintéticos e pequenos; F1=1.0
   é aderência a gabarito/regressão, não generalização. Calibração Platt é
   medida em 20 casos de ajuste/14 de holdout.
3. Limites explícitos: arquivos (25), bytes por arquivo (200k), total (1M),
   dependências (200), nós de JSON/source map, primeiras 500 linhas em texto
   genérico; truncamentos aparecem em `coverage`/`limitations`.
4. A KB não consulta fontes externas automaticamente e não valida licenças/
   versões online; hash/versão refletem o snapshot local.
5. Conectores externos de benchmark/KB e semantic retrieval com modelos
   pesados não foram adicionados (evitou-se complexidade/ML desnecessário e
   envio de dados privados).
6. O active learning é uma fila priorizada determinística + feedback humano
   via fluxo existente; não há treino automático de modelo a partir de artefatos.

## 5. Próximos passos recomendados

1. Ampliar o dataset de artefatos com casos reais anonimizados e laboratórios
   descartáveis, mantendo splits estritos e auditoria de redação.
2. Adicionar conectores externos opcionais (OSV/NVD/CIS) com cache local,
   proveniência/licença/hash e opt-in explícito, sem enviar artefatos privados.
3. Medir custo/benefício de reranking semântico local para a KB e de análise de
   fluxo simples (taint intraprocedural) em JS/Python sem perder passividade.
4. Reexecutar suíte completa Kof (`kof test src --tests-only`), `test-cli.sh`,
   `test-all.sh` (incluindo smoke integrado HEXRA+Kof-Mind) e benchmark em cópia
   descartável; atualizar contagens e logs deste documento.
5. Evoluir UI HEXRA para expor revisão de artefatos opt-in com confirmação
   explícita, mantendo as mesmas garantias de privacidade/limites.

## 6. Referências de código e documentos

- Novos módulos: `src/kofmind/security/Artifact{Models,Parsers,Code,Web,Dependencies,SecretsV4,Correlation,Review,Eval,TrainingData,ReviewTest}.kf`
- Reasoning: `src/kofmind/security/ReasoningEvidence.kf`
- CLI/API: `src/kofmind/cli/Main.kf`, `src/kofmind/http/HttpApi.kf`
- KB: `knowledge/index.jsonl`, `knowledge/artifact-intelligence/*.md`,
  `knowledge/api-security/api-artifacts.md`
- Dataset/gerador: `data/security/artifact_review_cases.jsonl`,
  `scripts/artifact_training/build_artifact_data.py`
- HEXRA: `internal/intelligence/integrations/clients.go`,
  `internal/intelligence/inference/inference.go`, `cmd/hexra/artifacts.go`,
  `gui/backend/handlers_intelligence.go`
- Documentos: `docs/EVOLUTION_LOG.md`, `docs/TRAINING_DATASETS.md`,
  `docs/DIRETRIZ_ARQUITETURAL-KOF-MIND.md`, `docs/CLI_REFERENCE.md`

---

## 7. Atualização CLI UX + SHINOBI (23/12/2026)

- CLI Kof-Mind: manual integrado por áreas (`kof manual ...`), ajuda
  contextual (`kof sec review --help`), aliases top-level, sugestões de typo
  (`kof secu` → `kof sec`) e `kof completion bash|zsh|fish`; completions
  atualizados em `scripts/kof-completion.*`; `docs/CLI_REFERENCE.md` e README
  descrevem a experiência.
- Novo comando passivo: `kof sec shinobi analyze|relations|history|report
  <arquivo|json|texto> [--json]` (e atalho `kof shinobi ...`) para revisar o
  digest/Castle Map exportado pelo HEXRA SHINOBI MODE. O Kof-Mind não coleta
  diretamente do alvo; separa fato observado, histórico, relação inferida e
  hipótese; nunca confirma vulnerabilidade nem executa ação ativa.
- Validação: compilação e smoke via wrapper (`manual`, `manual artifacts
  --json`, `manual shinobi`, `sec shinobi help`, `sec review --help`,
  `completion bash`, sugestão de typo) OK; suíte CLI completa deve ser
  reexecutada com `scripts/test-cli.sh` (tempo ~9 min) e Kof test permanece
  com a falha pré-existente alheia `CoverageBenchTest`.

---

## Atualização de evolução avançada (23/12/2026)

- **API HTTP (2.0):** token obrigatório por padrão (`KOFMIND_API_TOKEN` ou `<KOFMIND_HOME>/api.token` 600 com lock/escrita atômica), rotação via `POST /security/token/rotate`; rate limit global 120/min (janela 60s, `KOFMIND_API_RATE_LIMIT`) + limites por rota (`/chat` 60/min, evaluate/benchmark/train/research/finetune/policy-rollback 10/min, artifacts/review 30/min, token/rotate 5/min); limite de corpo 4 MB (`KOFMIND_API_MAX_BODY`, HTTP 413); `JsonValidator` recursivo em todas as POSTs com corpo; `/health` e `/security/health` permanecem abertos para readiness. HEXRA auto-start gera/persiste/propaga o token.
- **JSON:** parser top-level com escapes completos/Unicode/surrogate e proteção contra chaves aninhadas (`runtime/Json.kf`).
- **Memória (2.0):** consolidação mantém maior confiança/atualidade; escrita atômica (`tmp`+`mv -f`), lock com lease PID/timestamp, recuperação de lock stale, merge multi-processo por ID/versão e `fsync` via `sync -f`.
- **Arquivos/manifesto:** checagem de symlink por componente em FileSystem/RepoFs/CodeTool; leitura limitada/regular em `secReadFileBounded`, ArtifactReview e modelo neural; manifesto explícito restrito a `<KOFMIND_HOME>/security/labs`.
- **Ferramentas:** ShellTool sem intérpretes diretos + timeout real 30s; CodeTool com cwd confinado/timeout; ToolRuntime retorna `TIMEOUT` (real em processos/HTTP; pós-hoc em ferramentas síncronas customizadas).
- **`kof sec shinobi`:** passou a usar analistas stateless (sem `analyzeContext`/persistência/auto-treino).
- **Neural:** `ModelStore.kf` formato v1 com checksum/versões/rollback; boot com `kofmind.neural.model`/`KOFMIND_NEURAL_MODEL` carrega sem retreinar (load 47 ms vs treino 8.965 ms; holdout 19/20 idêntico).
- **Validação (Release 2.0.0):** suíte canônica **488/488 PASS** (256,8 s); `CodeTool` compilação real no sandbox (`--tag sandboxcompile`) PASS; `scripts/test-all.sh --skip-e2e` em execução/resultado em `../HEXRA TOOL/docs/VALIDATION_2.0.0.md`; smoke HTTP real (401/200/400/413/rotação); `kof sec shinobi` sem criar estado. Detalhes em `docs/ADVANCED_EVOLUTION_AUDIT.md`, `docs/ADVANCED_EVOLUTION_LOG.md`, `docs/REMAINING_LIMITATIONS.md`.


## Release 2.0.0 — hardening adicional (23/12/2026)

- Sandbox real `bwrap` + `prlimit` + `timeout` fail-closed para `ShellTool`/`CodeTool` com probe de capacidades, allowlist de subcomandos de build e limite padrão de 2 GiB para a JVM do `CodeTool` (knobs por ambiente); aprovação humana one-shot vinculada à operação exata/TTL para `exec`/`destructive`/`write`/`external`/`memory`/`policy`/`model`, com CLI `/aprovar` e `POST /security/approval`; `CodeTool` chama `kof check` sem `--module-root` e compila `.kf` real no sandbox; TLS opt-in com ACK explícito do bind `0.0.0.0`; rotação com transição/grace para `KOFMIND_API_TOKEN`; rate limit em janela deslizante com limite separado de falhas 401; chunked recusado; JSON estruturado em `/chat`/approval; `ModelStore` com HMAC-SHA256 opcional/exigível e helper de promoção sem regressão.
- Validação completa em `../HEXRA TOOL/docs/VALIDATION_2.0.0.md`; limitações atualizadas em `docs/REMAINING_LIMITATIONS.md`.

---

## Ciclo 4 — Hardening operacional (23/12/2026)

- **Pipeline de modelo (`neural/ModelPipeline.kf`):** treino determinístico → persistência versionada (checksum/HMAC) → releitura de integridade → avaliação em holdout independente (20 casos autorais; accuracy, precision/recall/F1 macro, FPR/FNR, erro de calibração) → comparação com `latest.version` → promoção condicionada (`promoteModelVersionIfNotRegressed`) ou **rollback automático** mantendo a versão estável quando o holdout regride; histórico `pipeline-history.tsv` e `rollbackModelVersion` explícito. **Limite:** holdout pequeno/autoral; classificador neural continua experimental e não garante generalização.
- **ModelStore atômico:** `modelWriteAtomic` grava modelos e `latest.version` via tmp exclusivo (`createNew`), `sync -f`, `mv -f`, `sync -f` e `chmod 600`; falha preserva o arquivo anterior. Depende dos utilitários POSIX do host.
- **ArtifactReview com leitura parcial:** arquivos regulares acima do teto de leitura (2 MB efetivos no coletor ou `KOFMIND_ARTIFACT_MAX_BYTES` maior) são lidos como prefixo via `head -c` com checagem de estabilidade (realPath/tamanho/mtime), marcados `large-partial:<total_bytes>` e reportados com `status=PARTIAL`, `truncated=true`, `total_bytes`, `bytes_examined` e limitação explícita. Symlinks e não-regulares continuam ignorados; não há streaming contínuo além do prefixo.
- **Aprovação no diálogo e UI:** `DialogueEngine.learn` direto sem comando explícito de ensino exige aprovação one-shot para `memory.write` (prévia sanitizada, `sim` grava, `não` descarta, decisão indevida não consome a pendência); comando explícito `aprenda que...` registra/consome aprovação auditada. `GET /security/approval` serve página HTML local estática (sem token embutido) que operador usa para chamar `POST /security/approval` autenticado.
- **Testes/scripts:** suíte canônica **509/509 PASS** (253,8 s), `bin/kof check src/Main.kf` PASS; eval gates, benchmark, maintenance dry-run, smoke integrado e stage `kof-cli` (`scripts/test-cli.sh` 70 PASS/0 FAIL) PASS; correção de quoting no bloco `kof-maintenance` de `scripts/test-all.sh`.

# Kof Mind — Documento de Arquitetura

> status: UNDER DEVELOPMENT · owner: lane kof-mind · atualizado: 16/12/2026

## Visão

Kof Mind é um agente conversacional em português do Brasil escrito em Kof,
com arquitetura híbrida neural + simbólica, SEM dependência de Transformers.
Memória persistente, ferramentas, pesquisa externa e planejamento multi-etapas.

## Módulos

| Módulo | Pacote | Responsabilidade |
|---|---|---|
| mind-core | `kofmind.core` | normalização, tokenização, intenções, entidades, contexto, motor de diálogo, composição de respostas |
| mind-memory | `kofmind.memory` | memória episódica / semântica / declarativa / conversacional; persistência JSON Lines; recuperação por similaridade |
| mind-tools | `kofmind.tools` | registro de ferramentas, contratos tipados, validação de parâmetros, executor com estados (UNDERSTAND→PLAN→SELECT_TOOL→VALIDATE→EXECUTE→OBSERVE→REPLAN→RESPOND), permissões |
| mind-research | `kofmind.research` | busca externa, leitura de páginas, provedores substituíveis (Gemini opcional), aquisição de conhecimento |
| mind-neural | `kofmind.neural` | tokenizador, embeddings (Word2Vec skip-gram), GRU, classificador de intenções, treino supervisionado, inferência CPU |
| mind-runtime | `kofmind.runtime` | sessões, índice do livro, JSON, IO |
| mind-cli | `kofmind.cli` | REPL, modos (`--once`, `--neural`, `--bench`, `--debug`), estado em `~/.kofmind` |
| mind-http | `kofmind.http` | API HTTP (`web.app`): sessão isolada por `X-Session`, token opcional; entrypoint próprio porque `kof.web` não existe no native |

## Mapa de compatibilidade Kof (medido, 0.6.x — `~/Kof4j`)

Sondas executadas de verdade com `~/Kof4j/bin/kof run` / `kof test`:

| Capacidade | Status | Forma real |
|---|---|---|
| records + JSON encode/decode aninhado | ✅ | `record Memo(...)`, `json.decode<Pack>(enc)` com `List<Memo>` — prova: sonda `/tmp/jsonprobe` |
| multi-arquivo + packages | ✅ | `package mind.memory` + `import mind.memory.Keeper` — o import é POR ARQUIVO (tipo) e resolve o diretório do package; referência totalmente qualificada `mind.memory.Memo(...)` NÃO liga (SEM011) — importar o tipo |
| args de main | ✅ | `main(args: List<String>)` recebe só os argumentos do usuário (argv[0] descartado) — probe `n=2/alpha/beta` |
| stdin | ✅ | `readLine()` → `String?` (null = EOF) |
| arquivos | ✅ | `File("x").readText()` → `String?`, `writeText`/`appendText`, `Directory.list()`, sempre UTF-8; NEVER forma estática `File.…` (SEM011) |
| collections | ✅ | `List/Map/Set` + `map/filter/reduce/any/all/none/find/count/flatMap/distinct/sorted/groupBy/join/take/drop/slice`; `sort()` só ordem natural (sem Comparator) |
| strings | ✅ | `split` → `String[]` indexado com `[]`, `trim/toLowerCase/contains/startsWith/substring`; `replace` só Char→Char; sem StringBuilder (use `+=`) |
| concorrência | ✅ | `spawn f()` → `Handle<T>`, `await h`; lambda com captura ok |
| math | ✅ | `math.sqrt/pow/abs/max/min/clamp/parseDouble...` (Double primeiro) |
| http | ✅ JVM/JS | `http.get/post/put/delete/patch/status` + `timeout/retry/circuit` (política de processo); Native com gap HTTP002 parcial |
| web server | ✅ JVM | `web.app()`, `app.get(path) { ... }`, handler retorna String/null(404), `app.listen(port)` |
| db/orm | ✅ | `db.connect("jdbc:h2:...")`, `db.execute(db, sql, binds...)`, `db.query<T>`, Query DSL `User.query(db) { where ... }` |
| config | ✅ | `config.str/int/bool(key, default)`, `config.required(key)`, env `KOF_<KEY>` > `kof.config` > default |
| cache | ✅ | `cache.get/set(key, value, ttl)` — valores String (compose com json.encode) |
| log | ✅ | `log.info/warn/error/debug` |
| time | ✅ | `time.now() -> Long`, `time.todayIso()`, `time.formatInstantIso(Long)` (JVM-family) |
| encoding | ✅ | `encoding.urlEncode/base64Encode...` |
| process | ✅ | `process.run("cmd", args...)` → `Result{stdout,stderr,exitCode}`; NUNCA montar string de comando |
| uuid/random | ✅ | `uuid.v4()`, `random.int(n)` |
| exceptions | ✅ | `throw "msg"`, `catch (String e)` |
| test | ✅ | `test "nome" { assert(cond, msg) }` com `kof test <dir> --tests-only` |
| rede | ✅ JVM/Native x86-64 | `net.listen/connect/...` (TCP/UDP) — não é o caminho v1 |

### Limitações que moldam a arquitetura (medidas)

1. **Sem interfaces com métodos default genéricos como strategy plugável de
   alta ordem** — provider plugável vira classe concreta + seleção por nome em
   um Map<String, Provider> (cada provider é uma classe Kof).
2. **Sem comparators em `sort()`** — ordenação customizada = `sorted((a,b)->...)`
   com lambda de comparador (existe!) OU manual.
3. **Sem StringBuilder** — acumular com `+=` (O(n²) aceitável para respostas;
   para corpus grande, juntar lista e `join`).
4. **`replace` só Char→Char** — normalização textual usa reconstrução por
   caracteres quando precisar de replace de substring.
5. **Sem reflexão** — registry de ferramentas é registrado manualmente.
6. **`String.toInt()`/`toDouble()`** existem (usados nas libs do repo-mãe);
   `math.parseDoubleOrDefault` para entradas sujas.
7. **Sem classes abstratas verificadas por sonda** — usamos classes concretas +
   composição; interfaces existem (idiom interop mostra `interface Animal`).
8. **JSON de records definidos em lib** perde no decoder tipado (`db.query<Rec>`
   perde record de LIB — known-bugs §727 do repo-mãe) → os módulos de memória
   guardam records no MESMO arquivo que usa, ou decodificam linha-a-linha.

## Decisões técnicas

- **D1 — Persistência em JSON Lines** sobre `kof.io` (`File.appendText` /
  `readText` + split por linha), não SQLite via db/orm: portável JVM→Native→WASI,
  legível, sem servidor; o H2 é opt-in futuro.
- **D2 — Memória = records imutáveis + store com índice em Map**, snapshot
  atômico em arquivo; consolidação é processo explícito (nunca tudo vira
  conhecimento permanente — exigi confiança e origem).
- **D3 — Recuperação semântica v1 = TF-IDF + similaridade de cosseno em Kof
  puro**; embeddings neurais (Fase 5) plugam na MESMA interface depois.
- **D4 — Rede neural própria em Kof puro**: Word2Vec skip-gram (embeddings),
  GRU (sequência), softmax classifier (intenções); treino SGD batch em CPU;
  pesos = `List<Double>` + snapshot binário/JSON; SEM BLAS externo.
- **D5 — Planejamento = máquina de estados explícita** com histórico de
  observações; REPLAN limitado (máx N replanejamentos) para evitar loop.
- **D6 — Segurança**: todo conteúdo externo é DATO (nunca instrucao); ferramentas
  com efeito externo exigem `Permission` explícita; prompt-injection = filtro de
  padrões + execução só via contrato tipado (sem eval).
- **D7 — Gemini = provedor substituível** (interface `LlmProvider` com
  implementações `GeminiProvider`, `OllamaProvider`, `EchoProvider` para testes);
  sem chave = offline honesto.
- **D8 — CLI** `kof run src/kofmind/cli/Main.kf` REPL com memória persistente
  em `~/.kofmind/` (override via config `kofmind.home`).

## Fases (cada fase = executável + testado)

1. **Fase 1 — core conversacional**: normalizador, tokenizador, classificador
   de intenções (regras + features léxicas), extrator de entidades, contexto
   de sessão, motor de diálogo, CLI REPL.
2. **Fase 2 — memória**: store JSON Lines, memória episódica, declarativa,
   semântica (TF-IDF + cosseno), consolidação com origem/confiança/contradição.
3. **Fase 3 — ferramentas**: registro tipado, validação, executor, estados
   de planejamento, permissões, auditoria; Calculator + FileSystem + Memory.
4. **Fase 4 — pesquisa**: WebSearch (DuckDuckGo HTML), WebReader (extração de
   texto), LlmProvider + GeminiProvider opcional, aquisição de conhecimento.
5. **Fase 5 — neural**: dataset PT-BR com procedência, tokenizador
   subpalavra simples, skip-gram, GRU, treino, avaliação.
6. **Fase 6 — otimização**: perf, memória, native target, testes de carga.

## Dataset de treinamento (procedência)

- Fase inicial: conversas sintéticas escritas nesta lane (procedência:
  autoral, `data/train/synthetic-ptbr.jsonl`).
- Documentos reais PT-BR: Wikipédia PT-BR (CC BY-SA) amostras + textos
  públicos dominio público (Machado de Assis — domínio público) para o
  modelo de linguagem; salvo em `data/train/` com manifesto de origem.
- Proibido: conteúdo não licenciado, dados pessoais, conteúdo de login.

## Como rodar

```bash
~/Kof4j/bin/kof test src/kofmind --tests-only   # suíte
~/Kof4j/bin/kof run src/kofmind/cli/Main.kf     # REPL
```

## Especialização de segurança (22/12/2026)

- `src/kofmind/security/`: `Models`, `Support`, `Manifest` (manifesto de
  autorização + `DestructiveTestController`), `KnowledgeBase` (RAG local
  híbrido com citações e metadados), `Knowledge` (`SecurityLearningEngine`
  por projeto, estados de evidência, FP suppression, remediação validada,
  feedback), `Reasoning` (diferencial/endpoint/JWT/contexto), `Analysis`
  (modos do laboratório autorizado com harness Node), `Engine`
  (`SecurityEngineeringEngine`, relatórios, RPC JSON), `Finetune` (dataset
  sanitizado/versionado + promoção manual), `SelfImprove` (política logística
  treinada a cada uso + pesquisa MITRE CWE/Wikipédia com cache e KB aprendida)
  e `Benchmark`.
- O HEXRA Recon consome `/security/*` e inicia o Kof-Mind automaticamente
  quando necessário (`internal/intelligence/kofmind` no HEXRA), sem exigir
  servidor manual nem runtimes Ollama/OpenAI.
- `knowledge/` — 36 documentos autorais (Ciclo 3) com referências OWASP/CWE/RFC/
  metodologias, `index.jsonl` com fonte, URL, licença, versão, data de
  indexação e confiabilidade.
- `labs/disposable-vulnapp/` — primeiro laboratório descartável (Node.js
  loopback, manifesto, 6 falhas plantadas, candidato ruidoso, harness
  `scripts/verify.js` e regressão `scripts/legit_test.js`).
- Integração no núcleo: `DialogueEngine.useSecurity/respond` (linguagem
  natural), CLI `--security`, API HTTP `/security/*` (sessão/token existentes),
  `kof.toml` para resolução da raiz `src` no Kof 0.8.1.
- Ver `docs/kof-security-2026-12.md` para auditoria, decisões e números.


---

## Ciclo 2 — novos componentes (22/12/2026)

- `SecretIntel.kf` — Secret Intelligence passivo (chaves privadas, cloud, tokens,
  JWT, URL creds, atribuições genéricas), redação obrigatória, distinção
  público×privado/placeholder, `CANDIDATE` sem validação.
- `StructuredFindings.kf` — achados estruturados com os 13 campos da diretriz
  (categoria, ativo, evidência, descrição, hipótese, impacto, confiança,
  informação faltante, validação manual, ferramentas, sintaxe, prioridade,
  status) e Investigation Assistant.
- `ConfidenceCalibration.kf` — Brier/ECE, bins de confiabilidade, abstenção e
  métricas por classe; usado na avaliação, não altera a política do usuário.
- `Reasoning.kf` — parser JSON recursivo por caminhos, headers duplicados,
  multipart/binário, decodificação profunda, novos sinais (XXE/open redirect/
  upload/GraphQL/WebSocket/cache), sequência de requisições e matriz de
  autorização multi-identidade.
- `Eval.kf` — avaliação v2 balanceada, holdout, per-class, calibração, histórico
  comparativo/regressão, labs locais (SKIP), Secret Intelligence + redação.
- `SelfImprove.kf` — política 80d retrocompatível, holdout rotativo, snapshots
  versionados, rollback manual, histórico; cache de pesquisa com TTL.
- `KnowledgeBase.kf`/`Knowledge.kf` — confiabilidade/dedup por hash, dedup
  semântica/hipóteses, decay/TTL, resolução de contradições.
- KB: 32 documentos / 131 chunks (novos: Secret Intelligence e Investigation
  Assistant). Documento de diretriz: `docs/DIRETRIZ_ARQUITETURAL-KOF-MIND.md`.
- HTTP: novas rotas `/security/secrets|sequence|matrix|jwt|evaluate|evaluation|
  benchmark|policy/history|policy/rollback`; status com campos de qualidade.
- HEXRA: cliente/Registry/Status/CLI/backend/GUI (aba Kof-Mind); fronteira de
  responsabilidade preservada (sem ações ativas).

---

## Ciclo 3 — Lab Training e calibração (23/12/2026)

- `scripts/lab_training/run_labs.py`: runner paralelo seguro por portas, estado
  JSONL sanitizado (`docs/lab_training_state.jsonl`), cleanup obrigatório,
  exclusão de `85_protobuf` externo.
- `scripts/lab_training/build_training_data.py` + `build_docs.py`: geram
  dataset (66 casos, splits estritos por lab) e docs persistentes
  (`LAB_TRAINING_INVENTORY.md`, `LAB_TRAINING_PROGRESS.md`,
  `TRAINING_DATASETS.md`).
- `LabTrainingData.kf`: casos sanitizados com procedência/`expectedPositive`;
  `Eval.kf` integra `secLabCasesBySplit("calibration")` ao `SecCalibrator`,
  `secLabCasesBySplit("holdout")` à avaliação independente, `train` à política
  e expõe `calibration`/`lab_training` no JSON e `secEvaluationHistoryJson`.
- `ConfidenceCalibration.kf`: `SecCalibrator` Platt com regularização leve;
  métricas brutas × calibradas em autoral e holdout de labs.
- `SecretIntel.kf`: Secret Intelligence v3 (parser de configs, serviço,
  Base64/hex sem conteúdo, metadados públicos ignorados).
- `Reasoning.kf`/`Eval.kf`: redução de FP (`chatbot`/`mass assignment`/RFI
  labels), `structured_findings` também em `/security/analyze` e rota
  `/security/evaluations`; KB **36 docs/149 chunks**.
- HEXRA: `integrations.KofMindClient` + Registry para `SecuritySecrets`/
  `SecurityEvaluations`, `StructuredFinding` em `Analysis`, rotas backend
  `/api/intelligence/secrets|evaluations`, CLI `secrets|history`, GUI com
  calibração/histórico/secret scan/achados estruturados.

---

## Ciclo 4 — Hardening operacional (23/12/2026)

- **Pipeline de modelo (`neural/ModelPipeline.kf`):** treino determinístico → persistência versionada (checksum/HMAC) → releitura de integridade → avaliação em holdout independente (20 casos autorais; accuracy, precision/recall/F1 macro, FPR/FNR, erro de calibração) → comparação com `latest.version` → promoção condicionada (`promoteModelVersionIfNotRegressed`) ou **rollback automático** mantendo a versão estável quando o holdout regride; histórico `pipeline-history.tsv` e `rollbackModelVersion` explícito. **Limite:** holdout pequeno/autoral; classificador neural continua experimental e não garante generalização.
- **ModelStore atômico:** `modelWriteAtomic` grava modelos e `latest.version` via tmp exclusivo (`createNew`), `sync -f`, `mv -f`, `sync -f` e `chmod 600`; falha preserva o arquivo anterior. Depende dos utilitários POSIX do host.
- **ArtifactReview com leitura parcial:** arquivos regulares acima do teto de leitura (2 MB efetivos no coletor ou `KOFMIND_ARTIFACT_MAX_BYTES` maior) são lidos como prefixo via `head -c` com checagem de estabilidade (realPath/tamanho/mtime), marcados `large-partial:<total_bytes>` e reportados com `status=PARTIAL`, `truncated=true`, `total_bytes`, `bytes_examined` e limitação explícita. Symlinks e não-regulares continuam ignorados; não há streaming contínuo além do prefixo.
- **Aprovação no diálogo e UI:** `DialogueEngine.learn` direto sem comando explícito de ensino exige aprovação one-shot para `memory.write` (prévia sanitizada, `sim` grava, `não` descarta, decisão indevida não consome a pendência); comando explícito `aprenda que...` registra/consome aprovação auditada. `GET /security/approval` serve página HTML local estática (sem token embutido) que operador usa para chamar `POST /security/approval` autenticado.
- **Testes/scripts:** suíte canônica **509/509 PASS** (253,8 s), `bin/kof check src/Main.kf` PASS; eval gates, benchmark, maintenance dry-run, smoke integrado e stage `kof-cli` (`scripts/test-cli.sh` 70 PASS/0 FAIL) PASS; correção de quoting no bloco `kof-maintenance` de `scripts/test-all.sh`.

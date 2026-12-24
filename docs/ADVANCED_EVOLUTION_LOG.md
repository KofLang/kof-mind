# Log de Evolução Avançada — Kof-Mind (23/12/2026)

**Modo:** edição incremental no working tree (`mgmt` preservado), sem commits. Integração HEXRA também evoluída.

## Fases

- **A — Auditoria:** inspeção de `src/kofmind/http/HttpApi.kf`, `runtime/Json.kf`, `memory/MemoryStore.kf`, `security/Support.kf`, `Manifest.kf`, `ArtifactReview.kf`, `tools/{Runtime,Shell,FileSystem,RepoFs,CodeTool}.kf`, `neural/*`, `core/NeuralBridge.kf`, `cli/Main.kf`, scripts/testes; confirmação de API aberta, ausência de limites, JSON limitado, consolidação incorreta, escrita não atômica, symlinks/manifesto, timeout não aplicado, intérpretes no ShellTool, shinobi stateful, ausência de persistência neural.
- **B — Hardening:** token obrigatório persistido 0600 + `ApiGuard` rate limit + body limits; parser JSON top-level com escapes completos; `secReadFileBounded`/symlinks por componente/manifesto restrito; ShellTool sem intérpretes + timeout GNU; CodeTool cwd/timeout; ToolRuntime `TIMEOUT`; `sec shinobi` stateless.
- **C — Performance:** teste de roundtrip neural (evita retreino no boot com modelo configurado); benchmark de tempo de load/save documentado em `ADVANCED_EVOLUTION_BENCHMARKS.md`; consolidação/leitura limitada reduzem trabalho repetido.
- **D — Inteligência:** consolidação de memória por maior confiança/atualidade; source de modelo versionada; analistas shinobi stateless; JSON mais fiel.
- **E — Integração:** HEXRA `kofmind.Ensure` gera/persiste/injeta token; `Engine.Token`; `inference` propaga token; sondas de saúde com transporte central.
- **F — Testes:** novos testes em `RuntimeTests.kf`, `ShellTests.kf`, `FileSystem.kf`, `ArtifactReviewTest.kf`, `Manifest.kf`, `HttpApi.kf`, `Json.kf`, `MemoryStore.kf`, `ModelStore.kf`; smoke HTTP real; teste Go de auto-start/token.
- **G/H — Documentação/validação:** README atualizado, docs de evolução, benchmark e limitações; suíte canônica reexecutada.

## Arquivos criados/modificados

- **Novo:** `src/kofmind/neural/ModelStore.kf`; `docs/ADVANCED_EVOLUTION_AUDIT.md`, `docs/ADVANCED_EVOLUTION_LOG.md`, `docs/ADVANCED_EVOLUTION_BENCHMARKS.md`, `docs/REMAINING_LIMITATIONS.md`.
- **Modificados:** `src/kofmind/http/HttpApi.kf`, `src/kofmind/runtime/Json.kf`, `src/kofmind/memory/MemoryStore.kf`, `src/kofmind/security/Support.kf`, `src/kofmind/security/Manifest.kf`, `src/kofmind/security/ArtifactReview.kf`, `src/kofmind/security/ArtifactReviewTest.kf`, `src/kofmind/tools/Runtime.kf`, `src/kofmind/tools/Shell.kf`, `src/kofmind/tools/FileSystem.kf`, `src/kofmind/tools/RepoFs.kf`, `src/kofmind/tools/CodeTool.kf`, `src/kofmind/tools/RuntimeTests.kf`, `src/kofmind/tools/ShellTests.kf`, `src/kofmind/neural/Trainer.kf`, `src/kofmind/core/NeuralBridge.kf`, `src/kofmind/cli/Main.kf`, `README.md`, `docs/benchmarks.md` (seção de evolução).
- **Integração HEXRA:** `internal/intelligence/kofmind/manager.go`, `manager_test.go`, `internal/intelligence/inference/inference.go` e arquivos correlatos listados em `../HEXRA TOOL/docs/ADVANCED_EVOLUTION_LOG.md`.

## Evidências operacionais

- Smoke HTTP (porta temporária, `KOFMIND_HOME` temporário): `/security/health` 200; `/health` 200; token file `600`; rota sem token 401; com token 200; chat Unicode 200; mensagem vazia 400; corpo > limite 413; `manifest:/etc/passwd` recusado.
- Testes unitários Kof de JSON/memória/modelo/paths/guard/shell/runtime: PASS na suíte canônica (480 testes; ver `ADVANCED_EVOLUTION_BENCHMARKS.md`/relatório central para rodada final).
- Log bruto: `/tmp/opencode/validation/kof-canon-after*.log`.

## Validação final

- Suíte canônica `bin/kof test`: **480/480 PASS** em 276,4 s (rodada final; `--tag network` 8/8 PASS). Log: `/tmp/opencode/validation/kof-canon-after5.log`.
- `bin/kof sec benchmark --json` (fixture descartável): **ok:true** (detalhes em `/tmp/opencode/validation/kof-benchmark-after.json`).
- Smoke HTTP real: token 600, 401/200, chat Unicode, 400 vazia, 413 >4 MB, manifesto `/etc/passwd` recusado.
- `kof sec shinobi` stateless sem criar/alterar estado em `KOFMIND_HOME` temporário.
- Modelo neural: treino 80 épocas 8.965 ms; save 72 ms; load 47 ms; holdout autoral 19/20 idêntico no treinado e no carregado.
- Nenhum commit criado; working tree preservado.

- **Robustez de pesquisa externa:** `WikipediaPtBrProvider.search` (`src/kofmind/research/Provider.kf`) ganhou retry único quando a resposta vem vazia ou sem JSON de busca válido (não faz retry em resultado JSON válido vazio); `--tag network` 8/8 PASS.

---

## Fase 2.0 — Release hardening (23/12/2026, sem commits)

- **Sandbox real:** novo `tools/Sandbox.kf` (bwrap sem rede/`/etc`/tmp privado/workspace confinado + prlimit mem/cpu/nproc/nofile/fsize/core + timeout, fail-closed); `ShellTool`/`CodeTool` usam `runSandboxed`; `runSandboxedMemory` adiciona limite de address-space (CodeTool usa 8 GiB para a JVM embutida; demais 1 GiB configurável). Testes `ShellTests.kf` de isolamento e `CodeTool.kf` com compilação real `.kf` dentro do sandbox (`--tag sandboxcompile`) PASS.
- **Aprovação humana:** `ToolPolicy.requireApproval` (padrão `true`) para `exec`/`destructive` com `requestApprovalFor`/`approveFirst`/`consumeApproval` one-shot; testes em `RuntimeTests.kf`.
- **HTTP:** `POST /security/token/rotate` com lock/escrita atômica; rate limit por rota (`routeLimit`/`allowWithRoute`); `JsonValidator` recursivo com limites de bytes/profundidade aplicado a todas as POSTs com corpo; testes em `HttpApi.kf` e `Json.kf` (6/6).
- **Memória:** lease PID/timestamp, recuperação de lock stale, merge multi-processo por ID/versão, `fsync` via `sync -f`; testes de concorrência e lock stale.
- **CodeTool:** corrigido `kof check` (runtime 0.8.1 não aceita `--module-root`; `kof test` mantém a flag) e limite de address-space da JVM.
- **Documentação:** README e `docs/REMAINING_LIMITATIONS.md` atualizados; validação registrada em `../HEXRA TOOL/docs/VALIDATION_2.0.0.md`.
- **Validação:** suíte canônica 488/488 PASS (256,8 s), `scripts/test-cli.sh` 70 PASS/0 FAIL, eval gates/benchmark/smoke integrado PASS, `CodeTool --tag sandboxcompile` PASS; wrapper `test-all.sh --skip-e2e` passou suíte+CLI e atingiu timeout externo de 900 s durante eval (demais etapas executadas individualmente). Logs em `/tmp/opencode/kof-*.log`.
- **Restrições:** nenhum commit/push/tag/release; working tree preservado.

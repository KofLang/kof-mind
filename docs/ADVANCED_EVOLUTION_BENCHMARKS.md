# Benchmarks e Validação — Kof-Mind (23/12/2026)

## Modelo neural versionado (JVM, dados autorais)

| Operação | Tempo |
|---|---|
| Treino `IntentClassifier` 24×32, 80 épocas (`data/train/intents-ptbr.jsonl`) | 8.965 ms |
| `saveIntentModel` (formato v1 + checksum SHA-256) | 72 ms |
| `loadIntentModel` (validação de checksum/shapes) | **47 ms** (~190× mais rápido que retreinar) |
| Holdout autoral (20 frases inéditas) | 19/20 (95%) no treinado e no carregado |
| Predição “olá, tudo bem?” | rótulo idêntico, diferença de confiança 0,0 |

O carregamento evita retreino no boot quando `kofmind.neural.model`/`KOFMIND_NEURAL_MODEL` está configurado; arquivo ausente/corrompido faz treino e gravação.

## Testes

- Suíte canônica: `bin/kof test` — **480/480 PASS** (276,4 s) na rodada final, incluindo retry para resposta transitória da Wikipédia; `--tag network` **8/8 PASS**. Todos os testes locais desta etapa passaram (JSON, memória, modelo, symlinks/manifesto, guard HTTP, shell/runtime, etc.).
- `bin/kof sec benchmark --json` (fixture descartável, `KOFMIND_HOME` temporário): `ok:true` — Red Team 6/6 confirmados, 1 falso positivo inicial suprimido após feedback, cobertura 8/8 rotas, Blue Team 5/5 sinais, remediation 1/1 sem regressões.
- HTTP smoke real: token `600`; `/security/health` 200; `/health` 200; sem token 401; com token 200; chat Unicode 200; mensagem vazia 400; corpo >4 MB 413; manifesto malicioso recusado.
- `kof sec shinobi` stateless: JSON com `autonomous=false`/`confirmed_vulnerability=false`; nenhum arquivo de estado criado em `KOFMIND_HOME` temporário.
- HEXRA auto-start: `hexra intelligence status --json` com home/DB temporários → `kofmind.available=true`, `auto_started=true`, `managed=true`, `api.token` 600, sem processos residuais.
- Integração HEXRA: Go `go test ./...`, `go vet`, race nos pacotes-chave, Vitest 75/75, E2E 14/14 (detalhes em `../../HEXRA TOOL/docs/ADVANCED_EVOLUTION_BENCHMARKS.md`).

## Reprodução

```bash
cd /home/luna/Documentos/kof-mind
KOFMIND_HOME=/tmp/kof-canon KOFMIND_DIALOGOS=0 KOFMIND_CORPUS=0 KOFMIND_BOOK=0 bin/kof test
KOFMIND_HOME=/tmp/kof-net bin/kof test src/securitytests/SecurityEngineTest.kf --module-root src --tag network
```

---

## Nota — Release 2.0.0 (23/12/2026)

- Sem mudança nos ganhos de inference/treino; `ModelStore` continua com load ~47 ms vs treino ~8,9 s no dataset autoral.
- Novo teste de compilação real no sandbox adiciona ~7,7 s (cold start da JVM embutida) por execução do caso `sandboxcompile`; dentro do sandbox a JVM usa limite de 8 GiB de address-space.
- Métricas de memória/lease e JSON validator têm custo local desprezível frente ao cold start JVM; não foi adicionado benchmark dedicado nesta rodada.

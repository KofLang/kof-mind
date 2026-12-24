# Kof-Mind Evolution Log

Registro persistente dos ciclos de evolução contínua do Kof-Mind (branch `lab`).
Cada ciclo segue: **inspecionar → testar → identificar deficiência → priorizar →
implementar → validar → benchmark → comparar → preservar/rollback → próximo**.

Data dos ciclos: **22/12/2026**. Nenhuma alteração foi commitada/pushada; o
trabalho local foi preservado. O HEXRA Recon não foi alterado nesta rodada; os
contratos HTTP usados por ele foram preservados (apenas campos extras foram
adicionados em `/security/status`).

---

## 0. Baseline (antes das mudanças)

Comandos executados:

```bash
cd /home/luna/Documentos/kof-mind
export PATH=/home/luna/.local/share/kof/current/bin:$PATH
kof version                                      # kof 0.8.1
export KOFMIND_HOME=/tmp/kofmind-baseline-home KOFMIND_RESEARCH=0
kof run src/Main.kf --security benchmark
kof test src/securitytests/SecurityEngineTest.kf --module-root src
kof run src/Main.kf --security eval              # bateria criada no ciclo 1
```

Estado inicial encontrado:

- 8 testes de segurança PASS; catálogo com **2 falhas ambientais** em
  `ShellTests` (caminho fixo `/home/mel/kof-mind` inexistente neste host):
  `2 failed of 448 tests`.
- `SecurityBenchmark`: PASS (6/6 confirmados, FP 1→1 suprimido, remediação 1/0
  regressão, 5/5 sinais, isolamento 0, auto-treinamento passos=1/exemplos=15/
  acurácia=1.0). Não havia avaliação de raciocínio/KB/calibração.
- `SecurityEvaluation` baseline (conjunto autoral v1, 16 casos de raciocínio,
  20 de KB, 12/12 treino-teste de política, 5 verificações de memória):

| Eixo | Métrica baseline |
|---|---|
| Raciocínio | 9/16 casos exatos; precision `0.8667`, recall `0.6842`, F1 `0.7647`; Brier `0.1700`; ECE `0.3263` |
| Knowledge Base (20 casos) | Recall@3 `1.0000`; MRR `0.9750`; Top1 `0.9500` |
| Aprendizagem — antes (só positivos) | accuracy `0.5000`; precision `0.5000`; recall `1.0000`; F1 `0.6667`; FPR `1.0000`; FNR `0.0000`; Brier `0.4015` |
| Aprendizagem — depois (com FP/feedback) | accuracy `0.9167`; precision `1.0000`; recall `0.8333`; F1 `0.9091`; FPR `0.0000`; FNR `0.1667`; Brier `0.0863` |
| Memória/isolamento | 5/5 |

Deficiências reais observadas nos cenários:

1. **Raciocínio**: `secAnalyzeHttpExchange` não detectava SQLi, NoSQLi, XSS,
   path traversal, SSTI, SSRF por parâmetro, smuggling TE/CL nem CSRF; o
   diferencial era raso (status/corpo genéricos), sem diff de chaves JSON,
   cache/smuggling, alternativas benignas e sem autorrevisão; JWT limitado
   (`exp/nbf/alg/iss/aud` não avaliados); contexto passivo usava apenas
   contagens de palavras-chave e não detectava contradições (mesmo endpoint
   200 e 401) nem endpoint único.
2. **Knowledge Base**: busca lexical era fração simples de tokens presentes,
   sem IDF, frequência, seção/metadados ou path; consultas com tokens raros e
   ambíguos perdiam Top-1 (ex.: "OWASP Top 10 web").
3. **Aprendizagem**: a política treinava em todos os exemplos, sem holdout,
   sem Brier/log-loss/ECE, sem histórico versionado e sem rollback por
   regressão de calibração; a acurácia 1.0 em treino podia esconder overfit.
4. **Memória**: `rememberObservation` não deduplicava observações idênticas
   em execuções repetidas (inflava conhecimento sem ganho).
5. **Conhecimento**: 21 documentos/90 chunks não cobriam tópicos pedidos como
   request smuggling/cache poisoning, XXE/SSTI/NoSQLi, OAuth/OIDC/WebSocket,
   race/business logic, containers/K8s/AD, detection/forensics, malware/RE,
   autenticação/sessão/acesso e Linux/TLS.
6. **CLI**: apenas `kof run src/Main.kf --security ...`; sem comandos curtos,
   sem wrapper, sem instalação local/PATH, sem autocomplete, sem modo JSON
   simplificado, sem tempo de execução e sem testes de integração da CLI.
7. **Testes**: 2 falhas ambientais em `ShellTests` impediam catálogo 100% verde.

---

## 1. Ciclo P0 — Catálogo de testes 100% verde

**Problema:** `ShellTests.kf` usava `/home/mel/kof-mind` fixo; `ls src` e o
teste de ambiente falhavam em qualquer outro host, mascarando regressões.

**Alteração:** `shellTestRoot()` em `src/kofmind/tools/ShellTests.kf` resolve
`KOFMIND_TEST_ROOT` → `PWD` (se `src/kofmind` existir) → `/home/mel/kof-mind`
(se existir) → `.`. O teste de ambiente compara com o mesmo root dinâmico.

**Resultado:** `ShellTests` 8/8 PASS; antes `2 failed of 448`, depois
`0 failed of 448` (e 450 testes após novos testes dos ciclos seguintes).

---

## 2. Ciclo P1 — Reasoning Engine (fatos, hipóteses, correlação e autorrevisão)

### Deficiências priorizadas

- Regras por palavra-chave sem extração estrutural de requisição/JSON/params.
- Sem detecção de classes técnicas presentes no escopo pedido.
- Sem explicação de confiança, alternativas ou revisão crítica.
- Sem detecção de contradição em contexto passivo.
- Diferencial sem distinguir endpoint distinto × mesmo endpoint e sem
  priorizar testes por ganho de informação.

### Implementação (`src/kofmind/security/Reasoning.kf`)

- Helpers estruturais: `secRDecode` (URL decode), `secRJsonKeys` (varredura
  de chaves JSON), `secRJsonNumber` (exp/nbf), `secRHeaderAll` (múltiplos
  Set-Cookie), `secRRequestHead`, `secRQueryKeys`, `secRPathHasIdentifier`,
  classificação de chaves de objeto/sensíveis/URL/arquivo e detecção de
  payloads (`sql_injection`, `nosql_injection`, `xss`, `path_traversal`,
  `ssti`, `command_injection`).
- **Diferencial**: status 2xx×401/403/404/5xx, diff de chaves JSON
  (adicionadas/removidas) e campos sensíveis, palavras sensíveis, erros/stack
  trace, content-type, múltiplos cookies/atributos, CORS wildcard/null/reflexivo
  + credenciais, cache divergente, TE+CL, redirect absoluto, WWW-Authenticate;
  recomendação explícita de alternativa benigna; testes priorizados.
- **Endpoint/HTTP exchange**: BOLA/IDOR por parâmetro/objeto/segmento numérico
  (sem falso positivo em `/api/users`), SSRF/redirect por parâmetro/URL,
  LFI/traversal, SQLi/NoSQLi, XSS refletido, SSTI, command injection, mass
  assignment (campos privilegiados), CSRF (mutável+cookie sem token/Origin),
  sessão/cookies, CORS, headers de endurecimento, info disclosure, smuggling
  TE/CL e **correlação com JWT do Authorization** (sem expor token).
- **JWT**: `alg` ausente/none/HS256, assinatura vazia, `exp` ausente/expirado/
  longo, `nbf` futuro, claims de papel/permissões, claims sensíveis, `iss/aud`.
- **Contexto passivo**: extração real de endpoints únicos (`METHOD /path`),
  status por endpoint, detecção de **contradição aparente** (mesmo endpoint
  2xx e 4xx no mesmo contexto), sinais correlacionados, temas injection/XSS/
  traversal/SSRF/JWT/CORS/segredos/auth, testes priorizados (contradição > BOLA >
  sessão/SSRF/...), fallback de citações.
- **Confiança explicável**: `secRConfidence(base, strong, medium, weak)` soma
  sinais convergentes (piso prático ~0.62 em hipótese investigável; teto 0.93;
  nunca `CONFIRMED`). Resumo informa contagem de sinais fortes/moderados/fracos.
- **Autorrevisão**: `secRReviewText` adicionado a todo relatório: status,
  confiança, contagem de hipóteses/testes/fontes, alerta de hipótese sem teste
  ou fonte, contradição detectada, exigência de validação e alternativas.
- `SecurityReasoningResult` e JSON HTTP mantidos (mesmos campos).

### Antes × depois (mesma bateria de 16 casos)

| Métrica | Antes | Depois |
|---|---:|---:|
| Casos exatos | 9/16 | **16/16** |
| Precision | 0.8667 | **1.0000** |
| Recall | 0.6842 | **1.0000** |
| F1 | 0.7647 | **1.0000** |
| Brier (risco) | 0.1700 | **0.0513** |
| ECE | 0.3263 | **0.2156** |
| TP / FP / FN | 13 / 2 / 6 | **19 / 0 / 0** |

Casos que passaram a ser detectados: SQLi, XSS, path traversal, SSRF,
smuggling TE/CL e contradição em contexto passivo. Casos benignos (diferencial
idêntico e contexto vazio) permanecem sem rótulos (sem FP).

**Limitação:** conjunto autoral pequeno (16 casos, 14 com risco esperado e 2
benignos); F1=1.0 mede aderência ao gabarito, não generalização ampla. Próximo
passo: ampliar com casos benignos e dados de labs adicionais (Juice Shop etc.)
mantendo conjunto de avaliação separado.

---

## 3. Ciclo P1 — Knowledge Base e fontes

### Deficiências

- Score lexical simples (`hits/tokens`) sem IDF/length/section/path.
- Cobertura de domínios pedidos incompleta (21 docs / 90 chunks).
- Mapeamento de tópicos de pesquisa restrito a poucos CWE.

### Implementação

- `KnowledgeBase.kf`:
  - `weightedLexical(query, text, section)`: IDF por chunk, frequência
    saturada (`1 + min(0.6, (occ-1)*0.15)`), bônus de seção (+0.35) e área de
    título (+0.20), combinando cobertura de termos (`0.55`) e peso (`0.45`);
  - score híbrido `0.62*lex + 0.30*sem` + bônus de seção/título/frase +
    bônus por correspondência de token no path/domínio (`0.07 * até 3`),
    mantendo fallback `oldLex` mínimo;
  - mantém filtro por domínio, threshold, top-k determinístico, citações e
    KB aprendida (`loadLearned`/`addLearnedNote`).
- **9 novos documentos autorais citados** (`knowledge/`): total **30 docs /
  120 chunks** (antes 21/90), nos domínios existentes:
  `web-smuggling-cache`, `web-xxe-ssti-nosqli`, `api-oauth-websocket`,
  `api-race-business`, `cloud-container-k8s`, `methodology-detection-forensics`,
  `vuln-malware-re`, `web-auth-session-access`, `cloud-linux-network-tls`.
  Metadados de fonte/URL/licença/versão/confiabilidade preenchidos.
- `SelfImprove.kf`: mapeamento expandido `secTopicFromText`/`secCweForTopic`
  para smuggling (444), cache (524), XXE (611), SSTI (1336), NoSQL (943),
  OAuth/OIDC/AD (287), WebSocket (346), race (362), deserialization (502),
  containers/K8s/Linux (250), malware (506), redirect (601), business logic
  (840), TLS (295), etc. Pesquisa continua enviando apenas tópico canônico,
  nunca texto do alvo, com cache e sanitização.
- `Eval.kf`: casos de KB ampliados de 20 → **30** consultas com documento
  esperado (incluindo os 9 novos docs).

### Antes × depois

| Métrica | Antes (20 casos) | Depois (30 casos) |
|---|---:|---:|
| Recall@3 | 1.0000 | **1.0000** |
| MRR | 0.9750 | **1.0000** |
| Top1 | 0.9500 | **1.0000** |
| Docs / chunks | 21 / 90 | **30 / 120** |

O caso que falhava no Top1 ("OWASP Top 10 web") passou a acertar
`web-owasp-top10`; consultas novas (smuggling/cache/XXE/SSTI/OAuth/WebSocket/
race/K8s/detection/malware) ficaram Top1. A busca aprende com feedback do
projeto via `Engine.searchRelevant` (`feedbackWeight("kb:"+domínio)`), que
permanece aplicado após a nova pontuação.

**Limitação:** o conjunto de 30 consultas ainda é pequeno e derivado dos
documentos; ampliar com perguntas reais de campanhas e avaliar Recall@k com
fontes externas.

---

## 4. Ciclo P1 — Aprendizagem com validação, calibração e rollback

### Deficiências

- `SecurityPolicyModel.trainPass` treinava em 100% dos exemplos, sem holdout.
- Só acurácia era registrada; sem Brier, precision/recall, histórico ou
  rollback por piora de calibração.
- Sem separação explícita entre ajuste de política, memória, RAG e pesquisa.
- Observações duplicadas inflavam a memória.

### Implementação

- `SecurityPolicyModel` (`SelfImprove.kf`):
  - split estratificado determinístico (holdout = a cada 3º exemplo de cada
    classe; fallback treino em todos se não houver treino), treino SGD no split
    de treino, **medição holdout** (accuracy/Brier/precision/recall) e depois
    **refit de produção** em todos os exemplos;
  - gate de regressão: se a acurácia de produção cair ou Brier piorar >0.002
    com mesma acurácia, restaura pesos/bias anteriores e incrementa
    `rollbacks`;
  - métricas persistidas no `state|...` (compatível com arquivo antigo de 9
    campos): `brier`, `evalAccuracy`, `evalBrier`, `evalCount`, `rollbacks`;
  - histórico versionado append-only em
    `<home>/security/model/history.jsonl` (version, at, examples, accuracy,
    brier, eval_accuracy, eval_brier, eval_count, rollback).
- `SecuritySelfImproveResult` ganhou `brier`, `evalAccuracy`, `evalCount`;
  `usage.jsonl` e `/security/status`/`policy` expõem os novos números.
- `SecurityEngineStatus`/JSON ganhou `policy_brier`, `eval_accuracy`,
  `eval_count`, `rollbacks` (campos extras retrocompatíveis).
- `SecurityLearningEngine.rememberObservation`: deduplicação exata por
  `(kind, target, summary)` — reduz memória repetida; benchmark knowledge
  count passou de 47 → **38** sem perda de achados/FP.
- `SecurityBenchmark` ampliado: executa `secRunEvaluation` no home descartável
  e exige/gate: raciocínio F1≥0.85, KB Top1/Recall@3≥0.85, aprendizagem
  F1_after>F1_before, Brier_after<Brier_before, FPR_after≤FPR_before e memória
  checks completos. Relatório inclui bloco `- Avaliacao: ...`.
- Novo `Eval.kf` com teste `security evaluation quality gates`; novo teste em
  `SelfImprove.kf` cobre holdout, histórico, rollback (taxa negativa
  degenerada força restauração) e persistência das métricas.

### Antes × depois (política em conjunto de teste separado)

A avaliação de aprendizagem treina uma política com 6 positivos + 6 negativos
(exemplos distintos do conjunto de teste com 6 positivos + 6 negativos) e mede
no conjunto de teste separado.

| Métrica | Antes (só positivos) | Depois (com FP/feedback) | Baseline antigo (depois) |
|---|---:|---:|---:|
| Accuracy | 0.5000 | **0.9167** | 0.9167 |
| Precision | 0.5000 | **1.0000** | 1.0000 |
| Recall | 1.0000 | **0.8333** | 0.8333 |
| F1 | 0.6667 | **0.9091** | 0.9091 |
| FPR | 1.0000 | **0.0000** | 0.0000 |
| FNR | 0.0000 | **0.1667** | 0.1667 |
| Brier | 0.4304 | **0.0797** | 0.0863 |

- O ganho principal permanece: feedback/falsos positivos elevam F1
  `0.6667→0.9091`, derrubam FPR `1.0→0.0` e Brier `0.4304→0.0797`.
- O Brier "depois" melhorou `0.0863→0.0797`; o Brier "antes" ficou
  `0.4304` (vs `0.4015` baseline) porque o novo treino aplica split holdout
  honesto antes do refit — trade-off documentado, sem regressão no resultado
  final.
- Rollback testado com atualização degenerada (`lr=-40`) e registrado em
  `rollbacks`/histórico; persistência recarrega mesmos pesos/métricas.

**Limitação:** features hash de 48 dimensões têm colisões; o teste externo
ainda tem 1 FN (cookie legítimo com atributos) e o conjunto é pequeno. Próximo
passo: features mais estáveis/interpretáveis e mais exemplos por classe.

---

## 5. Ciclo P3 — CLI simplificada e distribuição

### Implementação

- `bin/kof`: wrapper Bash com:
  - resolução de runtime original (não recursivo), repo via symlink/`KOF_MIND_DIR`;
  - comandos novos: `kof sec ...`, `kof ask`, `kof analyze`, `kof diff`,
    `kof jwt`, `kof learn`, `kof train`, `kof research`, `kof policy`,
    `kof bench`, `kof eval`, `kof report [technical|executive]`,
    `kof lab ...`, `kof test`, `kof sec help`/`kof help`;
  - opção `--json` em todos os comandos com saída estruturada; opção
    `--project` e/ou projeto posicional;
  - tempo real (`Tempo: X.XXs`) no modo humano; ausência de tempo no JSON;
  - códigos de saída normalizados (0/1/2), detecção de `ERRO:`/`"ok":false`;
  - pass-through integral de comandos do runtime e `kof --runtime ...`;
  - `kof test` sem args roda a suíte de segurança; `kof test <arquivo>` continua
    runtime test; `kof bench` sem args roda SecurityBenchmark.
- `src/kofmind/cli/Main.kf`: novo `runSecCli` (apresentação apenas, chama os
  mesmos métodos do `SecurityEngineeringEngine`), flag `--sec`, saída humana
  concisa (projeto, KB, política, resumo, contagens, achados/hipóteses) e ajuda
  contextual; `--security` antigo intacto.
- Saída JSON adicionada para status, política, treino, pesquisa, contexto/ask,
  modos, diferencial, JWT, relatórios, benchmark, avaliação e fallback.
- `scripts/install-cli.sh`: symlink em `~/.local/bin/kof` e autocomplete em
  `~/.local/share/bash-completion/completions/kof` (sem tocar no runtime Kof).
  Instalação validada: `bash -lc 'which kof; kof version'` →
  `/home/luna/.local/bin/kof`, `kof 0.8.1`.
- `scripts/kof-completion.bash`: autocomplete de comandos, subcomandos
  `sec`/`lab`/`report`, flags `--json`/`--project` e `--provider`.
- `scripts/test-cli.sh`: 39 verificações de integração com lab descartável e
  `KOFMIND_HOME` temporário — **39 PASS, 0 FAIL**, cobrindo todos os aliases,
  JSON, erros/exit codes, comandos antigos (`--security`), `--runtime` e
  pass-through de runtime.

### Resultado

- Comando único curto funcionando de verdade: `kof sec red`, `kof ask "..."`,
  `kof diff a b`, `kof eval --json`, etc.
- CLI antiga preservada: `kof run src/Main.kf --security ...` e linguagem
  natural (`--once`) continuam iguais.
- Tempo de execução indicado (cold start do runtime Kof ~5–8 s por comando,
  medido e exibido; JSON sem ruído).

---

## 6. Estado final consolidado (verificado em 22/12/2026)

| Verificação | Resultado |
|---|---|
| Catálogo Kof completo (`kof test ... --module-root src`) | **450 testes, 0 failed** (inclui 8 segurança + 2 Eval/SelfImprove; `ShellTests` corrigido) |
| `SecurityBenchmark` | **PASS** — 6/6, FP 1→1, remediação 1/0, blue 3/5, isolamento 0, conhecimento 38, auto-treino passos=1/exemplos=15/acurácia=1.0/brier=0.0062/aval=1.0(n=4), memória 5/5 |
| Avaliação de raciocínio | 16/16 exatos; P=1.0 R=1.0 F1=1.0; Brier=0.0513; ECE=0.2156 |
| Avaliação Knowledge Base | 30 casos; Recall@3=1.0; MRR=1.0; Top1=1.0; 30 docs/120 chunks |
| Avaliação aprendizagem | antes F1=0.6667/FPR=1.0/Brier=0.4304 → depois F1=0.9091/FPR=0.0/Brier=0.0797 |
| Memória/isolamento | 5/5 |
| CLI simplificada (`scripts/test-cli.sh`) | **39 PASS, 0 FAIL** |
| Runtime Kof | 0.8.1 preservado (`kof version`, `kof build --help`, pass-through) |
| HEXRA Recon | não modificado; contratos `/security/*` preservados (campos extras em status) |

### Arquivos alterados/adicionados nesta evolução

- Segurança/raciocínio: `src/kofmind/security/Reasoning.kf`,
  `KnowledgeBase.kf`, `Knowledge.kf`, `SelfImprove.kf`, `Engine.kf`,
  `Benchmark.kf`, **novo** `Eval.kf`.
- KB: `knowledge/index.jsonl` + 9 novos documentos em `knowledge/`.
- CLI: **novo** `bin/kof`, **novos** `scripts/install-cli.sh`,
  `scripts/test-cli.sh`, `scripts/kof-completion.bash`,
  `src/kofmind/cli/Main.kf`.
- Testes: `src/kofmind/tools/ShellTests.kf` (path dinâmico);
  `src/securitytests/SecurityEngineTest.kf` (inalterado nos casos existentes).
- Documentação: `docs/EVOLUTION_LOG.md` (este), `docs/CLI_REFERENCE.md`,
  `README.md`, `STATUS.md`, `docs/architecture.md`,
  `docs/kof-security-2026-12.md`.
- `docs/kof-security-2026-12.md`/métricas: atualizar conhecimento 47→38
  (dedup), KB 21/90→30/120, testes 448→450 e nota de auto-treinamento com
  Brier/holdout/rollback.

---

## 7. Próximas prioridades (não bloqueantes)

- **P1** Ampliar o gabarito de avaliação com casos benignos balanceados e
  dados de labs reais (Juice Shop/DVWA/WebGoat/crAPI locais) para medir
  generalização e ECE com distribuição menos enviesada.
- **P1** Evoluir o parser de requisição/JSON (decodificação, arrays, JSON
  aninhado, headers duplicados) e reduzir regras muito específicas.
- **P1** Aprendizagem: features mais interpretáveis (n-gramas/token buckets
  com menos colisão), mais exemplos por classe e avaliação holdout rotativa;
  investigar o FN restante no conjunto de teste.
- **P2** Mais laboratórios descartáveis (GraphQL, JWT, upload, race) e
  integração dos novos docs com casos práticos.
- **P2** Integrar/avaliar módulos genéricos existentes (`Calibration`,
  `ContradictionAnalyzer`, `KnowledgeEvolutionEngine`) na Security sem
  duplicar regras nem misturar memória de projeto.
- **P3** Reduzir tempo de cold start do CLI (avaliar `kof deploy`/jar ou cache
  de compilação do runtime) mantendo Kof 0.8.1 e distribuição.
- **P3** Expandir autocomplete (projetos dinâmicos, tópicos) e opção de saída
  `--quiet` para scripts.

---

## 8. Ciclo 2 (22/12/2026) — Diretriz arquitetural, avaliação balanceada, Reasoning v2, Secret Intelligence e integração HEXRA

### 8.1 Diretriz arquitetural incorporada

Registrada em `docs/DIRETRIZ_ARQUITETURAL-KOF-MIND.md`: o Kof-Mind **não é
um agente autônomo de pentest**. HEXRA Recon coleta/descobre; Kof-Mind
interpreta, correlaciona, enriquece e recomenda; o pentester decide e valida
manualmente dentro do escopo. Proibido: execução autônoma de payloads/testes,
ferramentas ofensivas em nome do usuário, validação de credenciais, promoção de
hipótese a `CONFIRMED` sem evidência reproduzida, confundir chave pública com
segredo, reproduzir segredos completos. Todo apontamento deve ter id, categoria,
ativo, origem/evidência, descrição técnica, hipótese, impacto, confiança,
informação faltante, validação manual, ferramentas, sintaxe sugerida e
prioridade.

### 8.2 Deficiências priorizadas

- Avaliação pequena e desbalanceada (16 casos, 2 benignos; KB 30/20; política
  com 8/6 exemplos e sem features de contexto/domínio).
- Raciocínio sem parser JSON recursivo por caminhos, headers duplicados,
  multipart/binário, decodificação profunda, sequência multi-requisição,
  matriz de autorização multi-identidade nem calibração/abstenção medidas.
- Sem Secret Intelligence (risco de confundir chave pública com segredo/reação
  a placeholder) e sem achados estruturados com os campos obrigatórios.
- Memória sem deduplicação semântica, deduplicação de hipóteses, TTL/decay ou
  resolução de contradição por FP; política sem snapshots/rollback manual e
  holdout rotativo.
- KB sem bônus de confiabilidade nem dedup por hash de conteúdo; cache de
  pesquisa sem TTL (falha de rede bloqueava nova tentativa para sempre).
- HEXRA não expunha Brier/avaliação/rollbacks nem executava avaliação/benchmark
  pelo produto; GUI sem painel de saúde/qualidade do Kof-Mind.
- CLI sem `--quiet`/`--format`, sem completions Zsh/Fish, sem autocomplete de
  projetos, sem Comandos Secret Intelligence/sequência/matriz/rollback; sem
  manutenção/rotação de logs/temporários nem bateria unificada/CI.

### 8.3 Implementação

**Reasoning Engine v2 (`Reasoning.kf`)**
- `SecJsonPathScanner`/`secRJsonPaths`: extração recursiva de caminhos JSON
  preservando objetos/arrays (`user.role`, `items[0].owner_id`).
- Headers duplicados (`secRDuplicateHeaders`), multipart (`secRMultipartFields`/
  `Files`), detecção de binário/PDF, decodificação profunda percent+HTML.
- Novos sinais/hypóteses: XXE, Open Redirect, upload multipart, GraphQL,
  WebSocket, cache poisoning com Set-Cookie, duplicate framing headers,
  caminhos sensíveis aninhados.
- `secAnalyzeRequestSequence`: transições 401/403→2xx sem login, oscilação de
  sessão, falhas de autenticação repetidas (rate limit/força bruta), 5xx,
  mutações sem marcador de auth.
- `secAnalyzeAuthorizationMatrix`: matriz por endpoint/objeto + identidade;
  BOLA/IDOR somente com 2+ identidades comuns 2xx; BFLA com 2xx observado em
  rota admin por não-admin; anon bypass; matriz saudável (owner 200 / outro 403 /
  admin 200) não gera falso positivo; nunca confirma exploração.

**Secret Intelligence e achados estruturados**
- Novo `SecretIntel.kf`: chave privada PEM, credencial cloud (`AKIA`/`ASIA`),
  tokens prefixados (GitHub/Slack/Stripe/Google/sk-), JWT, credenciais em URL e
  atribuições genéricas; ignora PEM/SSH/JWK públicos, certificados,
  placeholders/env refs; máscara valores (`prefixo***sufixo (len=N)`); achados
  sempre `CANDIDATE`, `validated=false`, com evidência redigida e todos os
  campos obrigatórios; nunca testa credenciais.
- Novo `StructuredFindings.kf`: converte hipóteses em
  `SecurityStructuredFinding` com categoria/prioridade/ferramentas/sintaxe
  sugerida/validação manual; integrado a `secRReport`, `securityReasoningJson`
  (`structured_findings[]`) e relatórios.
- `secRedactSecretsInText` redige atribuições/tokens/JWT/URL/PEM em texto livre
  antes de expor amostras de contexto passivo e payload JWT (evita vazamento
  colateral em observações/relatórios).
- `Engine.analyzeContext` executa Secret Intelligence passivo e anexa seção
  redigida/observações; `Engine.scanSecrets`, CLI `kof sec secrets`, rota
  `POST /security/secrets`.
- `docs/DIRETRIZ_ARQUITETURAL-KOF-MIND.md` + KB `web-secret-intel` e
  `methodology-investigation`.

**Avaliação v2 (`Eval.kf`, `ConfidenceCalibration.kf`)**
- 42 casos de raciocínio rotulados, **11 benignos/ambíguos** (JWT válido,
  endpoint health, cookie seguro, chave pública, contexto insuficiente,
  sequência/matriz saudáveis, etc.) + 5 novos positivos (XXE, SSTI, NoSQL,
  command, open redirect, upload, GraphQL, WebSocket, cache, duplicate framing,
  sequência, matriz).
- Métricas: micro P/R/F1, `per_class` (P/R/F1/TP/FP/FN/Brier/ECE), holdout
  determinístico 1/3 (declarado não cego), Brier/ECE (bins 4 e 5), bins de
  confiabilidade, cobertura/abstenção (limiar 0.5), `min_class_f1`.
- 49 casos de KB (4 novos para Secret Intelligence/Investigation + 15 de
  cobertura das novas classes) com Recall@3/MRR/Top1.
- Aprendizagem: 12+12 exemplos treino / 10+10 teste separados; reporta F1/FPR/
  FNR/Brier antes/depois + holdout interno da política.
- Eixo **Secret Intelligence**: 6 casos (positivos/benignos), P/R/F1 de kinds e
  `redaction_checks` garantindo que os valores brutos não aparecem em
  markdown/JSON (8/8).
- Comparação histórica: lê último registro de `eval-history.jsonl`, calcula
  deltas de F1/raciocínio, Top1/KB, F1/Brier aprendizagem e sinaliza
  `regression` (>0.02 piora); JSON e markdown.
- Laboratórios locais: verifica `KOFMIND_LABS_DIR` (default `<home>/labs`) para
  Juice Shop, DVWA, WebGoat, crAPI; registra `SKIP` explicitamente quando não
  instalados — nunca busca/baixa/executa alvos.
- `ConfidenceCalibration.kf`: `secCalEvaluate`, `secCalBrier`, `secCalEce`,
  bins de confiabilidade, abstenção; testes unitários. Avaliação não altera a
  política do usuário.

**Política v2 (`SelfImprove.kf`)**
- `secPolicyDims` 48→**80**, preservando os 48 índices legados + 16 bigramas de
  tokens + 16 features explícitas de domínio (injection, XSS, access control,
  SSRF, traversal, session/cookie, JWT, CSRF/CORS, smuggling/cache, race,
  GraphQL/upload/WebSocket, ruído/FP, remediação, confirmação/evidência,
  disclosure, pesquisa).
- Carga de modelo legado de 48 pesos faz padding de zeros para 80 (testado).
- Holdout rotativo (`versão % 3`), proteção contra conjunto vazio, refit em
  todos os exemplos, gate de regressão, Brier/eval_accuracy/eval_count.
- Snapshots por versão em `security/model/snapshots/v<N>.txt`;
  `rollbackTo(version)` restaura pesos/bias/métricas e cria NOVA versão
  registrando `rollbacks`/histórico; `historySummary`; CLI/HTTP
  `policy-history`/`policy-rollback`; teste unitário cobre snapshot, rollback
  manual e snapshot inexistente.
- Feedback humano: novos vereditos `confirmed`, `rejected`, `false_positive`
  (alimentam exemplos positivos/negativos; `false_positive` suprime assinatura).

**Memória e KB**
- `Knowledge.kf`: deduplicação semântica de observações por Jaccard ≥0.82 (além
  de exata), deduplicação de hipóteses por título normalizado, recência com
  decaimento exponencial (meia-vida 14d) e ordenação de hipóteses abertas,
  marca `[stale]` após TTL configurável (`KOFMIND_HYPOTHESIS_TTL_DAYS`, default
  30), resolução de contradição FP→hipótese FALSE_POSITIVE e
  confirmação→hipótese SUPPORTED.
- `KnowledgeBase.kf`: bônus de confiabilidade (`high` +0.06, `medium` +0.02,
  `low` -0.03), deduplicação de notas aprendidas por fingerprint SHA-256 do
  conteúdo normalizado (16 hex) persistido no JSONL; 2 novos documentos
  citados (total **32 docs/131 chunks**).
- Pesquisa (`SelfImprove.kf`): cache com TTL configurável
  (`KOFMIND_RESEARCH_TTL_HOURS`, default 168h); tentativa que falhou expira em
  15 min (permite retry após rede indisponível); sucesso marca status `ok`.

**Integração HEXRA Recon**
- `SecurityStatusResponse`, `KofMindStatus` e `agent.Status` mapeiam
  `policy_brier`, `policy_eval_brier`, `eval_accuracy`, `eval_count`,
  `rollbacks`, `last_eval_f1`, `last_eval_brier`, `last_eval_kb_top1`,
  `last_eval_at`, `knowledge_docs/chunks`.
- Cliente `KofMindClient`/Registry: `SecurityEvaluation`, `SecurityEvaluate`,
  `SecurityBenchmark`; novos endpoints Kof-Mind `/security/evaluate`,
  `/security/evaluation`, `/security/benchmark`, `/security/policy/history`,
  `/security/policy/rollback`; backend HEXRA `/api/intelligence/evaluation`,
  `/api/intelligence/evaluate`, `/api/intelligence/benchmark`.
- CLI HEXRA: `hexra intelligence evaluation|evaluate|benchmark`; `status` mostra
  Brier/avaliação/rollbacks/última avaliação.
- GUI `/intelligence`: aba **Kof-Mind** (saúde, KB, última avaliação, métricas
  por classe, calibração, laboratórios locais, botões de avaliação/benchmark e
  relatório). Testes Go/backend/frontend adicionados (frontend 74/74).

**CLI, desempenho operacional e automação (Kof-Mind)**
- Wrapper `bin/kof`: `--quiet` e `--format text|json|md` em todos os parsers;
  comandos `secrets`, `sequence`, `matrix`, `projects`, `policy history`,
  `policy rollback`; completions Bash (projetos dinâmicos), Zsh e Fish;
  instalador atualizado.
- `scripts/maintenance.sh`: dry-run por padrão; rotação de JSONL/logs
  (`KOFMIND_ROTATE_MAX_LINES`), limpeza de temporários antigos
  (`KOFMIND_RETENTION_DAYS`), relato de processos JVM; `--apply` testado.
- `scripts/test-all.sh`: bateria unificada com home temporário (Kof suite, CLI,
  eval gates, benchmark, maintenance, Go test/vet, frontend test/typecheck/build,
  E2E opcional, smoke HEXRA+Kof-Mind).
- `.github/workflows/ci.yml` em ambos os repos (validação estática/KB/Bash no
  Kof-Mind; Go test/vet + frontend test/typecheck/build no HEXRA).

### 8.4 Antes × depois (métricas verificadas)

| Eixo | Ciclo 1 | Ciclo 2 |
|---|---:|---:|
| Raciocínio — casos | 16 (2 benignos) | **42 (11 benignos/ambíguos)** |
| Raciocínio — exatos | 16/16 | **42/42** |
| Raciocínio — P/R/F1 | 1.0/1.0/1.0 | **1.0/1.0/1.0** (conjunto maior e mais difícil) |
| Raciocínio — Brier / ECE | 0.0513 / 0.2156 | **0.0647 / 0.2412** (ECE ainda alto; ver limitações) |
| Raciocínio — holdout | não existia | **14/14; F1=1.0** (determinístico, não cego) |
| Raciocínio — abstenção (limiar 0.5) | não medida | **11/42 (26,2%)**; cobertura 73,8% |
| KB — docs/chunks | 30/120 | **32/131** |
| KB — casos/Recall@3/MRR/Top1 | 30; 1.0/1.0/1.0 | **49; 1.0/1.0/1.0** |
| Aprendizagem — treino/teste | 8/6 pos, 8/6 neg; teste 6/6 | **12/12 pos, 12/12 neg; teste 10/10** |
| Aprendizagem — antes→depois F1 | 0.6667→0.9091 | **0.6667→0.9000** |
| Aprendizagem — FPR antes→depois | 1.0→0.0 | **1.0→0.1** |
| Aprendizagem — Brier antes→depois | 0.4304→0.0797 | **0.4624→0.0674** |
| Política — holdout interno | 1.0 / n=4 (Brier 0.0062 no bench) | **accuracy 1.0, Brier 0.1228, n=8**; **80 features**; snapshots/rollback |
| Secret Intelligence | não existia | **6/6 casos; F1=1.0; redação 8/8; chaves públicas/placeholders 0 FP** |
| Memória/isolamento | 5/5 | **8/8** (dedup semântica, dedup hipótese, FP resolve hipótese) |
| HEXRA Go tests | ok (intelligence) | **ok (`./...`)**; +testes cliente/agente/backend novos |
| HEXRA frontend | 73 testes | **74 testes**; typecheck/build OK |
| Kof testes | 450/450 | **457/457 PASS** (`0 failed of 457`; inclui novos testes de redação, snapshots e calibração) |
| CLI integration | 39 PASS | **51 PASS, 0 FAIL** (`scripts/test-cli.sh`) |

### 8.4.1 Validação final (22/12/2026)

| Verificação | Resultado |
|---|---|
| `kof test` (catálogo completo, `KOFMIND_RESEARCH=0`) | **457 testes, 0 failed** (`EXIT=0`, ~218 s) |
| `scripts/test-cli.sh` | **51 PASS, 0 FAIL** (`EXIT=0`) |
| `scripts/test-all.sh --quick --skip-e2e` | **8/8 steps PASS** (CLI, eval gates, benchmark, maintenance, Go test, Go vet, frontend, smoke integrado) |
| `kof eval --json` | `reasoning F1=1.0` (42 casos, 11 benignos), `KB Top1=1.0` (49), `learning F1=0.9` (antes 0.6667), `secret_intel F1=1.0` redação 8/8, memória 8/8, `regression=false` |
| `kof sec benchmark` / `POST /security/benchmark` | **PASS** |
| HTTP local (`/security/status|secrets|sequence|evaluate|evaluation|benchmark`) | testado com servidor real: status campos novos, segredo redigido, sequência INVESTIGATION_REQUIRED, eval F1=1.0, benchmark PASS |
| HEXRA Go (`go test ./...`, `go vet ./...`) | **OK** (sem `HEXRA_KOFMIND_AUTOSTART=0` externo; testes gerenciam o próprio ambiente) |
| HEXRA frontend (`npm test -- --run`, typecheck, build) | **74 testes PASS**; typecheck/build OK |
| HEXRA E2E Playwright (`tests/e2e/run.sh`) | **14/14 PASS** |
| Smoke integrado (`hexra recon` + auto-start Kof-Mind + `hexra intelligence status --json`) | **PASS** (`active_provider=kofmind`, `kof_ok=True`, KB 32 docs) |
| `scripts/maintenance.sh` dry-run/apply | rotação/limpeza verificadas; dry-run não altera; `--apply` remove antigos/rotaciona |

### 8.5 Limitações e riscos remanescentes

- **F1=1.0 não é generalização**: o gabarito é autoral (42 casos) e foi
  construído junto com as regras; o holdout é determinístico e não cego.
- **ECE 0.2412** segue alto (confiança subestimada na faixa 0.6–0.8: acerto
  100% vs confiança média 0.70). É necessário conjunto de calibração
  independente/dev para mapear confiança sem overfit no gabarito.
- Aprendizagem após expansão ficou F1=0.90 (1 FP e 1 FN em 20 casos); features
  ainda são hash/binárias, sem modelo semântico.
- Laboratórios externos locais (Juice Shop/DVWA/WebGoat/crAPI) não estão
  instalados → `SKIP`; a avaliação prática neles não ocorreu.
- Secret Intelligence é baseado em padrões/léxico; segredos sem prefixo ou
  codificados (base64/hex) podem escapar; falsos positivos de tokens genéricos
  exigem revisão. Nunca valida credenciais.
- Raciocínio permanece determinístico/baseado em regras; sequência/matriz
  analisam texto estruturado fornecido, não capturam tráfego.
- Polling/cold start JVM do Kof-Mind continua ~6–8 s; E2E/smoke completos
  dependem de Chromium/runtime local.
- Nada foi commitado/pushado; alterações locais preservadas.

### 8.5.1 Decisão sobre módulos existentes

`learning/Calibration.kf`, `KnowledgeEvolutionEngine` e `ContradictionAnalyzer`
foram auditados. `learning/Calibration` é orientado à answerability do diálogo e
`kofmind.core.DialogueEngine` importa `kofmind.security`, então importar
`kofmind.learning` de dentro de `security` criaria ciclo de pacotes (core ↔
security). Para manter o motor de segurança isolado e evitar duplicar um
"segundo cérebro", `ConfidenceCalibration.kf` implementa apenas as métricas
específicas de segurança (classe/rótulo, abstenção por limiar, bins) sem
alterar o ciclo de vida do diálogo; as ideias de evidência/contradição foram
aplicadas diretamente em `Knowledge.kf` (FP resolve hipótese; confirmação marca
hipótese SUPPORTED). Próximo ciclo pode extrair utilidades puras para um módulo
compartilhado sem acoplamento circular.

### 8.6 Próximo ciclo sugerido

1. Conjunto de calibração independente (casos não usados para ajustar regras)
   e mapeamento isotônico/Platt por classe para reduzir ECE de forma honesta.
2. Ampliar dataset de aprendizagem com casos reais anonimizados/labs locais e
   features interpretáveis (n-gramas + conceitos) para reduzir FP/FN.
3. Habilitar laboratórios locais opcionais (containers) e casos de avaliação
   contra eles com `SKIP` quando ausentes; nunca rede externa automática.
4. Conectores de pesquisa adicionais com TTL/licença/hash e detecção de
   contradição (NVD/OWASP/RFC) mantendo CWE+Wikipédia como padrão verificado.
5. Validar E2E/smoke completos em `scripts/test-all.sh` e CI com runtime Kof.

---

## 9. Ciclo 3 (23/12/2026) — Lab Training contínuo, calibração independente, Secret Intelligence v3 e exposição no HEXRA

### 9.1 Lab Training sobre os 66 laboratórios locais

- **Runner persistente**: `scripts/lab_training/run_labs.py` executa
  `smoke-test.sh` com timeout, lock de portas, `stop.sh` + fallback
  `docker compose -p <projeto> down --remove-orphans --volumes`, grava estado
  sanitizado em `docs/lab_training_state.jsonl` e logs temporários fora do
  repositório. `85_protobuf` é excluído por padrão (execução concorrente
  externa; nunca tocado).
- **Resultado local**: **65/65 labs executáveis PASS** (um PASS por lab; nenhum
  container `hc-lab-*` remanescente; `hexra-juice` e ambientes do hub
  intactos). `85_protobuf` permanece **externo/não executado por este runner**.
- **Retentativas transparentes**: no lote paralelo de 64 labs, `82_ship` e
  `78_raw` falharam por condição transitória de ambiente; ambos passaram na
  reexecução individual com o mesmo hash de smoke (`82_ship` 75.9 s/9 OK;
  `78_raw` 74.4 s/9 OK). O histórico JSONL preserva as duas linhas FAIL
  antigas e as linhas PASS finais.
- **Documentos persistentes**: `docs/LAB_TRAINING_INVENTORY.md` (66 labs,
  tecnologias/categorias/pré-requisitos/init-run/status/evidência sem
  segredos), `docs/LAB_TRAINING_PROGRESS.md` (placar, retentativas, regras) e
  `docs/TRAINING_DATASETS.md` (procedência, splits, anti-leakage, métricas).
  Geradores reproduzíveis: `scripts/lab_training/build_training_data.py` e
  `scripts/lab_training/build_docs.py`.

### 9.2 Dataset derivado dos labs e calibração independente

- **`data/security/lab_training_cases.jsonl` + `src/kofmind/security/LabTrainingData.kf`**:
  **66 casos** sanitizados (um por lab; nenhuma flag/senha/chave copiada),
  splits estritos por laboratório: **calibration 20** (12 positivos/8 benignos),
  **holdout 14** (8/6), **train 12**, **dev 10**, **regression 10**. Casos
  benéficos/negativos cobrem health público, documentação sem valores, upload
  com allowlist, WAF/404, credencial de teste rejeitada, etc.
- **Platt (`SecCalibrator`)**: ajustado somente no split `calibration`
  (`fit_cases=20`, `fit_exact=20`, `leakage_free=true`; nenhum caso autoral ou
  de holdout participa do fit). Avaliado em:
  - **Gabarito autoral (51 casos, não usado no fit)**: ECE **0.2569 → 0.0361**;
    Brier **0.0726 → 0.0020**.
  - **Holdout independente de labs (14 casos; 8 pos/6 benignos)**: 14/14
    exatos, F1=1.0; ECE **0.1807 → 0.0127**; Brier **0.0359 → 0.0002**.
  - **Política logística em holdout de labs**: F1 **0.7273 → 0.9333**; Brier
    **0.4251 → 0.0666** (treino recebe apenas o split `train`; holdout não é
    usado em treino).
- **Métricas gerais do `kof eval`**: raciocínio 51/51 exatos (11 benignos/
  ambíguos, F1=1.0, holdout determinístico 17/17), KB 59/59 (Top1/MRR/
  Recall@3=1.0 com **36 docs/149 chunks**), aprendizagem autoral F1
  0.6667→0.9000 e Brier 0.4649→0.0714, Secret Intelligence 10/10 com redação
  16/16, memória 8/8.
- **Auditoria de FP/labels**: controles negativos revelaram e corrigiram
  falsos positivos de palavra-chave (`chatbot` não implica prompt injection;
  `RCE`/`mass assignment` genéricos), um teste de rótulo tratava RFI como
  traversal e o dataset/Reasoning passou a reconhecer `desserializ` em
  português. O dataset final tem 20/20 casos de calibração exatos.

### 9.3 Secret Intelligence v3

`SecretIntel.kf` agora combina entropia de Shannon, detecção Base64/hex com
validação de decodificação, parser passivo de formatos comuns de configuração
(dotenv/JSON/YAML/INI/TOML), atribuições específicas (`db_password`,
`smtp_password`, `jwt_secret`, `session_secret`, `webhook_secret`,
`signing_key` etc.), correlação de serviço/provedor (banco, SMTP, JWT/sessão,
AWS/cloud, GitHub, Slack) e supressão de metadados públicos (`public_key`,
`token_type`, `token_endpoint`, certificados/JWK). O conteúdo decodificado nunca
é reproduzido — apenas metadado seguro de formato/tamanho. Todos os achados
continuam `CANDIDATE`, `validated=false`, sem teste de credencial.

### 9.4 Reasoning e Evidence State

- Correlação contextual avançada permanece para prompt injection/LLM,
  deserialização, metadata cloud/IMDS, container/Docker, rede/AD, race/logic,
  GraphQL, WebSocket e cache/smuggling; novos ajustes reduziram FP e mantêm
  `INSUFFICIENT_EVIDENCE`/`HYPOTHESIS`/`SUPPORTED_BY_EVIDENCE`, nunca
  `CONFIRMED` automático.
- **`securityResultJson`** passou a incluir `structured_findings[]` e
  `evidence_state` também em `/security/analyze`; **`/security/evaluations`**
  expõe histórico com comparação e bloco de calibração.
- KB ampliada para **36 documentos / 149 chunks** com 4 novos docs citados
  (LLM/prompt injection, deserialização, container/cloud/AD e padrões de
  investigação derivados dos labs), com fonte, URL, licença, versão e
  confiabilidade.

### 9.5 Integração HEXRA (API/CLI/GUI)

- **API**: `POST /api/intelligence/secrets`,
  `GET /api/intelligence/evaluations?limit=N`; `Analysis`/chat expõem
  `structured_findings[]` e `evidence_state`; `KofMindClient`/Registry
  adicionam `SecuritySecrets` e `SecurityEvaluations`.
- **CLI**: `hexra intelligence secrets <arquivo|-> [--asset] [--json]`,
  `hexra intelligence history [--limit N] [--json]` (aliases `evaluations`,
  `evaluation-history`); `evaluation` imprime a linha de calibração Platt.
- **GUI `/intelligence` → Kof-Mind**: calibração independente, histórico de
  avaliações, formulário de Secret Intelligence passivo (resultados
  redigidos) e seção `STRUCTURED FINDINGS` no card de análise.
- **Validação HEXRA**: `go test ./...` + `go vet ./...` OK; frontend **74/74**
  testes + typecheck/build OK; E2E Playwright **14/14** (reexecutar após
  mudanças de UI conforme registro no ciclo).

### 9.6 Verificação e limitações honestas

- `kof test` (suíte completa): **461/461 PASS**; `scripts/test-cli.sh`: ver
  seção de validação abaixo; `scripts/test-all.sh --quick --skip-e2e`: 8/8
  steps; benchmark e smoke integrado preservados.
- **Limitações**: o dataset de labs é pequeno (66 casos) e derivado de
  documentação curada/avisos, não de tráfego real; a calibração Platt foi
  ajustada em 20 casos separáveis, então a redução de ECE/Brier é medida
  nesses conjuntos e não prova calibração universal; F1=1.0 no conjunto
  autoral não é generalização. O `85_protobuf` não foi executado localmente
  pelo runner (externo). A interface HEXRA continua passiva e nunca testa
  credenciais; `VALIDATION` é sempre humana.

---

## 10. Ciclo 4 (23/12/2026) — Universal Artifact Intelligence, Secret Intelligence v4, Reasoning explicável, KB ampliada e HEXRA opt-in

### 10.1 Escopo e garantias preservadas

O Kof-Mind continua passivo: recebe artefatos já coletados (código, configs,
HTML, source maps, documentos/logs, HAR/HTTP, OpenAPI/GraphQL, manifests e
infraestrutura), interpreta/correlaciona/recomenda e nunca executa o artefato,
não faz recon, não dispara payloads/requisições, não valida credenciais e não
inicia pentest. HEXRA continua responsável pela coleta; o pentester pela
validação manual. Nenhum achado de artefato é promovido a `CONFIRMED`
automaticamente; segredos permanecem `CANDIDATE`/`validated=false`.

### 10.2 Camada Universal Artifact Intelligence (`src/kofmind/security/Artifact*.kf`)

- **Modelos e limites** (`ArtifactModels.kf`): formatos, perfis, endpoints,
  indicadores, correlação, dependências, referências, cobertura e fila de
  active learning; limites configuráveis por ambiente
  (`KOFMIND_ARTIFACT_MAX_FILES`, `KOFMIND_ARTIFACT_MAX_BYTES`,
  `KOFMIND_ARTIFACT_MAX_TOTAL_BYTES`, `KOFMIND_ARTIFACT_MAX_DEPS`); detecção
  binária, normalização/redação de URL/evidência e supressão de material
  público/placeholders.
- **Parsers nativos** (`ArtifactParsers.kf`): JSON/JSONC recursivo, YAML, TOML,
  INI, ENV, HCL/Terraform, XML e source maps; formatos legíveis recebem
  varredura contextual. Conteúdo é tratado como não confiável (comentários,
  logs e documentação não viram instruções para o analisador).
- **Código e web** (`ArtifactCode.kf`, `ArtifactWeb.kf`): lexer e regras
  contextuais para JS/TS/JSX/TSX, PHP, Python, Go, Java, C/C++, C#, Ruby, Shell
  e SQL; HTML/SVG, Dockerfile/compose/Kubernetes/Terraform, CORS, XXE, debug,
  bind público, TLS desabilitado, storage web, sinks DOM, eval, URLs dinâmicas e
  referências internas; source maps analisam `sourcesContent` com limite de
  tamanho e redação.
- **Dependências** (`ArtifactDependencies.kf`): package.json/package-lock,
  requirements, pyproject, go.mod/go.sum; advisories locais com CVE/fonte/versão
  corrigida; distingue versão exata vulnerável conhecida (hipótese apoiada),
  faixa potencialmente vulnerável (evidência insuficiente) e configuração
  suspeita (unpinned/external/install script/mismatch manifest-lock).
- **Secret Intelligence v4** (`ArtifactSecretsV4.kf` + extensão de
  `SecretIntel.kf`): provedores adicionais, caminhos aninhados, Base64/
  Base64url/hex, fragmentos de segredo reconstruídos apenas em memória,
  headers/HAR, JWT com assinatura vazia normalizado, detecção de chave privada
  PGP/OpenSSH, hints de serviço e supressão de chaves públicas/placeholders.
- **Correlação multi-artefato** (`ArtifactCorrelation.kf`): grafo persistente
  por projeto em `<home>/security/artifacts/<project>/graph.jsonl` (nós/arestas
  com evidência redigida; nunca valor bruto); relações só com referência
  explícita (endpoint compartilhado, env definido/usado, source map↔bundle,
  HTML↔script, dependência); isolamento estrito por `project_id`.
- **Orquestrador e relatório** (`ArtifactReview.kf`, `ArtifactEval.kf`):
  perfis/cobertura/limitações, indicadores, achados estruturados, fila de
  active learning persistida (`active_learning.jsonl`) com proveniência,
  feedback `artifact-active` pelo fluxo de supressão/contradição existente,
  relatório Markdown com seções obrigatórias (resumo, arquivos, cobertura,
  tecnologias, endpoints, segredos candidatos, indicadores, hipóteses,
  correlações, evidências favoráveis/contrárias, probabilidade×confiança,
  impacto, falsos positivos, validações manuais, KB citada) e JSON equivalente.

### 10.3 Reasoning explicável e avaliação

- `ReasoningEvidence.kf` separa confiança da análise, probabilidade heurística
  da hipótese, impacto potencial, evidência favorável/contrária, alternativas
  benignas e abstenção; `securityResultJson` expõe esses campos e
  `structured_findings[]` (além de `evidence_state`) sem promover `CONFIRMED`.
- **Avaliação de artefatos** (`ArtifactEval.kf` + `ArtifactTrainingData.kf`):
  dataset sintético/autoral de 13 casos (8 `dev`, 5 `holdout`), com positivos,
  benignos, contrastivos, malformados/binário e multiartefato; métricas
  independentes de indicadores/segredos, endpoints, correlações, limites e
  redação. Resultado atual: **13/13 casos**, indicadores P/R/F1=1.0 (26 TP),
  segredos P/R/F1=1.0 (11 TP), redação **13/13**, endpoints **9/9**,
  correlações **3/3**, limites **13/13**. Integrado ao `kof eval --json` em
  `artifact_review`.
- **KB ampliada** (`knowledge/index.jsonl` + 4 novos documentos em
  `knowledge/artifact-intelligence/` e `knowledge/api-security/api-artifacts.md`):
  **40 documentos / 175 chunks**, com fonte, URL, licença, versão,
  confiabilidade e hash SHA-256 do conteúdo; citações incluem proveniência
  (`license`, `version`, `hash`, `reliability`). Casos de KB subiram de 59 para
  **63/63** (Top1/MRR/Recall@3=1.0). Nenhum artefato privado é enviado a
  serviços externos; embeddings/recuperação continuam locais e determinísticos.

### 10.4 CLI, HTTP e integração HEXRA opt-in

- **CLI Kof-Mind**: `kof sec review [projeto] <arquivo|diretório|texto>...`,
  alias `artifacts`/`artifact-review`; `kof sec artifact-graph [projeto]`;
  `kof sec artifact-eval`; `--json` em todos.
- **HTTP Kof-Mind**: `POST /security/artifacts/review` (aceita `artifacts[]` ou
  `name`/`content`, `project_id`) e `GET /security/artifacts/graph?project=`;
  sujeito ao token/sessão existente; resposta redigida.
- **HEXRA**: cliente `KofMindClient.SecurityArtifactsReview` (recusa sem
  `OptIn=true`), `SecurityArtifactGraph`; registry de inferência; CLI
  `hexra intelligence artifacts <arquivo|diretório>... --opt-in [--project]
  [--json]` (somente arquivos regulares, sem symlink, limites locais 25
  arquivos/200k por arquivo/1MB total), `hexra intelligence artifact-graph
  [--project] [--json]`; backend GUI `POST /api/intelligence/artifacts`
  (exige `opt_in=true` e aplica limites) e `GET /api/intelligence/artifact-graph`.
  Saídas exibem somente evidências redigidas e mantêm project_id isolado.

### 10.5 Verificação

- `kof sec eval --json` / `kof eval --json`: raciocínio **51/51** (F1=1.0),
  KB **63/63**, aprendizagem antes/depois preservada, Secret Intelligence
  **10/10** (redação **16/16**), memória **8/8**, calibração Platt inalterada
  (`fit_cases=20`, `fit_exact=20`, `leakage_free=true`, holdout 14/14) e
  `artifact_review` 13/13 com redação 13/13.
- `kof sec artifact-eval --json`: 13/13 casos; redação 13/13; correlações 3/3.
- HEXRA: `go test ./...` **PASS** (exit 0, incluindo novos testes de
  integração/CLI/backend) e `go vet ./...` **PASS** (exit 0); o código de
  artefatos é opt-in e não altera rotas existentes.
- `SecurityBenchmark` (`kof sec benchmark`): **PASS** em 50,81 s (6/6
  confirmados, FP suprimido após feedback, remediação validada, 0 regressões,
  isolamento 0 violações, auto-treinamento e avaliação preservados).
- Smoke HTTP local: `GET /security/health` ok; `POST /security/artifacts/review`
  retornou `ok=true` com indicador redigido; `GET /security/artifacts/graph`
  retornou grafo do projeto `http-smoke` (2 nós/1 aresta).
- Suite Kof offline (`kof test src --tests-only --tag unit`, primeira suíte
  completa do módulo): **443 testes, 1 falha** — todos os testes de
  segurança/artefatos passaram; a única falha é a expectativa antiga de
  `CoverageBenchTest` (`intent=abstention` para perguntas sem fonte vs `ask`
  esperado, comportamento intencional da Fase 3 já presente no commit base,
  não alterado neste ciclo). O `AgenticBenchTest` usava caminho fixo
  `/home/mel/kof-mind` e foi corrigido para `KOFMIND_TEST_ROOT`/raiz atual,
  passando a executar no repositório; o teste de rede `CitationTest` fica
  fora do perfil `--tag unit` (depende de Wikipédia ao vivo). O runner de
  diretório do Kof 0.8.1 prossegue abrindo arquivos isolados após a suíte do
  módulo; esses arquivos sem imports completos falham por compilação
  isolada (limitação conhecida do runner, não regressão de segurança).
- `kof sec eval --json` pós-mudanças finais: raciocínio 51/51, KB 63/63
  (Top1/MRR/Recall@3=1.0), Secret Intelligence 10/10 (redação 16/16),
  `artifact_review` 13/13 (redação 13/13, indicadores/segredos F1=1.0),
  calibração `fit_cases=20`/`fit_exact=20`/`leakage_free=true` e holdout 14/14.
- `scripts/test-cli.sh`: **56 PASS, 0 FAIL** (inclui `sec review --json`,
  `sec artifact-graph --json`, `sec artifact-eval --json`, `sec review` em
  Markdown, `sec eval --json` com `artifact_review` e `eval --format json`).
- Limite de profundidade JSON (`maxDepth=64`) validado por smoke: 100 níveis
  resultam em `PARTIAL` + limitação "profundidade maxima excedida", sem stack
  overflow e sem execução.

### 10.6 Limitações honestas e próximos passos

- A varredura de artefatos é determinística/lexical e heurística; não é
  análise de fluxo interprocedural nem prova exploração. F1=1.0 no dataset
  sintético de 13 casos mede regressão/redação, não generalização universal.
- O dataset de artefatos é pequeno e autoral; ampliar com casos reais
  anonimizados e laboratórios descartáveis mantendo splits e auditoria.
- Conectores externos de benchmark/KB (OSV/NVD/OpenAPI externo) permanecem
  não implementados por decisão de privacidade; qualquer integração futura deve
  ser opt-in, com cache local, licença/versão/hash e sem enviar artefatos
  privados.
- Limites de source map (`sourcesContent`/nós), dependências, linhas e bytes
  são explícitos no relatório; ampliar limites exige medição de custo e
  preservação das garantias.

---

## 11. Ciclo 5 (23/12/2026) — UX da CLI Kof-Mind e revisão SHINOBI no Kof-Mind

- **CLI mais descobrível**: manual por áreas (`kof manual [overview|security|
  artifacts|secrets|reasoning|research|learning|training|evaluation|benchmark|
  memory|reports|api|legacy|examples|completion|env|shinobi]`, `--json`),
  ajuda contextual (`kof sec review --help`, `kof manual artifacts --json`),
  aliases top-level (`kof review|artifacts|artifact-graph|artifact-eval|
  secrets|status|red|blue|purple|forensic|remediation|sequence|matrix|
  projects|shinobi`), sugestão de erros de digitação (`kof secu` sugere
  `kof sec`, exit 2) e exportação de autocompletar (`kof completion bash|zsh|fish`).
- Scripts de completion Bash/Zsh/Fish atualizados (novos comandos, tópicos,
  opção `--opt-in`, `--asset`, `--provider`, shells).
- **SHINOBI no Kof-Mind**: `kof sec shinobi analyze|relations|history|report
  <arquivo|json|texto> [--json]` revisa digest público exportado pelo HEXRA
  SHINOBI MODE com `analyzeContext` passivo; `kof manual shinobi` documenta o
  fluxo e a fronteira (sem coleta direta, sem ação ativa, sem CONFIRMED
  automático). O HEXRA continua responsável pela coleta passiva/Castle Map.
- Documentação: `docs/CLI_REFERENCE.md`, `README.md`, `docs/EVOLUTION_LOG.md`;
  testes de integração CLI ampliados (`scripts/test-cli.sh` cobre manual,
  help contextual, aliases, completion, sugestão de typo e shinobi).
- Limitações: `kof sec shinobi` no Kof-Mind não acessa o SQLite do HEXRA;
  recebe arquivo/digest exportado (ou use `hexra shinobi analyze <id>` para o
  fluxo integrado). A revisão continua heurística/passiva e requer validação
  humana; não há alegação de generalização além dos conjuntos avaliados.

---

## 12. Ciclo 6 (23/12/2026) — Analistas especializados do ecossistema (`EcosystemAnalysts`)

### 12.1 Entregue

- **`src/kofmind/security/EcosystemAnalysts.kf`**: oito analistas
  determinísticos e passivos (`finding-reviewer`, `relationship-analyst`,
  `api-analyst`, `javascript-analyst`, `vulnerability-analyst`,
  `historical-analyst`, `report-analyst`, `confidence-calibrator`), com
  normalização de aliases, sumarização de digest/JSON/linhas, contagem de
  sinais, extração conservadora de entidades/achados, prompt injection tratada
  como dado, separação observação/correlação/hipótese/lacuna/recomendação,
  notas de confiança/limitações e renderização JSON e Markdown. Sempre
  `confirmed_vulnerability:false` e `autonomous:false`; nenhuma política,
  peso ou memória é alterado automaticamente.
- **CLI (`src/kofmind/cli/Main.kf`, `bin/kof`)**: `kof sec ecosystem <analista>
  <arquivo|json|texto|-> [--json]`, `kof sec <analista> ...`, `kof <analista>
  ...`, atalhos top-level (`kof ecosystem ...`, `kof analyst ...`, `kof
  analysts ...`) e tópico de manual `analysts`/`ecosystem`/`analistas`;
  entradas por arquivo, JSON inline, texto ou stdin (`-`).
- **Completions**: Bash/Zsh/Fish ampliados com `ecosystem`, `analyst`,
  `analysts` e os nomes dos analistas.
- **Testes**: `src/kofmind/security/EcosystemAnalystsTest.kf` cobre normalização
  de aliases, revisão de cada analista, JSON/Markdown, entrada inválida e
  garantia de `confirmed_vulnerability:false`/`autonomous:false`; o arquivo é
  executado no catálogo da suíte do módulo (`kof test src --tests-only
  --module-root src`), pois execuções isoladas do pacote de segurança falham
  por padrão preexistente do runner (SEM015).

### 12.2 Verificação

- **Smokes CLI:** `kof sec ecosystem api-analyst '{"summary":"teste","api_operations":[{"method":"GET","path":"/admin"}]}' --json` → JSON válido com `ok:true`, `analyst:"api-analyst"`, `confirmed_vulnerability:false`, `autonomous:false`; `kof confidence-calibrator 'vulnerabilidade confirmada 100% guaranteed' --json` → `analyst:"confidence-calibrator"`, alerta `overconfidence`, `autonomous:false`, `confirmed_vulnerability:false`; `printf ... | kof sec historical-analyst - --json` → `ok:true`, `confirmed_vulnerability:false`; `kof manual analysts` → tópico PT-BR com os 8 analistas, comandos e exemplos; `kof api-analyst ... --json` e `kof sec <analista>` verificados.
- **Suíte Kof:** `kof sec eval --json` **PASS** — raciocínio 51/51 (F1=1.0), KB 63/63 (Top1/MRR/Recall@3=1.0), aprendizagem antes/depois 0.6667→0.9 F1, memória 8/8, Secret Intelligence 10/10 (redação 16/16), `artifact_review` 13/13 (indicadores/segredos F1=1.0) e calibração Platt `leakage_free=true` (holdout 14/14).
- **Benchmark:** `kof sec benchmark --json` **PASS** — 6/6 confirmados, FP suprimido após feedback, remediação validada sem regressão, isolamento entre projetos 0 violações, auto-treinamento e aprendizagem com feedback melhorando F1/Brier/FPR.
- **Testes do módulo:** `kof test src --tests-only --module-root src` executou a suíte do módulo `src/Main.kf` com **467 testes, 466 PASS** e única falha no preexistente `CoverageBenchTest` (expectativas antigas de intenção `abstention` vs `ask`, comportamento intencional da Fase 3 já presente no commit base); o novo `EcosystemAnalystsTest.kf` **PASS**. O runner Kof 0.8.1 prossegue reabrindo arquivos individuais e repetindo o catálogo (limitação conhecida), então a execução longa foi interrompida após 3 suítes adicionais idênticas com o mesmo resultado; não houve regressão atribuível às mudanças.
- **Integração CLI:** `scripts/test-cli.sh` ampliado com `manual analysts`, `sec ecosystem api-analyst`, atalho `confidence-calibrator` e `sec historical-analyst -` via stdin → **70 PASS, 0 FAIL** (exit 0), incluindo a correção da saída de `kof sec help` (linha `kof sec red|...` e anúncio de `kof sec ecosystem`).
- **Limitações:** revisão determinística/qualitativa sobre o digest fornecido; não acessa o SQLite do HEXRA, não coleta, não testa credenciais, não confirma vulnerabilidades e não substitui validação humana/benchmark independente. O dataset de calibração/avaliação é autoral/pequeno e não prova generalização universal.

## Evolução avançada — hardening, memória, neural e integração (23/12/2026)

- **API HTTP:** token obrigatório (`KOFMIND_API_TOKEN` ou `<KOFMIND_HOME>/api.token` 600), `ApiGuard` com rate limit (120/min, janela 60s) e limite de corpo (4 MB, 413); rotas de segurança/memória/chat protegidas; HEXRA gera/persiste/propaga token no auto-start. Ver `docs/ADVANCED_EVOLUTION_AUDIT.md`.
- **JSON:** `runtime/Json.kf` reescrito para leitura top-level com escapes completos/Unicode/surrogate pairs e proteção contra chaves aninhadas; `HttpApi`/`Support.secJsonField` delegam.
- **Memória:** consolidação mantém maior confiança/recente (origem preservada); gravação atômica (`tmp`+`mv -f`) e lock de diretório em append/save/forget/consolidate.
- **Arquivos/manifesto:** symlink por componente em FileSystem/RepoFs/CodeTool; `walkFiles` ignora links; leitura limitada/regular em `secReadFileBounded`/ArtifactReview/ModelStore; manifesto explícito restrito a `<KOFMIND_HOME>/security/labs`.
- **Ferramentas:** ShellTool sem intérpretes (`bash/sh/python3/node/java/...`) + timeout GNU 30s; CodeTool com cwd/timeout; ToolRuntime retorna `TIMEOUT` (real em processos/HTTP; pós-hoc em customizadas).
- **`kof sec shinobi`:** analistas stateless (sem `analyzeContext`/persistência/auto-treino).
- **Neural:** `ModelStore.kf` v1 com checksum SHA-256, versões/rollback; `loadOrTrainBridge` e boot com `KOFMIND_NEURAL_MODEL`; medido load 47ms vs treino 8965ms, holdout 19/20 idêntico.
- **Testes:** canônico 480 testes (1 falha intermitente de rede sob carga; `--tag network` 8/8 PASS); novos testes de guard/JSON/memória/symlink/manifesto/timeout/modelo; smoke HTTP real; `kof sec shinobi` sem criar estado.
- **Limitações:** ver `docs/REMAINING_LIMITATIONS.md`; benchmarks em `docs/ADVANCED_EVOLUTION_BENCHMARKS.md`.

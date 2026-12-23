# HEXRA Ecosystem Evolution — HEXRA Recon + Kof-Mind

> Atualizado em **23/12/2026**. Repositórios: `/home/luna/Documentos/HEXRA TOOL`
> e `/home/luna/Documentos/kof-mind`. Documento central de progresso, decisões,
> benchmarks, limitações e próximas oportunidades.

## 1. Estado inicial auditado (antes deste ciclo)

- HEXRA Recon v1.0.0: CLI Cobra com comandos `recon`, `osint`, `headers`,
  `fingerprint`, `spider`, `assets`, `endpoints`, `validate`, `resume`,
  `campaigns` (list/show/delete/cancel/compare), `export`, `tools`,
  `intelligence` (status/ask/analyze/differential/recommendations/feedback/
  memory/learn/evaluation/evaluate/history/secrets/artifacts/artifact-graph/
  benchmark/models/settings), `gui`, `version`. Módulos nativos com escopo,
  SSRF-safe dialer, rate limit, checkpoints, grafo, relatórios e GUI React
  embutida; inteligência local via Kof-Mind auto-iniciado/heurístico.
- Kof-Mind: Security Engineering + Universal Artifact Intelligence, Secret
  Intelligence v4, Reasoning explicável, KB local com proveniência/hash,
  datasets de labs/artefatos, grafo de correlação por projeto e integração
  HEXRA opt-in de artefatos (ciclo anterior no working tree).
- Limitações de UX encontradas: comandos exigiam flags decoradas; pouca
  descoberta de aliases/exemplos; ausência de manual integrado, wizard,
  sugestões de typo e gerador/validador de documentação da CLI; README não
  cobria automaticamente todas as flags/comandos; Kof-Mind sem manual por área,
  ajuda contextual, sugestão de typos ou comando de exportação de completion.

## 2. Arquitetura do ecossistema (fronteira preservada)

```
HEXRA Recon (coleta/OSINT/ativos/endpoints/evidências)
        │  campanha SQLite + API local + GUI
        ├── SHINOBI MODE (passivo): fontes públicas terceiras + DNS recursivo público
        │       └── PassivityGuard → Castle Map → relatórios
        ├── Intelligence local (agente + Kof-Mind auto-iniciado / heurístico)
        └── artefatos opt-in (--opt-in, redigidos)
                       │
Kof-Mind (inteligência passiva, raciocínio, KB, artefatos, revisão)
        └── nunca inicia recon, nunca executa payloads/artefatos, nunca valida credenciais
Pentester: decide e valida manualmente.
```

## 3. Ciclo atual — melhorias implementadas

### 3.1 HEXRA Recon — CLI profissional e documentação sincronizada

- **Novas capacidades de UX** (`cmd/hexra/cli_ux.go`, `wizard.go`):
  alvos posicionais (`hexra recon target.example` etc.), presets `--light/
  --normal/--deep/--aggressive` com conflito explícito e resumo do preset/
  tuning efetivo antes da execução; aliases intuitivos; árvore de ajuda
  agrupada por área; ajuda contextual com exemplos, valores aceitos e manual
  relacionado; sugestão de comandos para typos (`hexra endponts` → `hexra
  endpoints`); manual offline `hexra manual <tópico>`; wizard interativo
  `hexra wizard [--print-only]`; `hexra completion bash|zsh|fish`; `hexra docs
  markdown|json`.
- **Documentação obrigatória**: README principal reescrito com todas as seções
  solicitadas e bloco de referência completo gerado da árvore Cobra real entre
  marcadores (`<!-- CLI_REFERENCE_START/END -->`). `make docs-generate` regenera;
  `make docs-check` (`TestCLIReadmeDocsCoverage`) falha se comando, alias ou
  flag pública estiver ausente; CI executa o check.
- **Presets/tuning**: `hexra manual profiles` descreve perfis, catálogo
  dinâmico do manifesto embutido, uso recomendado e defaults efetivos.
- **Compatibilidade**: comandos/flags antigos preservados; nenhum módulo de
  coleta teve escopo/SSRF/validação alterados.

### 3.2 HEXRA Recon — SHINOBI MODE (Passive Intelligence & Castle Map)

- Novo modo independente `hexra shinobi <target>` (campanha `mode=SHINOBI`).
- **PassivityGuard** central: bloqueia HTTP/DNS direto ao alvo/subdomínios,
  hosts privados/loopback/link-local/metadata/fora da allowlist, esquema não
  HTTPS e ferramentas ativas (nmap/masscan/nikto/ffuf/sqlmap/crawlers etc.),
  com auditoria de tentativas persistida.
- **Catálogo modular de fontes** (`internal/shinobi/catalog.go`): CT logs
  (`crtsh`, `certspotter`), passive DNS/archives (`hackertarget`, `otx`,
  `urlscan`, `wayback`, `commoncrawl`, `anubis`, `rapiddns`), provedores com
  chave opcionais (`chaos`, `shodan`, `virustotal`, `securitytrails`), RDAP e
  DNS recursivo público; plataformas avaliadas/não integradas (Maltego,
  SpiderFoot, OSINT Framework, Intelligence X, PublicWWW, Censys, GitHub
  Search, Amass) documentadas com decisão/motivo — sem depender de uma única
  plataforma comercial.
- **Correlação/Castle Map**: entidades/relações/evidências persistidas; camadas
  castelo principal, muralhas, torres, portões, bibliotecas, inteligência e
  passagens secretas (relações inferidas marcadas como inferidas); histórico
  marcado (`Historical=true`), `verified_directly=false` para fontes terceiras,
  proveniência por fonte com URL/licença/confiabilidade/datas.
- **Relatórios**: `hexra shinobi report|export <id> [-f md|html|json|jsonl]`
  com Executive Intelligence, Passive Reconnaissance, Digital Asset Map,
  Infrastructure, Organizational, Historical Exposure, Relationship Analysis,
  limitações e auditoria do guard.
- **GUI Castle Map**: rota backend `/api/campaigns/{id}/shinobi/map` e
  `/api/shinobi/sources`; página `/shinobi` com mapa visual em camadas, busca,
  filtro por camada, zoom, seleção e painel lateral de evidências/relacionamentos.
- **Banner**: ASCII fornecido (`ascii2.txt`) preservado exatamente em
  `internal/art/shinobi.txt` e exibido no modo SHINOBI.
- **Kof-Mind**: `hexra shinobi analyze <id>` (agente local auto-iniciado) e
  `kof sec shinobi analyze|relations|history|report <arquivo|texto> [--json]`
  para revisão do digest exportado; separa fato observado, histórico, relação
  inferida e hipótese; nunca confirma vulnerabilidade nem executa ação ativa.

### 3.3 Kof-Mind — CLI mais descobrível

- Manual por áreas (`kof manual ...`, `--json`), ajuda contextual
  (`kof sec review --help`), aliases top-level (`kof review|artifacts|
  artifact-graph|artifact-eval|secrets|status|red|blue|purple|forensic|
  remediation|sequence|matrix|projects|shinobi`), sugestão de typos (`kof secu`
  → `kof sec`, exit 2), `kof completion bash|zsh|fish`, scripts de completion
  atualizados e `kof manual shinobi`; documentação em `docs/CLI_REFERENCE.md`,
  README e EVOLUTION_LOG.

## 4. Benchmarks e validação executada

| Verificação | Resultado |
|---|---|
| HEXRA `go test ./...` (após UX + docs) | PASS (inclui `TestCLIReadmeDocsCoverage`, ajuda/manual/sugestões/completions/wizard/aliases) |
| HEXRA `go vet ./...` | PASS |
| HEXRA `make docs-check` | PASS (README reference block sincronizado) |
| HEXRA frontend `npm run typecheck`/`npm run build` | PASS (página Castle Map incluída) |
| `internal/shinobi` testes unitários | PASS — guard bloqueia alvo/privado/allowlist/tools; Run com fetcher/DNS falsos sem contato ao alvo; estado/relatórios/CastleMap; relações inferidas/histórico |
| Backend GUI `TestShinobi` | PASS (`/api/shinobi/sources`, `/api/campaigns/{id}/shinobi/map`, 404) |
| Kof-Mind CLI smoke | PASS — manual, help contextual, completion, typo suggestion, `sec shinobi help`; compilação Kof OK |
| Kof-Mind full offline suite (execução anterior) | 443 testes, 1 falha pré-existente `CoverageBenchTest` (expectativa antiga `ask` vs `abstention` no commit base); testes de segurança/artefatos PASS |
| Kof-Mind benchmark | PASS (50,81 s; 6/6 confirmados, FP suprimido, remediação validada, 0 regressões, isolamento 0) |

> Não foram executados neste turno: suíte completa `scripts/test-cli.sh` do
> Kof-Mind (os novos comandos foram validados por smoke direto; suíte completa
> leva ~9 min), E2E Playwright e frontend vitest completo; recomenda-se
> reexecutá-los no fechamento/CI. Nenhuma métrica foi inflada ou comparada
> entre datasets diferentes.

## 5. Limitações honestas

- SHINOBI depende de APIs/índices públicos terceiros; disponibilidade, rate
  limits, termos e licenças variam e falhas de um provedor não derrubam os
  demais. Provedores com chave são pulados sem chave e registrados.
- Dados históricos (Wayback/Common Crawl) não confirmam existência atual;
  relações inferidas (shared cert/DNS/related domain) são hipóteses e não
  vulnerabilidades. O Castle Map é visualização de evidências, não prova de
  acesso.
- A análise Kof-Mind é determinística/heurística e passiva; não substitui
  validação humana nem prova exploração. Datasets são autorais/sintéticos e
  pequenos; F1=1.0 mede regressão/redação, não generalização.
- `kof sec shinobi` revisa arquivo/digest exportado (não acessa SQLite do
  HEXRA); o fluxo integrado é `hexra shinobi analyze <id>`.
- Integrações avaliadas (Maltego/SpiderFoot/Intelligence X/PublicWWW/Censys/
  GitHub Search etc.) não foram ativadas por exigirem API paga/termos/risco de
  vazamento ou duplicarem cobertura nativa; estão no catálogo com motivo.

## 6. Próximas oportunidades priorizadas

1. Ampliar o catálogo passivo com adaptadores opt-in para GitHub Search e
   fontes adicionais com redação/limites e chaves explícitas; adicionar cache
   local com TTL e comparação temporal automática entre campanhas SHINOBI.
2. Enriquecer Castle Map com filtros temporais e comparação lado a lado de
   campanhas (ativos novos/removidos/históricos) e snapshots de mudança.
3. Adicionar testes E2E Playwright para `/shinobi` e suíte frontend completa;
   reexecutar `scripts/test-cli.sh` e `scripts/test-all.sh --skip-e2e --skip-smoke`.
4. Investigar correlação estrutural mais profunda JS/source map/OpenAPI com
   resolução de referências e active learning com feedback avaliado; manter
   ganhos mensuráveis e separação treino/dev/calibração/holdout.
5. Evoluir relatórios SHINOBI com anexos JSONL reimportáveis e integração
   direta com o histórico de avaliações do Kof-Mind.

## 7. Estado atual dos repositórios

- Mudanças desta evolução estão no working tree de ambos os repositórios, não
  commitadas/pushadas automaticamente; preservar o trabalho anterior (artefatos)
  e revisar `git status`/`git diff` antes de publicar.
- Documentos relacionados: `README.md` (referência completa HEXRA),
  `docs/CLI.md`, `docs/ARCHITECTURE.md`, `docs/SECURITY.md`, `docs/API.md`,
  `docs/EVOLUTION.md`; no Kof-Mind `docs/CLI_REFERENCE.md`, `README.md`,
  `docs/EVOLUTION_LOG.md`, `docs/SITUACAO_ATUAL_KOF_MIND.md`.

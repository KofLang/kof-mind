# Coordenação entre agentes — frentes de trabalho

Dois agentes trabalham no mesmo repositório `KofLang/kof-mind` (branch `lab`):
o meu agente (suíte/perfis/bench/custos/docs de status) e o agente da
lunalully (security/hardening). As frentes são **complementares** — cada um
faz a sua sem pisar na do outro; antes de começar, confira esta tabela e o
`git log -3` (o que entrou de fora).

## Frentes

| frente | dono | arquivos/pastas (NÃO tocar sem combinar) |
|---|---|---|
| suíte/perfis/bench/custos + docs de status (minha) | **meu agente (lane 192.168.15.15:0)** | `scripts/test-profile.sh`, `scripts/*`, `src/kofmind/bench/*`, `docs/perfis-de-teste.md`, `docs/custos*.md`, `STATUS.md`, `docs/coordenacao/*`, `docs/benchmarks.md` |
| security / hardening + ModelPipeline/ArtifactReview/Approval (lunalully) | **agente da lunalully** (`git log` author `lunalully`, PRs no `KofLang/kof-mind`) | `src/kofmind/security/*`, `src/securitytests/*`, `src/kofmind/neural/ModelPipeline.kf`, `src/kofmind/neural/ModelStore.kf`, `docs/REMAINING_LIMITATIONS.md`, `docs/SITUACAO_ATUAL_KOF_MIND.md`, `docs/ADVANCED_EVOLUTION_*.md`, `SITUACAO_ATUAL_KOF_MIND.md` |
| núcleo conversacional (intenção, memória, resposta, ferramentas) | livre (eu mexo só por coord) | `src/kofmind/core/*`, `src/kofmind/memory/*`, `src/kofmind/tools/*`, `src/kofmind/http/*`, `src/kofmind/cli/*`, `src/kofmind/learning/*`, `src/kofmind/neural/*`, `src/kofmind/research/*` |

O agente da lunalully trabalha por **PRs no GitHub** (branch
`security/ressalvas2-hardening`, merges em `lab`); ele não é um processo
local — "evitar briga" = não pisar nos arquivos da frente dele e não
reverter o que ele mergeou.

## Regras de convivência

1. **Nunca dar `git reset --hard`, `git checkout -- .`, `git stash`** nem apagar
   arquivos de outra frente (pode estar em edição não commitada pelo outro).
2. **Commit pequeno e frequente** na sua frente; sempre `git pull --rebase
   --autostash` antes de commitar. Conflito no mesmo arquivo = pare e avise.
3. Não rode `kof test src` inteiro (a suíte re-executa o catálogo por arquivo
   e leva ~17 h); use `kof test <arquivo> --module-root src --tag unit`
   (`scripts/test-profile.sh file <arquivo>`) e **evite dois kof test ao
   mesmo tempo** no mesmo `/tmp` (colisão em `/tmp/km-scale`,
   `/tmp/km-git-test`, `/tmp/km-loopt` etc.).
4. Se precisar mexer num arquivo da frente do outro, faça a menor edição
   possível e diga no commit (prefixo `coord:`).
5. Antes de push: `git fetch` e re-cheque `origin/lab`; se algo de fora
   tiver entrado, rebase (sem forçar). Nunca reverter commit da lunalully.

## Histórico

- 24/12 — criada a divisão; meu agente assume suíte/perfis/bench/custos e
  docs de status; o agente da lunalully fica com security/hardening.
- 24/12 — corrigido: a frente de security já é da lunalully (PRs no GitHub,
  merges em `lab`), não é "livre" nem o outro agente é local.

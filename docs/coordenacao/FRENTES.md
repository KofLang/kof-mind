# Coordenação entre agentes — frentes de trabalho

Dois agentes trabalham no mesmo repositório `KofLang/kof-mind` (branch `lab`).
Regra: cada um fica numa frente de arquivos diferente; antes de começar,
confira esta tabela e o `git log -3` (o último commit do outro agente).

## Frentes

| frente | dono | arquivos/pastas (NÃO tocar sem combinar) |
|---|---|---|
| suíte/perfis/bench/custos + docs de status | **agente A (eu, lane 192.168.15.15:0)** | `scripts/test-profile.sh`, `scripts/*`, `src/kofmind/bench/*`, `docs/perfis-de-teste.md`, `docs/custos*.md`, `STATUS.md`, `docs/coordenacao/*` |
| núcleo conversacional (intenção, memória, resposta, ferramentas) | **agente B (o outro)** | `src/kofmind/core/*`, `src/kofmind/memory/*`, `src/kofmind/tools/*`, `src/kofmind/http/*`, `src/kofmind/cli/*`, `src/kofmind/learning/*`, `src/kofmind/neural/*`, `src/kofmind/research/*` |
| security | ninguém ativo agora | `src/kofmind/security/*`, `src/securitytests/*` |

## Regras de convivência

1. **Nunca dar `git reset --hard`, `git checkout -- .`, `git stash`** nem apagar
   arquivos de outra frente (pode estar em edição não commitada pelo outro).
2. **Commit pequeno e frequente** na sua frente; sempre `git pull --rebase
   --autostash` antes de commitar. Conflito no mesmo arquivo = pare e avise.
3. Não rode `kof test src` (a suíte inteira travou 8 h por outro agente em
   execução paralela); use `kof test <arquivo> --module-root src --tag unit`
   e **evite dois kof test ao mesmo tempo** no mesmo `/tmp` (colisão em
   `/tmp/km-scale`, `/tmp/km-git-test`, `/tmp/km-loopt` etc.).
4. Se precisar mexer num arquivo da outra frente, faça a menor edição possível
   e diga no commit (prefixo `coord:`).
5. Antes de push: `git fetch` e re-cheque `origin/lab`; se o outro agente
   tiver pushado, rebase (sem forçar).

## Histórico

- 24/12 — criada a divisão; agente A assume suíte/quali/docs, agente B fica
  com o núcleo conversacional.

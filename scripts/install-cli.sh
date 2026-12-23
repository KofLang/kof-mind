#!/usr/bin/env bash
# Instala a CLI simplificada do Kof-Mind no perfil do usuário.
# - Cria symlink ~/.local/bin/kof -> <repo>/bin/kof
# - Instala autocomplete Bash, Zsh e Fish (diretórios sobrescrevíveis)
# - Não altera o runtime Kof 0.8.1 nem o estado em ~/.kofmind.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BIN_DIR="${KOFMIND_CLI_BIN_DIR:-$HOME/.local/bin}"
COMP_DIR="${KOFMIND_CLI_COMPLETION_DIR:-$HOME/.local/share/bash-completion/completions}"
ZSH_COMP_DIR="${KOFMIND_CLI_ZSH_COMPLETION_DIR:-$HOME/.local/share/zsh/site-functions}"
FISH_COMP_DIR="${KOFMIND_CLI_FISH_COMPLETION_DIR:-$HOME/.config/fish/completions}"

if [ ! -f "$ROOT/bin/kof" ] || [ ! -f "$ROOT/src/Main.kf" ]; then
  echo "erro: execute a partir do repositório Kof-Mind (não encontrei bin/kof e src/Main.kf)" >&2
  exit 1
fi
mkdir -p "$BIN_DIR" "$COMP_DIR" "$ZSH_COMP_DIR" "$FISH_COMP_DIR"
ln -sfn "$ROOT/bin/kof" "$BIN_DIR/kof"
chmod +x "$ROOT/bin/kof" "$ROOT/scripts/test-cli.sh" 2>/dev/null || true
if [ -f "$ROOT/scripts/kof-completion.bash" ]; then
  cp "$ROOT/scripts/kof-completion.bash" "$COMP_DIR/kof"
fi
if [ -f "$ROOT/scripts/kof-completion.zsh" ]; then
  cp "$ROOT/scripts/kof-completion.zsh" "$ZSH_COMP_DIR/_kof"
fi
if [ -f "$ROOT/scripts/kof-completion.fish" ]; then
  cp "$ROOT/scripts/kof-completion.fish" "$FISH_COMP_DIR/kof.fish"
fi

echo "Kof-Mind CLI instalada:"
echo "  wrapper      : $BIN_DIR/kof -> $ROOT/bin/kof"
echo "  bash complete: $COMP_DIR/kof"
echo "  zsh complete : $ZSH_COMP_DIR/_kof"
echo "  fish complete: $FISH_COMP_DIR/kof.fish"
echo
echo "Certifique-se de que '$BIN_DIR' está no PATH (antes de qualquer outro 'kof')."
case ":$PATH:" in
  *":$BIN_DIR:"*)
    echo "OK: '$BIN_DIR' já está no PATH desta sessão."
    ;;
  *)
    echo "Nesta sessão execute: export PATH=\"$BIN_DIR:\$PATH\""
    echo "Em shells de login, ~/.profile normalmente já adiciona ~/.local/bin."
    ;;
esac
echo
echo "Teste:"
echo "  kof sec help"
echo "  kof sec status"
echo "  kof sec secrets \"password = exemplo\""
echo "  kof ask \"GET /api/users 401\\nparam id=2 user_id\""
echo "  kof run src/Main.kf --security status disposable-vulnapp   # CLI antigo preservado"

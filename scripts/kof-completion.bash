# Bash completion para o wrapper kof do Kof-Mind.
# Instalado por scripts/install-cli.sh em
# ~/.local/share/bash-completion/completions/kof.

_kof_mind_projects() {
  local base="${KOFMIND_HOME:-$HOME/.kofmind}/security/projects"
  local p
  printf '%s\n' "disposable-vulnapp"
  if [ -d "$base" ]; then
    for p in "$base"/*; do
      [ -d "$p" ] || continue
      basename "$p"
    done
  fi
}

_kof_mind_complete() {
  local cur prev words cword
  COMPREPLY=()
  cur="${COMP_WORDS[COMP_CWORD]}"
  prev=""
  if [ "$COMP_CWORD" -gt 0 ]; then
    prev="${COMP_WORDS[COMP_CWORD-1]}"
  fi
  case "$prev" in
    --project)
      COMPREPLY=( $(compgen -W "$(_kof_mind_projects)" -- "$cur") )
      return 0
      ;;
    --provider)
      COMPREPLY=( $(compgen -W "auto kofmind heuristic" -- "$cur") )
      return 0
      ;;
    --format)
      COMPREPLY=( $(compgen -W "text json md" -- "$cur") )
      return 0
      ;;
  esac
  if [ "$COMP_CWORD" -eq 1 ]; then
    COMPREPLY=( $(compgen -W "sec ask analyze diff jwt learn train research policy bench benchmark eval report lab test help version run build serve check --runtime" -- "$cur") )
    return 0
  fi
  if [ "${COMP_WORDS[1]}" = "sec" ] && [ "$COMP_CWORD" -eq 2 ]; then
    COMPREPLY=( $(compgen -W "status recon red blue purple forensic remediation learn train research policy policy-history policy-rollback secrets sequence matrix projects eval benchmark help" -- "$cur") )
    return 0
  fi
  if [ "${COMP_WORDS[1]}" = "sec" ] && [ "$COMP_CWORD" -eq 3 ] && [ "${COMP_WORDS[2]}" = "policy" ]; then
    COMPREPLY=( $(compgen -W "history rollback" -- "$cur") )
    return 0
  fi
  if [ "${COMP_WORDS[1]}" = "sec" ] && [ "$COMP_CWORD" -eq 4 ] && [ "${COMP_WORDS[2]}" = "policy" ] && [ "${COMP_WORDS[3]}" = "rollback" ]; then
    COMPREPLY=( $(compgen -W "1 2 3 4 5" -- "$cur") )
    return 0
  fi
  if [ "${COMP_WORDS[1]}" = "lab" ] && [ "$COMP_CWORD" -eq 2 ]; then
    COMPREPLY=( $(compgen -W "status recon red blue purple forensic remediation help" -- "$cur") )
    return 0
  fi
  if [ "${COMP_WORDS[1]}" = "report" ] && [ "$COMP_CWORD" -eq 2 ]; then
    COMPREPLY=( $(compgen -W "technical executive" -- "$cur") )
    return 0
  fi
  if [ "${COMP_WORDS[1]}" = "sec" ] && [ "$COMP_CWORD" -eq 3 ] && [ "${COMP_WORDS[2]}" != "help" ] && [ "${COMP_WORDS[2]}" != "benchmark" ] && [ "${COMP_WORDS[2]}" != "eval" ]; then
    COMPREPLY=( $(compgen -W "$(_kof_mind_projects)" -- "$cur") )
    return 0
  fi
  if [ "$cur" = "-" ] || [[ "$cur" == --* ]]; then
    COMPREPLY=( $(compgen -W "--json --quiet --format --project" -- "$cur") )
  else
    COMPREPLY=( $(compgen -f -- "$cur") )
  fi
  return 0
}

complete -F _kof_mind_complete kof

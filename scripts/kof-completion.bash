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
    COMPREPLY=( $(compgen -W "sec ask analyze diff jwt learn train research policy bench benchmark eval report lab test help manual analysts shinobi ecosystem finding-reviewer relationship-analyst api-analyst javascript-analyst vulnerability-analyst historical-analyst report-analyst confidence-calibrator man completion status red blue purple forensic remediation secrets review artifacts artifact artifact-graph artifact-eval sequence matrix projects version run build serve check --runtime" -- "$cur") )
    return 0
  fi
  if [ "${COMP_WORDS[1]}" = "sec" ] && [ "$COMP_CWORD" -eq 2 ]; then
    COMPREPLY=( $(compgen -W "status recon red blue purple forensic remediation learn train research policy policy-history policy-rollback secrets review artifacts artifact artifact-graph artifact-eval sequence matrix projects eval benchmark manual help" -- "$cur") )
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
  if [ "${COMP_WORDS[1]}" = "manual" ] && [ "$COMP_CWORD" -eq 2 ]; then
    COMPREPLY=( $(compgen -W "overview security artifacts analysts shinobi ecosystem finding-reviewer relationship-analyst api-analyst javascript-analyst vulnerability-analyst historical-analyst report-analyst confidence-calibrator secrets reasoning research learning training evaluation benchmark memory reports api legacy examples completion env" -- "$cur") )
    return 0
  fi
  if [ "${COMP_WORDS[1]}" = "sec" ] && [ "${COMP_WORDS[2]}" = "manual" ] && [ "$COMP_CWORD" -eq 3 ]; then
    COMPREPLY=( $(compgen -W "overview security artifacts analysts shinobi ecosystem finding-reviewer relationship-analyst api-analyst javascript-analyst vulnerability-analyst historical-analyst report-analyst confidence-calibrator secrets reasoning research learning training evaluation benchmark memory reports api legacy examples completion env" -- "$cur") )
    return 0
  fi
  if [ "${COMP_WORDS[1]}" = "completion" ] && [ "$COMP_CWORD" -eq 2 ]; then
    COMPREPLY=( $(compgen -W "bash zsh fish" -- "$cur") )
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
    COMPREPLY=( $(compgen -W "--json --quiet --format --project --opt-in --asset --provider" -- "$cur") )
  else
    COMPREPLY=( $(compgen -f -- "$cur") )
  fi
  return 0
}

complete -F _kof_mind_complete kof

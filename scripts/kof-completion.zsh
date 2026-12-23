#compdef kof
# Zsh completion para o wrapper kof do Kof-Mind (instalado por scripts/install-cli.sh).

_kof_mind_projects() {
  local base="${KOFMIND_HOME:-$HOME/.kofmind}/security/projects"
  local -a projects
  projects=(disposable-vulnapp)
  if [[ -d "$base" ]]; then
    local d
    for d in "$base"/*(N/); do
      projects+=("${d:t}")
    done
  fi
  print -l -- $projects
}

_kof() {
  local -a commands sec_commands lab_commands formats
  commands=(
    'sec:Comandos de seguranca e laboratorio'
    'ask:Analise passiva de contexto/requisicao'
    'analyze:Analise completa do laboratorio (RED_TEAM)'
    'diff:Diferencial entre duas respostas HTTP'
    'jwt:Analise local de JWT'
    'learn:Respostas de aprendizagem'
    'train:Ciclo de auto-treinamento'
    'research:Pesquisa para a Knowledge Base'
    'policy:Resumo da politica de triagem'
    'bench:SecurityBenchmark em copia descartavel'
    'eval:Avaliacao com metricas'
    'report:Relatorios tecnico/executivo'
    'lab:Comandos do laboratorio'
    'test:Suite de testes'
    'help:Ajuda da CLI simplificada'
    'manual:Manual integrado por topicos'
    'shinobi:Revisao passiva de Shinobi/Castle Map'
    'analysts:Analistas especializados passivos (finding/relationship/API/JS/vuln/history/report/calibration)'
    'completion:Exporta autocompletar bash/zsh/fish'
    'status:Status do motor'
    'red:RED_TEAM'
    'blue:BLUE_TEAM'
    'purple:PURPLE_TEAM'
    'forensic:FORENSICS'
    'remediation:Hardening e reteste'
    'secrets:Secret Intelligence passivo'
    'review:Revisao universal de artefatos'
    'artifacts:Revisao universal de artefatos'
    'artifact-graph:Grafo de artefatos do projeto'
    'artifact-eval:Avaliacao de artefatos'
    'sequence:Sequencia de requisicoes'
    'matrix:Matriz de autorizacao'
    'projects:Projetos persistidos'
    'version:Versao do runtime Kof'
  )
  sec_commands=(
    'status:Status do motor/KB/politica'
    'recon:Inventario passivo do laboratorio'
    'red:RED_TEAM'
    'blue:BLUE_TEAM'
    'purple:PURPLE_TEAM'
    'forensic:FORENSICS'
    'remediation:Hardening + reteste'
    'learn:Respostas de aprendizagem'
    'train:Auto-treinamento'
    'research:Pesquisa CWE/Wikipedia'
    'policy:Politica de triagem'
    'policy-history:Historico de versoes da politica'
    'policy-rollback:Restaurar snapshot da politica'
    'secrets:Secret Intelligence passivo'
    'sequence:Analise de sequencia de requisicoes'
    'matrix:Matriz de autorizacao multi-identidade'
    'projects:Projetos com estado persistido'
    'eval:Avaliacao'
    'benchmark:SecurityBenchmark'
    'manual:Manual por area'
    'review:Revisao universal de artefatos'
    'artifacts:Revisao universal de artefatos'
    'artifact-graph:Grafo de artefatos'
    'artifact-eval:Avaliacao de artefatos'
    'help:Ajuda'
  )
  lab_commands=(status recon red blue purple forensic remediation help)
  formats=(text json md)
  manual_topics=(overview security artifacts analysts shinobi secrets reasoning research learning training evaluation benchmark memory reports api legacy examples completion env)
  shells=(bash zsh fish)

  _arguments -C \
    '--json[Saida JSON]' \
    '--quiet[Sem linha de tempo]' \
    '--format[Formato de saida]:format:($formats)' \
    '--project[Projeto alvo]:project:($(_kof_mind_projects))' \
    '1:command:->cmd' \
    '*::arg:->args'

  case $state in
    cmd)
      _describe 'command' commands
      ;;
    args)
      case $words[1] in
        sec)
          if [[ $CURRENT -eq 2 ]]; then
            _describe 'sec command' sec_commands
          elif [[ $words[2] == policy && $CURRENT -eq 3 ]]; then
            _values 'policy action' history rollback
          elif [[ $words[2] == manual && $CURRENT -eq 4 ]]; then
            _values 'manual topic' $manual_topics
          else
            _values 'project' $(_kof_mind_projects)
            _files
          fi
          ;;
        lab)
          if [[ $CURRENT -eq 2 ]]; then
            compadd -- $lab_commands
          else
            _values 'project' $(_kof_mind_projects)
          fi
          ;;
        manual|man)
          _values 'manual topic' $manual_topics
          ;;
        completion|completions|autocomplete)
          _values 'shell' $shells
          ;;
        ask|jwt|research|secrets|sequence|matrix)
          _files
          ;;
        *)
          _values 'project' $(_kof_mind_projects)
          _files
          ;;
      esac
      ;;
  esac
}

compdef _kof kof

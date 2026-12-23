# Fish completion para o wrapper kof do Kof-Mind (instalado por scripts/install-cli.sh).

function __kof_projects
    echo disposable-vulnapp
    set -l base (set -q KOFMIND_HOME; and echo $KOFMIND_HOME; or echo $HOME/.kofmind)/security/projects
    if test -d $base
        for d in $base/*/
            test -d $d; and basename $d
        end
    end
end

complete -c kof -f
complete -c kof -n '__fish_use_subcommand' -a 'sec' -d 'Seguranca e laboratorio'
complete -c kof -n '__fish_use_subcommand' -a 'ask' -d 'Analise passiva de contexto'
complete -c kof -n '__fish_use_subcommand' -a 'analyze' -d 'Analise completa do laboratorio'
complete -c kof -n '__fish_use_subcommand' -a 'diff' -d 'Diferencial HTTP'
complete -c kof -n '__fish_use_subcommand' -a 'jwt' -d 'Analise local de JWT'
complete -c kof -n '__fish_use_subcommand' -a 'learn train research policy bench benchmark eval report lab test help manual analysts shinobi man completion status red blue purple forensic remediation secrets review artifacts artifact artifact-graph artifact-eval sequence matrix projects version' -d 'Comandos Kof-Mind/runtime'

complete -c kof -n '__fish_seen_subcommand_from sec; and not __fish_seen_subcommand_from status recon red blue purple forensic remediation learn train research policy policy-history policy-rollback secrets sequence matrix projects eval benchmark help' -a 'status' -d 'Status'
complete -c kof -n '__fish_seen_subcommand_from sec; and not __fish_seen_subcommand_from status recon red blue purple forensic remediation learn train research policy policy-history policy-rollback secrets sequence matrix projects eval benchmark help' -a 'recon red blue purple forensic remediation'
complete -c kof -n '__fish_seen_subcommand_from sec; and not __fish_seen_subcommand_from status recon red blue purple forensic remediation learn train research policy policy-history policy-rollback secrets sequence matrix projects eval benchmark help' -a 'learn train research'
complete -c kof -n '__fish_seen_subcommand_from sec; and not __fish_seen_subcommand_from status recon red blue purple forensic remediation learn train research policy policy-history policy-rollback secrets sequence matrix projects eval benchmark help' -a 'policy' -d 'Politica de triagem'
complete -c kof -n '__fish_seen_subcommand_from sec; and not __fish_seen_subcommand_from policy status recon red blue purple forensic remediation learn train research policy-history policy-rollback secrets sequence matrix projects eval benchmark help' -a 'policy-history policy-rollback'
complete -c kof -n '__fish_seen_subcommand_from sec; and not __fish_seen_subcommand_from status recon red blue purple forensic remediation learn train research policy policy-history policy-rollback secrets sequence matrix projects eval benchmark help' -a 'secrets' -d 'Secret Intelligence passivo'
complete -c kof -n '__fish_seen_subcommand_from sec; and not __fish_seen_subcommand_from status recon red blue purple forensic remediation learn train research policy policy-history policy-rollback secrets sequence matrix projects eval benchmark help' -a 'sequence matrix projects'
complete -c kof -n '__fish_seen_subcommand_from sec; and not __fish_seen_subcommand_from status recon red blue purple forensic remediation learn train research policy policy-history policy-rollback secrets sequence matrix projects eval benchmark help' -a 'eval benchmark help'
complete -c kof -n '__fish_seen_subcommand_from policy; and __fish_seen_subcommand_from sec' -a 'history rollback' -d 'Acao da politica'

complete -c kof -n '__fish_seen_subcommand_from status policy learn train red blue purple forensic remediation sequence matrix secrets' -a '(__kof_projects)' -d 'Projeto'
complete -c kof -n '__fish_seen_subcommand_from report' -a 'technical executive' -d 'Tipo de relatorio'
complete -c kof -n '__fish_seen_subcommand_from lab' -a 'status recon red blue purple forensic remediation help'

complete -c kof -l json -d 'Saida JSON'
complete -c kof -l quiet -d 'Sem linha de tempo'
complete -c kof -l format -x -a 'text json md' -d 'Formato de saida'
complete -c kof -l project -x -a '(__kof_projects)' -d 'Projeto alvo'
complete -c kof -n '__fish_seen_subcommand_from ask diff jwt research secrets sequence matrix policy' -F

# Atualizacao UX: manual, completion, artifacts e aliases
complete -c kof -n '__fish_seen_subcommand_from manual; and not __fish_seen_subcommand_from overview security artifacts analysts shinobi secrets reasoning research learning training evaluation benchmark memory reports api legacy examples completion env' -a 'overview security artifacts analysts shinobi secrets reasoning research learning training evaluation benchmark memory reports api legacy examples completion env' -d 'Topico do manual'
complete -c kof -n '__fish_seen_subcommand_from completion completions autocomplete' -a 'bash zsh fish' -d 'Shell'
complete -c kof -n '__fish_seen_subcommand_from sec; and not __fish_seen_subcommand_from manual' -a 'manual review artifacts artifact artifact-graph artifact-eval' -d 'Artefatos/manual'
complete -c kof -n '__fish_seen_subcommand_from sec; and __fish_seen_subcommand_from manual' -a 'overview security artifacts analysts shinobi secrets reasoning research learning training evaluation benchmark memory reports api legacy examples completion env' -d 'Topico do manual'
complete -c kof -l opt-in -d 'Opt-in explicito para revisao de artefatos'
complete -c kof -l asset -d 'Rotulo do artefato'
complete -c kof -l provider -x -a 'auto kofmind heuristic' -d 'Provider de inteligencia'

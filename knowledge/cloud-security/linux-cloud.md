# Linux e Cloud Security
## Superficie local
Processos, permissoes, servicos, arquivos de configuracao, cron, chaves e logs. Escalada local comeca por enumeracao autorizada e revisao de misconfiguracoes.
## Metadata de nuvem
Endpoints como 169.254.169.254 sao destinos SSRF criticos e devem ser bloqueados por padrao em scanners. Nunca consultar metadata fora de laboratorio autorizado.
## Defesa
Minimo privilegio, rotacao de segredos, logs centralizados e alertas para alteracoes de configuracao.

# Padroes de investigacao derivados dos laboratorios locais

## Reconhecimento e exposicao de artefatos
Host/vhost fuzzing por diferenca de tamanho/redirect, headers e robots.txt;
arquivos expostos como `.git`, backups/zip, source maps, `.env` e configs;
paineis administrativos e APIs documentadas. Correlacionar artefato exposto com
endpoint e credencial candidata; nunca reproduzir segredos completos.

## Entrada e execucao
SQL/NoSQL injection por erro, UNION, tempo ou operadores; XSS armazenado com bot
e sequestro de sessao; SSTI em Twig/Jinja/EJS/templates; XXE OOB com filtros
PHP; LFI/path traversal, poisoning de log e RFI; command injection por nome de
arquivo/parametro; upload irrestrito com bypass de extensao (incluindo `.phar`)
e gravacao em webroot; desserializacao PHP/Java/H2/Python.

## Sessao, autorizacao e logica
JWT sem validacao/alg none, cookies sem HttpOnly/Secure/SameSite, CSRF,
mass assignment (`role`/`newrole`), IDOR/BOLA por identificador de objeto,
BFLA em rotas administrativas, logica de negocio e corrida. Comparar sempre
duas identidades autorizadas e anonimo; exigir titularidade/papel esperado.

## Infraestrutura, segredos e encadeamento
SSRF para servicos internos e metadata cloud; Redis/ActiveMQ/gerenciadores
expostos; credenciais em configs, PCAPs, `.gitconfig` e bundles; Docker group,
chroot/privileged, SUID/capabilities, PATH/library hijacking e cron wildcard.
Cada elo deve ser registrado como observacao/hipotese com evidencia redigida,
impacto potencial, informacoes faltantes e teste manual em copia descartavel.

## Evidencia, hipotese e validacao manual (laboratorio Docker)
Em treinamento de laboratorio Docker, cada cenario deve produzir evidencia
sanitizada, hipotese, condicao de reproducao e recomendacao de validacao manual
para o pentester; o Kof-Mind nao executa a cadeia. Registrar tambem
comportamento legitimo e explicacoes alternativas para reduzir falsos positivos.
Referencias: OWASP WSTG, MITRE CWE, PortSwigger Web Security Academy e registros
de smoke-test dos laboratorios locais HC.

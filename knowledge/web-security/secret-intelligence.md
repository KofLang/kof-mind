# Secret Intelligence: segredos, chaves e credenciais

## Escopo passivo e fronteira
O Kof-Mind analisa artefatos ja coletados pelo HEXRA/pentester (codigo, logs,
respostas, bundles, configuracoes) e produz candidatos a segredo com evidencia
redigida. Nao testa credenciais, nao acessa servicos, nao executa ferramentas
ofensivas e nao confirma que um segredo e valido.

## Classes de segredo
Revisar chaves privadas PEM/PKCS8, credenciais de nuvem (AWS/GCP/Azure),
tokens de API com prefixo conhecido (GitHub, Slack, Stripe, Google), JWT de
sessao, senhas/tokens atribuidos em JSON/env/YAML e credenciais embutidas em
URLs. CWE-798 cobre uso de credenciais hardcoded; NIST SP 800-57 orienta ciclo
de vida e rotacao de chaves.

## Chave publica nao e segredo
Chaves publicas PEM (BEGIN PUBLIC KEY), certificados X.509, chaves publicas SSH
(ssh-rsa/ssh-ed25519/ecdsa-sha2) e JWK publico sem parametro privado `d` sao
material publico e nao devem gerar alerta de segredo. Confundir chave publica
com privada gera falso positivo e ruido operacional.

## Placeholders e referencias
Valores como `${VAR}`, `process.env.X`, `os.environ`, `<your_token>`,
`changeme`, `example`, `redacted` e `vault:` sao referencias/placeholders, nao
segredos literais. O scanner deve registra-los como ignorados, nao como achado.

## Redacao e validacao manual
Relatorios nunca devem reproduzir o valor completo: exibir apenas prefixo/sufixo
curtos, tamanho e localizacao, ou hash truncado para deduplicacao. A validacao e
manual pelo proprietario/escopo: confirmar titularidade, escopos e exposicao,
revogar/rotacionar se real e revisar logs. Ferramentas como gitleaks/trufflehog
podem apoiar revisao de historico Git apenas em copia local autorizada; nunca
enviar o segredo para servicos de terceiros.

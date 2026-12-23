# Authentication, Session Management e Access Control

## Autenticacao e sessao
Verificar forca de politicas, enumeracao de usuarios, forca bruta/rate limit,
MFA, recuperacao de senha e fixacao/rotacao de sessao (CWE-287, CWE-384).
Cookies devem usar HttpOnly, Secure, SameSite adequado, expiracao coerente e
rotacao apos login/logout (RFC 6265). JWT/OAuth exigem validacao de assinatura,
alg, exp, aud, iss e nonce; nunca confiar em claims sem verificacao.

## Controle de acesso (BOLA/BFLA/IDOR)
Autorizacao deve ser verificada no servidor por objeto e por funcao, usando o
usuario autenticado como fonte de verdade e nao ids/papeis enviados pelo
cliente (CWE-639, OWASP API Top 10). Teste seguro: duas contas autorizadas,
comparar respostas no mesmo endpoint e confirmar titularidade dos dados.
Diferenca de status/campos e hipotese ate reproducao controlada.

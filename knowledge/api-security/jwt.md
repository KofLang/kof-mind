# JSON Web Token
## Estrutura
Tres segmentos base64url: header, payload, assinatura. Header declara alg/kid; payload traz claims (sub, iss, aud, exp, iat, escopo); assinatura protege integridade.
## Sinais de risco
alg none aceito; segredo fraco; ausencia de verificacao de exp/aud/iss; confiar em claims para autorizacao sem consultar estado; jwk/jku apontando para chave externa.
## Validacao
Decodificar sem expor token em relatorio; testar em laboratorio expiracao, alteracao de payload e troca de algoritmo. Nunca usar token real em ferramentas externas.

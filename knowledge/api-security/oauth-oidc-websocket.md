# OAuth 2.0/OIDC e WebSocket Security

## OAuth 2.0 e OpenID Connect
Fluxos Authorization Code com PKCE sao preferiveis para clientes publicos;
implicit e password sao legados. Riscos: redirect_uri sem allowlist exata,
state ausente (CSRF de login), scope amplo, tokens em URL/historico, mix-up
de provedores, validacao incompleta de ID token (iss, aud, exp, nonce, assinatura).
Validacao: laboratorio com provedor local; revisar parametros e respostas sem
usar credenciais reais. Mitigacao: allowlist exata, PKCE, state/nonce, rotacao,
validacao de claims e audiencia.

## WebSocket Security
Upgrade HTTP para ws/wss herda cookies/Origins e frequentemente nao aplica
checagem de autorizacao por mensagem. Riscos: Origin ausente, mensagens sem
autenticacao, cross-site WebSocket hijacking, injecao em campos. Validacao:
mapear handshake e mensagens em laboratorio; testar Origin e autorizacao por
acao; no HEXRA WebSocket fica UNVERIFIED e nao e sondado ativamente.

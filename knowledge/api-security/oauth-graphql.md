# OAuth/OIDC, GraphQL e Mass Assignment
## OAuth/OIDC
Validar redirect_uri exato, estado/nonce, PKCE, escopos e troca de codigo. Tokens de acesso nao devem vazar em URL/logs.
## GraphQL
Introspeccao pode expor schema; queries profundas causam consumo; autorizacao deve ser por campo/objeto, nao apenas por rota. Testar limites de profundidade e campos sensiveis.
## Mass Assignment
Servidor aceita campos nao previstos no modelo (role, is_admin, saldo). Comparar schema/documentacao com comportamento; exigir efeito observavel em laboratorio.

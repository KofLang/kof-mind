# Artefatos de API: OpenAPI, GraphQL, HAR e HTTP

## OpenAPI e Swagger
Documentos OpenAPI/Swagger descrevem paths, metodos, parametros, esquemas de seguranca e servidores. Revisar exposicao publica de documentacao administrativa, operacoes sem security scheme, servidores internos e autenticacao por endpoint. Declarar securitySchemes nao prova que o servidor aplica autorizacao; confirmar com testes autorizados e evidencia de resposta.

## GraphQL
Schema GraphQL expoe tipos, queries, mutations, campos sensiveis e adminSecret. Revisar introspeccao habilitada em producao, ausencia de limites de profundidade/custo, autorizacao por campo e mutations de reset/senha sem controles. Documentacao publica intencional e alternativa benigna frequente; nao assumir exposicao por nome de campo.

## HAR, mensagens HTTP e cabecalhos sensiveis
Arquivos HAR e mensagens HTTP capturadas podem conter Authorization, Cookie, Set-Cookie, x-api-key e tokens em URL/corpo. Tratar headers sensiveis como segredo CANDIDATE (validated=false), redigir valores em saida/historico/grafo e correlacionar URL/metodo a endpoints sem reproduzir credenciais. Revisar tambem CORS permissivo, redirects, status e parametros.

## Relacao com API Top 10
Correlacionar operacoes de API a BOLA/BFLA (A01), autenticacao quebrada (A02), consumo de objetos/recursos (A03), consumo ilimitado (A04), BFLA de funcao (A05), negocio (A06), SSRF (A07), misconfiguration (A08), inventario (A09) e consumo inseguro de APIs (A10). Cada relacao deve citar arquivo/caminho e evidencia favoravel/contraria.

## Referencias
- OWASP API Security Top 10: https://owasp.org/www-project-api-security/
- OpenAPI Specification Security: https://swagger.io/docs/specification/authentication/
- GraphQL Security: https://graphql.org/learn/security/
- HAR 1.2 Specification: http://www.softwareishard.com/blog/har-12-spec/
- RFC 9110 HTTP Semantics: https://www.rfc-editor.org/rfc/rfc9110
- OWASP REST Security Cheat Sheet: https://cheatsheetseries.owasp.org/cheatsheets/REST_Security_Cheat_Sheet.html

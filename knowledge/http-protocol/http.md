# HTTP Protocol Intelligence
## Leitura de mensagens
Uma requisicao contem metodo, alvo, versao, cabecalhos e corpo; resposta contem status, cabecalhos e corpo. Compare status, Content-Type, tamanho, cabecalhos relevantes e corpo por hash/diff.
## Cabecalhos e cookies
Set-Cookie: atributos HttpOnly, Secure, SameSite, Path, Domain, Expires/Max-Age. CORS: Access-Control-Allow-Origin combinado com Allow-Credentials. Cache: Cache-Control, Vary, Age; respostas autenticadas nao devem ser cacheadas publicamente.
## Diferencas e limites
Metodos diferentes e diferencas entre respostas nao provam falha; formule hipoteses e testes controlados. Request smuggling e cache poisoning sao topicos avancados que exigem laboratorio dedicado e autorizacao especifica.

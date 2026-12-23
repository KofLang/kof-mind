# OWASP API Security Top 10
## BOLA e BFLA
BOLA (API1) e falha de autorizacao em nivel de objeto: o identificador vem do cliente e o servidor nao compara o usuario autenticado com o dono. BFLA (API5) e falha em nivel de funcao: usuario comum acessa operacao administrativa.
## Autenticacao, fluxo e inventario
API2 falhas de autenticacao; API3 exposicao excessiva de dados; API4 consumo irrestrito de recursos; API6 acesso a fluxos sensiveis; API7 SSRF; API8 configuracao; API9 inventario/versoes antigas; API10 consumo inseguro de APIs de terceiros.
## Validacao
Testes diferenciais com duas contas e papeis distintos; comparar status, corpo e efeitos colaterais. Nao declarar falha apenas por existencia de campo sensivel no schema.

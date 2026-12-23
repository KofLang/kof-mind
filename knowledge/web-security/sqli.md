# SQL Injection
## Mecanismo
Entrada do usuario altera a estrutura da consulta SQL por concatenacao. Consultas parametrizadas separam codigo de dados.
## Sinais
Concatenacao de variavel em SELECT/INSERT/UPDATE/DELETE; erros de banco expostos; mudanca de quantidade de resultados com metacaracteres.
## Validacao controlada
Comparar consulta normal com variacao contendo aspa/metacaracter em laboratorio. Confirmar apenas quando houver efeito observavel reproduzivel (mudanca de resultado, erro consistente ou diferenca de tempo controlada). Nao extrair dados reais.

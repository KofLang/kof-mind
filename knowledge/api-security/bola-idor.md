# BOLA, BFLA e IDOR
## Diferenca
IDOR e termo historico para referencia direta insegura a objeto; BOLA e a categoria de API equivalente. BFLA trata funcoes/rotas administrativas.
## Passos de investigacao
1. Inventariar objetos e identificadores (numeros, UUIDs, slugs, campos aninhados).
2. Executar o mesmo request com usuario A e B autorizados.
3. Comparar status, tamanho, campos e efeitos no estado.
4. Verificar se a operacao administrativa pode ser chamada por papel comum.
## Limites
UUID dificil de adivinhar nao e controle de acesso; resposta 403 uniforme pode esconder efeito colateral; confirmar com evidencia de acesso ou mudanca.

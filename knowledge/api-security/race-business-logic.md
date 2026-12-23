# Race Conditions e Business Logic Flaws

## Business logic (CWE-840)
Fluxos de compra, cupom, saldo, convite, recuperacao de senha e limites de
uso podem ser abusados sem falha tecnica classica. Sinais: etapa pulada,
preco/quantidade controlados pelo cliente, limite por usuario mas nao por
recurso, reuso de token. Validacao: desenhar o fluxo esperado e testar em
laboratorio com dados descartaveis; registrar cada passo e efeito colateral.

## Race conditions (CWE-362)
Janela entre verificacao e uso (TOCTOU) em resgates, transferencias, cupons,
uploads e limites. Sinais: contadores inconsistentes, estados duplicados,
respostas concorrentes diferentes. Validacao: apenas em copia descartavel e
com autorizacao, enviando requisicoes concorrentes limitadas e medindo efeitos;
nunca contra sistemas de terceiros.

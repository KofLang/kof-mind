# Cross-Site Scripting
## Contexto e tipos
XSS ocorre quando dados nao confiaveis entram no HTML/JS/CSS sem contexto de codificacao adequado. Refletido vem da requisicao; armazenado persiste no servidor; DOM vem de fontes client-side.
## Sinais em codigo e resposta
Reflexo direto de parametro em HTML sem escape; uso de innerHTML com dado de URL; templates sem escape. Em resposta, procure o payload refletido literalmente e cabecalho Content-Type HTML.
## Validacao e limites
Use payload inofensivo de laboratorio (por exemplo marcador <b>lab</b> ou <script>alert(1)</script> somente em alvo autorizado) e verifique se aparece sem codificacao. A presenca do payload e evidencia forte em laboratorio; em producao exige revisao de contexto e politica.

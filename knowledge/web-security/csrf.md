# CSRF
## Mecanismo
Navegador envia credenciais automaticamente em requisicoes cross-site. Defesas: token anti-CSRF, SameSite, verificacao de Origin.
## Sinais e diferenca de ruido
Cookies sem SameSite e acoes de estado sem token sao indicios. Endpoints GET idempotentes ou somente leitura sem token sao falsos positivos comuns — exigem verificacao de efeito colateral.
## Validacao
Requer cenario com sessao e origem cruzada em laboratorio; nao confirmar apenas por ausencia de token em endpoint sem estado.

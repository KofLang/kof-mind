# Sessoes e cookies
## Atributos
HttpOnly reduz roubo via XSS; Secure restringe a HTTPS; SameSite limita envio cross-site; Path/Domain devem ser minimos; expiracao e renovacao de ID.
## Analise
Inspecionar Set-Cookie e comparar sessoes; verificar se logout invalida servidor; se troca de privilegio renova ID; se token aparece em URL/logs.
## Limites
Ausencia de atributo e configuracao insegura, mas severidade depende de superficie (ex.: cookie sem Secure em servidor apenas HTTP local de laboratorio).

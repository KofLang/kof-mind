# Server-Side Request Forgery
## Definicao
Aplicacao busca URL fornecida pelo usuario. Risco cresce quando alcanca loopback, rede interna, metadata de nuvem ou servicos sem autenticacao.
## Sinais
Parametros url, uri, target, proxy, webhook, fetch seguidos de cliente HTTP server-side. Ausencia de allowlist e de bloqueio de IPs internos.
## Validacao
Em laboratorio, usar URL de loopback controlada e observar conteudo retornado. Bloquear metadata e link-local sempre. Confirmar somente com resposta interna reproduzivel dentro do escopo.

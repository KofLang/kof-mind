# Linux, Redes, HTTP/TLS e Infraestrutura

## HTTP e TLS
RFC 9110 define semantica de metodos/status; revisar metodos seguros versus
mutaveis, cache, cabecalhos de seguranca (HSTS, CSP, X-Content-Type-Options,
X-Frame-Options) e CORS. TLS moderno (RFC 8446) exige versoes/cifras fortes,
certificados validos e HSTS. Validacao passiva: observar cabecalhos, redirects,
cookies e erros; nao enviar metodos nao idempotentes automaticamente.

## Linux e redes
Revisar permissoes de arquivos, usuarios privilegiados e hardening de Linux:
binarios SUID/SGID, capabilities, tarefas cron, chaves privadas, arquivos de
configuracao e SSH (login root, autenticacao por senha/chave, portas expostas).
Servicos expostos, firewall e logs de autenticacao devem ser auditados; em rede,
mapear DNS, rotas, segmentacao e servicos internos sem varredura fora do escopo.
NIST SP 800-123 e CIS Benchmarks orientam endurecimento; registrar configuracao
e evidencia passiva antes de concluir. Recomendacoes sao para validacao manual
autorizada; o Kof-Mind nao executa comandos nem varreduras.

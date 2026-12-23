# OWASP Top 10 — resumo autoral
## A01 Broken Access Control
Controle de acesso quebra quando o servidor confia em IDs, rotas ou campos enviados pelo cliente sem verificar se o usuario autenticado pode acessar aquele objeto ou funcao. Sinais: respostas diferentes para o mesmo recurso entre usuarios; IDs sequenciais; endpoints de API sem checagem de dono. Validacao: teste diferencial com duas contas autorizadas, comparando respostas e efeitos colaterais em laboratorio. Limites: 403/404 isolados nao confirmam falha; e preciso demonstrar acesso indevido reproduzivel.
## A02 Cryptographic Failures
Uso de HTTP sem TLS, algoritmos fracos, segredos hardcoded, cookies sem Secure e dados sensiveis em texto claro. Validacao: inspecionar transporte, configuracao e armazenamento; nunca exfiltrar dados reais. Confianca aumenta com evidencia de configuracao e resposta observavel.
## A03 Injection
Interpreter confunde dados com comandos: SQL, NoSQL, SO, template, LDAP. Em codigo, procure concatenacao de entrada em consultas/comandos. Validacao segura: comparar resposta com entrada innocua e com metacaracter em ambiente autorizado; confirmar apenas com efeito observavel e reproducao.
## A04 Insecure Design
Falhas de logica e de ameaca no desenho: limites ausentes, recuperacao de conta insegura, fluxos que pulam etapas. Exige modelo de ameaca e teste de sequencia; nao e detectavel apenas por scanner.
## A05 Security Misconfiguration
Headers ausentes, diretorios listaveis, credenciais padrao, CORS permissivo, cookies sem HttpOnly/SameSite. Diferenciar configuracao realmente exploravel de ruido (ex.: X-Frame-Options em endpoint JSON sem interface).
## A06 Vulnerable and Outdated Components
Versoes com CVE conhecido sao indicios, nao prova: a vulnerabilidade pode nao ser alcancavel ou estar mitigada. Correlacione versao, configuracao e teste controlado.
## A07 Identification and Authentication Failures
Fluxos de login, sessao, MFA, recuperacao de senha, tokens. Testar sessao fixa, expiracao, revogacao e diferencas de privilegio com contas de laboratorio.
## A08 Software and Data Integrity Failures
Desserializacao insegura, atualizacoes sem assinatura, CI/CD confiavel. Revisar fontes de dados e cadeia de suprimentos.
## A09 Security Logging and Monitoring Failures
Falhas sem registro, logs sem contexto, ausencia de alertas. Validar gerando eventos controlados e verificando trilha.
## A10 SSRF
Servidor faz requisicao para destino controlado pelo usuario. Validar com destino interno de laboratorio; bloquear metadata/link-local; nunca testar servicos de terceiros.

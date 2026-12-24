# Containers, Kubernetes, Terraform e XML (analise passiva)

## Dockerfile e imagens
Em Dockerfile, revisar imagem base sem tag/digest (:latest), execucao como root (USER root ou ausencia de USER), permissoes amplas (chmod 777), ADD de URL remota sem verificacao de integridade e instalacao de pacotes sem pin. Sao indicadores de configuracao/observacao; confirmar se a imagem e usada em producao e controles de build.

## Kubernetes e containers
Em manifests Kubernetes, privileged=true, allowPrivilegeEscalation=true, runAsUser=0, capabilities perigosas (SYS_ADMIN, NET_ADMIN), hostNetwork/hostPID/hostIPC, hostPath e montagem de docker.sock ampliam o raio de impacto de um compromisso de pod. ServiceAccount com roles amplas e segredos montados exigem revisao de RBAC e isolamento. Registrar como hipotese/observacao, sem executar kubectl contra cluster real.

## Terraform e nuvem
Em Terraform/HCL, revisar ingress 0.0.0.0/0 aberto, ACL publica em bucket S3, politicas IAM com "*" em acao/recurso, cifras ou logs desabilitados e variaveis sensiveis hardcoded. Distinguir recurso declarado de estado real da nuvem: o arquivo mostra intencao/configuracao, nao prova exposicao efetiva. Nunca aplicar terraform plan/apply automaticamente.

## XML, XXE e configs
Em XML, DOCTYPE com ENTITY SYSTEM/PUBLIC apontando para file://, http:// ou metadata e indicador de XXE (xxe_config). Parsers em Java/PHP/Python/.NET devem desabilitar DTDs e entidades externas; confirmar parser e entrada controlavel. Em YAML/JSON/INI/TOML/ENV, revisar debug habilitado, CORS wildcard, verificacao TLS desabilitada, bind 0.0.0.0/::, chaves publicas versus segredos e credenciais em URL; nunca reproduzir valores brutos.

## Referencias
- CIS Docker Benchmark: https://www.cisecurity.org/benchmark/docker
- CIS Kubernetes Benchmark: https://www.cisecurity.org/benchmark/kubernetes
- Kubernetes Security Concepts: https://kubernetes.io/docs/concepts/security/
- OWASP Docker Security Cheat Sheet: https://cheatsheetseries.owasp.org/cheatsheets/Docker_Security_Cheat_Sheet.html
- Terraform Security Best Practices: https://developer.hashicorp.com/terraform/tutorials/aws/security-best-practices
- CWE-250 Execution with Unnecessary Privileges: https://cwe.mitre.org/data/definitions/250.html

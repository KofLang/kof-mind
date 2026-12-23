# Containers, Kubernetes e Active Directory

## Containers e Kubernetes
Riscos: containers privilegiados, montagem de docker.sock, service accounts
com permissoes amplas, secrets em variaveis, RBAC excessivo, API server exposto,
admission controllers ausentes e imagens sem pin. Validacao defensiva: revisar
Dockerfile/manifests, RBAC e NetworkPolicy em cluster de laboratorio (kind/
minikube); nunca em cluster de terceiros. Controles: menor privilegio, FS
read-only, NetworkPolicy, secrets externos e scanner de imagens.

## Active Directory e infraestrutura
Riscos: delegacoes excessivas, ACLs amplas, senhas fracas/kerberoasting,
SPNs desnecessarios, LDAP sem signing, GPO permissiva. Em Linux: permissoes
SUID, capabilities, cron, chaves privadas e servicos expostos. Validacao:
inventario passivo e checagem de configuracao em ambiente autorizado; nunca
executar tecnicas de movimento lateral ou persistencia fora do escopo.

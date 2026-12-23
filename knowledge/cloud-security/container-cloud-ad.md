# Containers, Docker, Kubernetes, Cloud Metadata e Active Directory

## Container/Docker/Kubernetes
Sinais de risco: usuario no grupo docker ou acesso a `/var/run/docker.sock`,
containers `privileged`, mounts do host (`/:/mnt`), `CAP_SYS_ADMIN`, `chroot`
com cwd externo, escape por capabilities, service account com RBAC amplo,
secrets em variaveis/ConfigMap, kubelet exposto e NetworkPolicy ausente.
Na investigacao, revisar Dockerfile/compose/RBAC/NetworkPolicy em copia
descartavel; validar isolamento sem escapar do host nem criar recursos fora do
escopo. Em laboratorios com emulacao, confirmar limites do emulador e nao tratar
simulacao como equivalencia perfeita de producao.

## Cloud metadata (IMDS)
`169.254.169.254`, `metadata.google.internal`, `IMDS` e endpoints de credenciais
de instancia podem ser alcancados via SSRF ou leitura local. Validar em
laboratorio com endpoint metadata simulado/controlado, verificando role,
permissoes e expiracao; recomendar IMDSv2, bloqueio de rede interna, egresso
restrito e credenciais de curta duracao.

## Active Directory e servicos de rede
SMB/NetBIOS, LDAP, Kerberos, WinRM e RPC expostos ampliam movimento lateral.
Revisar assinatura SMB, LDAP signing/channel binding, delegacoes, SPNs
desnecessarios, segmentacao e menor privilegio. Em laboratorio isolado, usar
inventario passivo e validacao manual; nunca executar movimento lateral fora do
escopo autorizado.

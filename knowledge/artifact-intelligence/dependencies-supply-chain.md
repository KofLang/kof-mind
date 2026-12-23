# Dependencias e Supply Chain (analise passiva)

## Manifestos e lockfiles
A revisar manifests e lockfiles (package.json, package-lock.json, requirements.txt, pyproject.toml, go.mod, go.sum) sem instalar nem executar pacotes. Extrair nome, versao exata, faixa de constraint, origem e arquivo. Comparar versao declarada com lockfile e sinalizar divergencia (manifest_lock_mismatch) como hipotese de build nao reproduzivel, nao como vulnerabilidade confirmada.

## Diferenca entre risco conhecido, suspeito e hipotetico
- Versao exata afetada por advisory local documentado: known_vulnerable_dependency, evidencia forte (SUPPORTED_BY_EVIDENCE) mas ainda HYPOTHESIS; confirmar fonte oficial e uso real.
- Faixa (^, ~, >=, *, latest) que pode resolver para versao vulneravel: potentially_vulnerable_dependency_range com INSUFFICIENT_EVIDENCE; se houver lockfile fixando versao corrigida, nao afirmar que a faixa permanece vulneravel.
- Dependencia sem pin ou origem externa (URL, git, file, workspace): unpinned_dependency ou unpinned_or_external_dependency, risco de supply chain/reprodutibilidade.
- Scripts de ciclo de vida (preinstall/postinstall) baixando e executando conteudo remoto: suspicious_install_script, validar origem, integridade e necessidade.

## Allowlist, advisories e proveniencia
Advisories locais devem citar CVE/ID, versao corrigida, severidade, resumo e URL da fonte confiavel (ex.: GitHub Advisory Database, OSV, NVD). Nao consultar rede automaticamente nem enviar artifacts privados a servicos externos. Versao futura ou patch/backport pode reduzir impacto; ausencia de advisory local nao prova que a dependencia e segura.

## Validacao manual recomendada
Confirmar arvore instalada e lockfile efetivamente usados no build, origem do pacote, integridade (hash/assinatura), privilegios do processo de instalacao e se o codigo vulneravel e alcancavel em runtime. Ferramentas de apoio em copia local autorizada: npm audit --package-lock-only, osv-scanner, syft/grype, pip-audit, govulncheck. Nao executar instalacao em ambiente de producao para "testar".

## Referencias
- OWASP Dependency-Check: https://owasp.org/www-project-dependency-check/
- OSV: https://osv.dev/
- GitHub Advisory Database: https://github.com/advisories
- CWE-1104 Use of Unmaintained Third Party Components: https://cwe.mitre.org/data/definitions/1104.html
- CWE-829 Inclusion of Functionality from Untrusted Control Sphere: https://cwe.mitre.org/data/definitions/829.html
- NIST SP 800-218 SSDF: https://csrc.nist.gov/pubs/sp/800/218/final

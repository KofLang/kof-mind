# disposable-vulnapp (laboratório autorizado e descartável)

Aplicação Node.js **sintética** criada exclusivamente para a especialização de
segurança do Kof Mind (`kof.md`). Não usa dados reais, não contém credenciais
reais e só aceita loopback. As "vulnerabilidades" são plantadas para treinar
detecção, prova de conceito, correção, reteste e aprendizado.

- Manifesto de autorização: `lab.manifest.json` (operações permitidas,
  diretórios/endpoints autorizados, dados descartáveis, recuperação e validade).
- `node scripts/verify.js` — harness de verificação ofensiva autorizado.
- `node scripts/legit_test.js` — linha de base funcional (regressão).
- `app/config/security.json` — configuração de cookie/headers (alvo de hardening).

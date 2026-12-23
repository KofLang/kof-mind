# Detection Engineering, Threat Hunting e Forensics

## Detection engineering
Regras devem partir de comportamento observavel (status, payload, sequencia de
requisicoes, erros repetidos) e mapear para tecnicas MITRE ATT&CK. Evitar regras
que so geram ruido: medir sinais esperados x observados, lacunas e falsos
positivos; versionar regras e testar com logs de laboratorio. Exemplo: alerta
para OR 1=1 em parametro, muitas tentativas 401/403, acesso a objeto de outro
usuario, path traversal e webshell/upload suspeito.

## Threat hunting e forensics
Hipoteses de caca derivam de evidencias e lacunas de cobertura. Preservar
integridade: hash SHA-256 de codigo, configuracao e logs, timeline de eventos e
cadeia de custodia. NIST SP 800-61 orienta preparo, deteccao, contencao,
erradicacao, recuperacao e licoes aprendidas; NIST SP 800-86 orienta coleta e
analise forense. Em laboratorio, nunca modificar a evidencia original.

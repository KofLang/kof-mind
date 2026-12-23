# XXE, SSTI, NoSQL Injection e Command Injection

## XML External Entity (XXE, CWE-611)
Parsers XML que resolvem entidades externas ou DTDs permitem leitura de
arquivos locais, SSRF e negacao de servico. Sinais: corpo XML aceito, erros de
parser, entidade DOCTYPE refletida, resposta com conteudo de arquivo local.
Validacao: parser de laboratorio com DTD interna e entidade controlada;
desabilitar resolucao de entidades externas e DTD como defesa.

## Server-Side Template Injection (SSTI, CWE-1336)
Entrada do usuario interpolada em template do servidor. Sinais: eco de
expressoes matematicas, erros de template, parametros name/template/message.
Validacao: expressao inofensiva (ex.: soma simples) em copia descartavel;
nunca executar comandos. Mitigacao: templates logicos sem construcao dinamica.

## NoSQL Injection (CWE-943)
Operadores como $ne, $gt, $where ou objetos JSON em parametros de consulta
alteram filtros. Sinais: API JSON aceitando objetos onde se espera string,
erros de driver, diferencas de resultado. Validacao: laboratorio com banco
descartavel e operadores controlados.

## Command Injection (CWE-78)
Entrada concatenada em shell/processo. Sinais: parametros host/ip/ping/file e
tempo de resposta proporcional. Validacao: comando inofensivo em ambiente
isolado; nunca usar comandos destrutivos. Mitigacao: API de processo com argv
separado e allowlist.

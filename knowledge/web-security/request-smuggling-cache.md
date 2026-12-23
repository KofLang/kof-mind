# HTTP Request Smuggling e Cache Poisoning

## Request smuggling (CWE-444)
Ambiguidade de enquadramento entre proxy reverso e servidor backend quando
cabecalhos Transfer-Encoding e Content-Length sao interpretados de forma
diferente, ou quando TE/CL aparecem simultaneamente. Sinais: presenca dos dois
cabecalhos, respostas 400/500 divergentes entre caminhos, tempo de resposta
anormal, dessincronia de fila. Validacao: somente em laboratorio com proxy
proprio e copias descartaveis; comparar variantes TE.CL/CL.TE sem atingir
terceiros. Limites: nao confirmar por um unico 400; exige reproducao de
dessincronia controlada.

## Cache poisoning e web cache deception (CWE-524)
Chaves de cache incompletas (ignoram Host, Cookie, Authorization, Origin ou
cabecalhos de idioma) permitem armazenar respostas de um usuario para outro.
Sinais: Cache-Control publico em resposta autenticada, ausencia de Vary,
cabecalhos nao chaveados refletidos no corpo, X-Cache HIT com cookie diferente.
Validacao: proxy de laboratorio, duas contas e marcador unico; verificar se a
mesma chave de cache devolve dados de outro contexto.

## Metodologia segura
Inventariar CDN/proxy, mapear chaves de cache, comparar respostas com e sem
cabecalhos de identidade, registrar evidencias e limites. Referencias: RFC 9112
(HTTP/1.1), CWE-444, CWE-524, pesquisas publicas de cache poisoning.

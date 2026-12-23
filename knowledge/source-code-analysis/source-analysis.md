# Analise estatica contextual
## Fluxo fonte -> sink
Identifique fontes (query, body, headers, cookies, arquivos) e sinks perigosos (SQL, HTML, exec, fs, http). Vulnerabilidade exige caminho alcancavel e ausencia de validacao/escape no contexto correto.
## Linguagens
JS/TS: innerHTML, eval, child_process, queries concatenadas. PHP: echo sem escape, include dinamico, SQL concat. Python: render_template_string, subprocess com shell, pickle. Go: template.HTML, exec.Command com entrada, SQL concat. Java: runtime exec, deserializacao, JPA/HQL concat.
## Regra de ouro
Padrao isolado gera hipotese; confirmar com contexto (rota alcancavel, ausencia de defesa) e teste controlado. Nao transformar saida de scanner em verdade automaticamente.

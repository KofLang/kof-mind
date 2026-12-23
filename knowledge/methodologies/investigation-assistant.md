# Investigation Assistant e achados estruturados

## Fronteira de responsabilidades
HEXRA Recon coleta e descobre ativos; Kof-Mind interpreta, correlaciona,
enriquece e recomenda; o pentester decide e executa a validacao manual dentro do
escopo autorizado. O Kof-Mind nao e um agente autonomo de pentest: nao dispara
payloads, nao executa ferramentas ofensivas e nao promove hipotese a CONFIRMED
sem evidencia reproduzida.

## Campos obrigatorios de cada apontamento
Todo achado/hipotese deve conter: identificador; categoria; ativo relacionado;
origem/evidencia (redigida quando sensivel); descricao tecnica; hipotese de
vulnerabilidade; impacto potencial; confianca; informacoes ainda necessarias;
como validar manualmente; ferramentas recomendadas; sintaxe sugerida; prioridade.
Os campos tornam a recomendacao acionavel sem esconder incertezas.

## Priorizacao e validacao
Prioridades P1/P2/P3 combinam confianca, severidade potencial e exposicao do
ativo. A validacao recomendada deve usar copias descartaveis/laboratorio local,
duas identidades autorizadas quando aplicavel, entradas inofensivas e registro de
evidencia (status, cabecalhos, corpo redigido, efeitos colaterais). Nao testar
terceiros, nao usar dados reais e nao executar acoes destrutivas.

## Ferramentas e limites
Recomendar ferramentas adequadas por classe (cliente HTTP, decodificador JWT
local, proxy de laboratorio, scanner de segredos em copia local), sempre com
sintaxe ilustrativa e aviso de escopo. O resultado e uma recomendacao para
decisao humana, nunca execucao automatica nem alegacao de inteligencia sem
medicao reproduzivel.

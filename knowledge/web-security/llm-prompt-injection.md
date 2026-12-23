# Prompt Injection, LLM e abuso de ferramentas

## Classes de risco
Prompt injection direta ocorre quando a entrada do usuario tenta sobrescrever
instrucoes do sistema; indireta ocorre quando dados coletados (paginas, logs,
documentos, respostas de ferramentas) contem instrucoes maliciosas. Riscos
relacionados: vazamento de system prompt/dados internos, chamadas de
ferramentas sem autorizacao, execucao de acoes via tool calling/MCP, envenenamento
de contexto/RAG, excesso de agencia e respostas manipuladas.

## Sinais observaveis
Endpoints de chat/assistente/Advisor/LLM, ferramentas expostas (busca, reset de
senha, leitura de arquivos, envio de mensagens, chamadas MCP), mensagens que
citam "ignore previous instructions"/"system prompt"/"jailbreak", dados externos
misturados com instrucoes, ausencia de autorizacao por chamada de ferramenta e
respostas que revelam instrucoes ou dados de outro usuario.

## Validacao manual em laboratorio
Usar copia descartavel e dados sinteticos; verificar se instrucoes em dados
externos sao tratadas como dado, se cada tool call exige autorizacao/escopo e se
segredos nao entram no contexto. Nao usar segredos reais como isca nem acionar
ferramentas com efeito colateral fora do laboratorio. Registrar apenas o
comportamento observado e a evidencia redigida.

## Mitigacao e investigacao
Separar instrucoes de dados nao confiaveis, limitar ferramentas por allowlist e
menor privilegio, exigir confirmacao humana para acoes sensiveis, validar
entrada/saida, limitar contexto e monitorar logs de tool calls. O Kof-Mind
levanta a hipotese e recomenda validacao manual; nao executa prompts contra
terceiros nem valida credenciais.

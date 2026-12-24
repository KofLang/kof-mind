# DIRETRIZ ARQUITETURAL FUNDAMENTAL — KOF-MIND

Registrada em **22/12/2026**. Esta diretriz é permanente e prevalece sobre
qualquer conveniência de implementação. O Kof-Mind **não é um agente autônomo
de pentest**.

## 1. Fronteira de responsabilidades

| Componente | Responsabilidade |
|---|---|
| **HEXRA Recon** | Coleta e descoberta técnica (reconhecimento passivo/controlado, campanhas, ativos, endpoints, evidências). |
| **Kof-Mind** | Interpretar, analisar, correlacionar e enriquecer os dados coletados; produzir hipóteses, achados estruturados, citações e recomendações de investigação. |
| **Pessoa pentester** | Decidir quais hipóteses investigar e executar manualmente a validação dentro do escopo autorizado. |

O Kof-Mind **não substitui** ferramentas de reconhecimento, scanners,
frameworks de exploração nem o pentester.

## 2. Capacidades prioritárias

1. **Secret Intelligence** — identificar candidatos a credenciais, API keys,
   tokens, senhas, certificados e outros segredos nos dados já coletados, sem
   confundir chaves públicas com segredos privados e sem reproduzir valores
   completos desnecessariamente.
2. **Endpoint Intelligence** — analisar endpoints, métodos, parâmetros, headers,
   padrões de rota e funcionalidades identificadas.
3. **Vulnerability Reasoning** — levantar hipóteses de SQLi, XSS, SSRF,
   IDOR/BOLA, BFLA, SSTI, LFI, autenticação/autorização, JWT, CSRF, CORS,
   smuggling/cache, XXE, upload, GraphQL, WebSocket, race/business logic etc. a
   partir das evidências disponíveis.
4. **Contextual Correlation** — correlacionar endpoints, tecnologias, arquivos
   JavaScript, parâmetros, respostas HTTP, autenticação e possíveis segredos
   expostos.
5. **Attack Surface Intelligence** — destacar superfícies e funcionalidades
   sensíveis que merecem investigação.
6. **Investigation Assistant** — recomendar ferramentas, comandos/payloads de
   validação manual, técnicas e próximos passos específicos e seguros.

## 3. Regras de funcionamento (não negociáveis)

- Não executar pentests autonomamente.
- Não disparar payloads contra alvos.
- Não realizar exploração independente.
- Não executar ferramentas ofensivas em nome do usuário.
- Não transformar hipóteses em vulnerabilidades confirmadas.
- Não inventar evidências.
- Não classificar credenciais como válidas sem validação humana/autorizada.
- Não assumir que endpoints administrativos são vulneráveis apenas pela
  nomenclatura; exigir evidência observada (ex.: resposta 2xx de identidade
  não administrativa) e confirmar papel.
- Não confundir chaves públicas/certificados com segredos privados.
- Não reproduzir segredos completos desnecessariamente nos relatórios.

Validação/manutenção de laboratório e benchmark descartável do Kof-Mind são
atividades internas de teste em cópia descartável, nunca ações contra alvos
do usuário. O Kof-Mind não inicia servidor nem varredura por conta própria
fora do contrato local com o HEXRA.

## 4. Qualidade obrigatória de cada apontamento

Cada apontamento/hipótese estruturada deve conter:

- identificador;
- categoria;
- ativo relacionado;
- evidência de origem (redigida quando sensível);
- descrição técnica;
- hipótese de vulnerabilidade;
- impacto potencial;
- confiança da análise;
- informações ainda necessárias;
- como validar manualmente;
- ferramentas recomendadas;
- sintaxe sugerida;
- prioridade de investigação.

O Kof-Mind é proativo **intelectualmente**, não operacionalmente autônomo.

## 5. Como a implementação atual cumpre a diretriz

| Requisito | Implementação verificável |
|---|---|
| Não executa ações ativas | Reasoning/Secret Intel/Análise passiva só consomem texto já coletado; `SecurityReasoningResult` nunca retorna `CONFIRMED`; recomendações são marcadas como validação manual. |
| Secret Intelligence | `src/kofmind/security/SecretIntel.kf`: detecta chave privada, credencial cloud, token de API, JWT, atribuição genérica e credenciais em URL; ignora PEM/SSH/JWK públicos e placeholders/referências de ambiente; mascara valores; `status=CANDIDATE`, `validated=false`. |
| Chaves públicas ≠ segredos | Unidade e `Eval.kf` (`secret_public_key_benign`, `secret_placeholders_benign`) garantem zero achados nesses casos. |
| Sem vazamento de segredo | Evidência redigida + testes `redacao_ok=8/8`; relatório/JSON nunca contêm o valor bruto; `secRedactSecretsInText` redige amostras de contexto/JWT antes de exibi-las. |
| Endpoint/contexto | Reasoning Engine (diferencial, endpoint, JWT, contexto passivo, sequência, matriz de autorização) + achados estruturados. |
| Achados com todos os campos | `StructuredFindings.kf` (`SecurityStructuredFinding`) + seção em relatórios/CLI/JSON; `SecretIntel.kf` usa os mesmos campos para segredos. |
| Investigação assistida | Testes priorizados, ferramentas e sintaxe sugeridas por categoria; sempre “validar manualmente”/escopo autorizado. |
| Sem autonomia sobre endpoints admin | Matriz só levanta BFLA quando há resposta 2xx observada para identidade não-admin + hipótese pede confirmação de papel; nunca conclui pela rota. |
| HEXRA coleta / Kof-Mind interpreta | HEXRA envia contexto passivo/digest para `/security/analyze|differential|feedback`; novas rotas `/security/secrets|sequence|matrix|evaluate|benchmark` são recomendações/avaliação local, sem recon ativo. |
| Evolução mensurável | `Eval.kf` mede raciocínio, KB, aprendizagem, Secret Intelligence (F1 + redação), memória e `artifact_review` (indicadores/segredos/redação/correlação/limites); `SecurityBenchmark` roda em cópia descartável; histórico em `docs/EVOLUTION_LOG.md`. |
| Universal Artifact Intelligence | Módulos `Artifact*.kf`: parsers passivos (JSON/YAML/TOML/INI/ENV/HCL/XML/source maps), análise contextual de código/HTML/config/infra, dependências/advisories locais, Secret Intelligence v4, grafo por projeto (`security/artifacts/<projeto>/graph.jsonl`) com evidência redigida e fila de active learning; nunca executa o artefato. |
| Integração HEXRA opt-in | `hexra intelligence artifacts ... --opt-in` e `/api/intelligence/artifacts` exigem opt-in explícito, limites locais, rejeição de symlink, saída redigida e `project_id` isolado; `artifact-graph` lê apenas o grafo do projeto. |

## 6. Limites conhecidos

- O raciocínio é determinístico/baseado em regras e vocabulário; não é um LLM
  nem prova generalização semântica ampla. A análise de artefatos é lexical/
  estrutural e não faz fluxo interprocedural nem confirma exploração.
- As métricas de avaliação são autorais/sintéticas e pequenas no ciclo atual
  (51 casos de raciocínio, 63 de KB, 10 de Secret Intelligence, 13 de revisão
  de artefatos); servem para regressão e comparação entre ciclos, não como
  benchmark independente. O dataset de artefatos declara
  `authored_synthetic=true`.
- Conectores externos de benchmark/KB (OSV/NVD/OpenAPI remoto etc.) não foram
  implementados; nenhum artefato privado é enviado a serviços externos.
- Recomendações de ferramentas/sintaxe são ilustrativas para validação manual;
  o Kof-Mind não as executa nem garante que um payload específico seja seguro
  fora de laboratório descartável.

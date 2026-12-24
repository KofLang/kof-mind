# Benchmarks — Kof Mind

> medido 13/12/2026 · máquina de desenvolvimento (JVM) · `kof run src/Main.kf --bench` + `kof profile`

| métrica | valor |
|---|---|
| treino da rede de intenções (320 exemplos, 80 épocas) | ~1.3 s |
| parâmetros do classificador | 26.531 (faixa de investigação: 5–20M; este é o piso mensurável) |
| latência do motor por turno (regras+memória+intenção) | ~2.7 ms |
| latência da rede neural por inferência | ~0.05 ms |
| memória do processo no pico (`kof profile` peak rss) | ~449 MB |
| acerto no conjunto de treino | 1.00 |
| acerto em validação (1/5 estratificado) | 0.84 |

> Re-medido em 24/12 com o dataset atual (388 exemplos, BPTT ligado) e a
> memória do bench limpa: treino da rede **18,7 s**, `params_rede=31.243`,
> motor **6,6 ms/turno**, neural 0,06 ms/turno, `memoria_entradas=216`. A
> validação atual com este dataset é **0.877** (seção Fase 8 abaixo). Os
> números da tabela acima são do dataset de 320 exemplos de 13/12.

## Re-medido em 24/12 (`kof run src/Main.kf --bench`) — estado limpo

- **Defeito achado e corrigido**: `Bench.kf` reusava `/tmp/km-bench` sem limpar
  a memória entre execuções; o diretório acumulou 25.704 entradas (8,2 MB) e o
  motor caiu para **687 ms/turno**. `benchEngine` agora faz `deleteIfExists(dir +
  "/memory.jsonl")` (mesmo padrão dos outros bench helpers) — medido:
  `memoria_entradas=216`, **motor 6,6 ms/turno**, neural 0,06 ms/turno;
  `params_rede=31.243`; treino da rede 18,7 s nesta máquina. Teste novo
  "bench mede com memoria limpa": `Bench.kf` **0 failed of 495**.
- `kof profile src/Main.kf --bench` (24/12): wall 134,8 s, CPU 147,4/2,1 s
  (110% do wall), **peak RSS 1.502 MB**, 802 pausas de GC (319 s) — o perfil
  inclui o compilador Kof embutido na JVM; o nativo medido é 16,3 MB (acima).

## Leitura honesta

- A RAM do **processo de teste** (449 MB) inclui o compilador Kof embutido
  (`kof test --tests-only`) e a JVM; a meta de ≤256 MB refere-se ao agente em
  execução nativa. **Medido em 24/12 no binário nativo** (4,2 MB, 4 turnos
  learn/ask/calculator com `KOFMIND_DIALOGOS=0 KOFMIND_CORPUS=0 KOFMIND_BOOK=0`):
  **RSS máximo 16,3 MB**, wall **1,60 s**. (Antes da correção do #1240 o
  nativo gravava `{}` no `memory.jsonl` — ver `MemoryStore.encodeEntry`.)
- A validação 0.84 vem de 320 frases autorais; o
  treino memoriza (0.99) mas a generalização exige corpus maior. O alvo da
  fase de dados é ampliar com corpus CC BY-SA real e frases autorais.
- O classificador está na faixa de **dezenas de milhares** de parâmetros — a
  faixa 5–20M (o limite superior da investigação) requer escala de corpus;
  o modelo é o piso mensurável da arquitetura, não o teto.

## Como reproduzir

```bash
kof run src/Main.kf --bench
kof profile src/Main.kf --bench
```

## Binário nativo (x86-64)

> medido 13/12/2026 · `kof build src/Main.kf --target native` + `/usr/bin/time -v`

| métrica | valor |
|---|---|
| tamanho do binário | ~812 KB |
| RSS máximo (sessão batch com learn + ask + calculator) | **8,5 MB** |
| tempo total da sessão | **60 ms** |
| meta de ≤256 MB | ✅ atingida com margem de ~30x |

Como rodar no nativo (contorno de #1230/#1231 documentado no README):

```bash
kof build src/Main.kf --target native --output build/native
printf 'oi\naprenda que ...\n' > ~/.kofmind/in.txt
~/.kofmind/../build/native/Default/Main
```

O treino da rede neural fica opt-in (`KOFMIND_NEURAL=1`) porque sem JIT a
interpretação de pesos custa ~45 s no nativo (no JVM: ~1,3 s).

## Bloqueios nativos encontrados (issues Kof4j)

- #1227 — `run/build` sem `--module-root` (contornado: entrypoint na raiz `src/Main.kf`).
- #1228 — `json.decode<Record>` de record em outro pacote não linka (contornado: leitor por campo `kofmind.runtime.Json`).
- #1229 — `List.join` chamado de pacote de lib não linka (contornado: concat manual).
- #1230 — `readLine()` devolve null no nativo (contornado: sessão por arquivo `in.txt`).
- #1231 — `main(args)` recebe lista vazia no nativo (mesmo contorno).

## Word2Vec no corpus real (CC BY-SA)

> medido 13/12/2026 · `data/corpus` (29 artigos, ~140 KB) · skip-gram, dim 32, janela 3, 4 negativos

| corpus | vocabulário | loss | vizinhos de "rio" | vizinhos de "sol" |
|---|---|---|---|---|
| 12 artigos | 562 | 1.335 | profundidade, amazonas, afluentes | calor, campo, carbono |
| 29 artigos | 1.205 | 1.279 | negro, apurimaque, copacabana | calor, disponível |

Leitura honesta: o vocabulário mais que dobrou e os vizinhos passaram a cobrir
entidades reais do corpus (Amazônia, Apurimaq, Copacabana), mas com 140 KB de
texto os embeddings por palavra ainda são ruidosos — a arquitetura funciona
(estrutura semântica visível), a qualidade acompanha o volume de dados.

## Generalização do classificador (holdout externo)

> 20 frases autorais escritas fora do dataset (`kofmind.neural.Holdout`), treino de 80 épocas.

| medida | valor |
|---|---|
| holdout externo (frases nunca vistas) | **19/20 = 0.95** |
| validação interna (1/5 estratificado) | 0.84 |
| dataset | 339 frases autorais |

Os erros remanescentes são informativos e foram absorvidos no dataset:
"até daqui a pouco" (farewell vs fact), "anota aí que ..." (learn vs recall),
"agradeço de verdade" (thanks vs statement), "o sol nasce no leste"
(fact vs recall). Comandos de ferramenta (`divida 144 por 12`) não contam
para a rede: no agente eles vêm da estrutura do texto.

## Fase 8 G3: transferência Word2Vec → classificador (RESULTADO NEGATIVO)

> medido 13/12/2026 · mesma seed/hiperparâmetros · escalas de mistura 0.25/0.5/0.75/1.0

| braço | validação (dev) |
|---|---|
| embeddings aleatórios (baseline) | **0.797** |
| w2v cru (escala 1.0) | 0.750 |
| melhor escala testada (0.75) | 0.781 |

Conclusão honesta: inicializar o classificador conversacional com vetores de um
corpus enciclopédico de 140 KB **piora** a validação. As palavras das frases de
intenção quase não ocorrem no corpus; o que é transferido são stopwords com
vetores ruidosos. A API `initFromVectorsScaled` permanece como experimental
desligada. Próximas hipóteses (Ciclo D): corpus conversacional realista ou
fine-tune com LR menor apenas nas linhas transferidas.

## Fase 8 G2: BPTT na GRU (ablação controlada)

> medido 14/12/2026 · dataset 339 frases (sha 5e01a00d…, inalterado desde 4f2d097) ·
> divisão treino/dev 275/64 (fingerprint 175045, idêntica nos dois braços) ·
> seed 2026 · 80 épocas · lr 0.08 (GRU: 0.1× com clipping 1.0)

| braço | treino | dev |
|---|---|---|
| GRU congelada (baseline) | 0.996 | **0.797** |
| **GRU com BPTT** | 0.996 | **0.859** |

- **Reprodutível:** segunda execução com a mesma seed deu exatamente 0.859.
- **Sem vazamento:** o dataset não mudou (git limpo no arquivo) e a divisão tem o mesmo fingerprint.
- **Estabilidade:** gradiente bruto de norma 206 é clipado para 1.0; após 200 épocas os pesos continuam finitos e a predição segue correta; a matriz de recorrência `uz` se move (Δ 0.054), provando que os pesos da GRU recebem gradiente (antes: Δ 0.0).
- **Sem clipping a GRU degradava** (dev caiu para <0.75 com o mesmo lr) — o clipping e o lr reduzido foram necessários e estão medidos.

## Memória: índice invertido (fase 8, escala)

> medido 14/12/2026 · 5000 entradas (787 KB) · `MemoryScaleTest`

| operação | antes (varredura linear) | depois (índice) |
|---|---|---|
| primeira busca | 113 ms | **42 ms** |
| busca difusa (tokens em todas as entradas) | 74 ms | **30 ms** |
| load (inclui indexação única) | 63 ms | 148 ms |

O custo do índice foi movido do primeiro uso para o `load` (uma vez), que é
o comportamento correto: pagar no boot, não na primeira pergunta do usuário.
Busca por entrada compartilhada não é reconstruída a cada comparação.

## Fase 8: ampliação do dataset com o corpus (dois experimentos)

> medido 14/12/2026 · mesma seed, mesmos hiperparâmetros, BPTT ligado

| dataset | n | dev | holdout externo |
|---|---|---|---|
| autoral | 339 | 0.859 | 19/20 |
| + corpus com rótulos **naturais** | 388 | **0.877** | **20/20** |
| + corpus com rótulos **arbitrários** | 627 | 0.645 | — (descartado) |

Lição medida: volume de dados não compensa rótulo ruim. 49 frases com rótulo
inequívoco (a categoria do corpus já É a intenção) renderam ganho nos dois
critérios; 288 frases com mapeamento arbitrário (compliment→thanks…) pioraram
a validação. O dataset final tem 388 linhas com procedência de cada fonte.

## Fase 8 D: decoder seq2seq experimental (RESULTADO PARCIAL, medido)

> 15/12/2026 · encoder-decoder GRU em Kof puro, sem atenção, sem Transformer

| cenário | acerto exato | observação |
|---|---|---|
| 1 par (oi → ola) | **100%** | o decoder gera "ola" (texto produzido, não template) |
| 3 pares | 33% | aprende 1 de 3 |
| 6 pares | 0–33% | colapsa em respostas frequentes |
| 318 pares (chatterbot) | não medido | capacidade abaixo do necessário |

### Leitura honesta

O seq2seq **funciona** no sentido técnico: o decoder gera texto a partir da
pergunta (não recupera template), e com um par aprende exatamente. Mas a
arquitetura sem atenção e com dimensões pequenas **não tem capacidade** para
mapear 318 pares distintos — cada pergunta precisa de um contexto diferente e
o estado inicial (média dos embeddings) não carrega essa distinção.

O que foi tentado e medido (não é suposição):
- decoder GRU treinada com BPTT + clipping: gerou "de de de…" (loop);
- contexto como passo 0 (treinável): corrigiu o loop, mas todas as perguntas
  convergem para a mesma resposta;
- ajuste heurístico do encoder: piorou (revertido);
- sweep de lr/épocas: melhor 0.33 com lr=0.3, 300 épocas.

**Próximo passo para geração real:** atenção aditiva (Bahdanau) ou encoder
treinado de ponta a ponta — mudança de arquitetura, não de hiperparâmetro.

O agente **não usa** o seq2seq para responder: as respostas vêm de memória,
banco de diálogos citado, ferramentas ou recusa honesta. O seq2seq fica como
experimento isolado, com a medição acima.

## Fase 8 D2: atenção aditiva (Bahdanau) — segunda medição

> 15/12/2026 · `AttnSeq2Seq` (Kof puro, sem Transformer)

| métrica | sem atenção | com atenção |
|---|---|---|
| foco por pergunta | n/a | **correto** ("tchau"→"tchau", "qual seu nome"→"qual") |
| loss (1 época → 300) | 1.39 estável | **2.95 → 1.90** (aprende) |
| acerto exato, 6 pares | 0–33% | 0–17% |
| 1 par único | 100% | 100% |

**A atenção funciona como mecanismo**, e isso é medido: ela escolhe a palavra
certa da pergunta e a loss cai de 2.95 para 1.90. Mas o acerto exato em 6
pares não subiu — o gargalo restante é a **capacidade de codificar a
resposta** (o estado do decoder e o vocabulário de saída), não a seleção do
que ler na pergunta.

Varredura medida (d=24..32, h=32..48, lr=0.15..0.8, 200..1200 épocas):
melhor 0.17. Não é falta de tuning; é tamanho/arquitetura.

### Conclusão honesta da Fase 8 D

Um encoder-decoder recorrente em Kof puro, pequeno e em CPU, aprende
mapeamentos **um a um** (1 par = exato) e **lê a pergunta corretamente**
(atenção), mas não tem capacidade para memorizar 318 respostas distintas
sem crescer muito além do que roda confortavelmente em CPU. Para o produto,
o agente continua usando memória + banco de diálogos + ferramentas; o
seq2seq permanece experimento isolado e rotulado.

## Benchmark agentic (Fase H, 15/12) — tarefas reais no repo kof-mind

Medido por `bench/AgenticBench.kf` (JVM, repo local, 93 arquivos .kf):

| tarefa real | tempo | evidência |
|---|---|---|
| indexar símbolos do repo | 147 ms | 93 arquivos, 747 símbolos, 93 indexados |
| reindex incremental (sem mudança) | 15 ms | reindexados=0 (hash) |
| achar definição de DialogueEngine | 32 ms | arquivo:linha |
| detectar projeto/build | 2 ms | lang=kof |
| git status | 17 ms | exit=0 |
| leitura parcial (5 linhas) | 5 ms | offset/limit |
| buscar conteúdo no repo | 12 ms | arquivo:linha |
| agente explorar o próprio repo | 28 ms | 2 iterações, 2 chamadas |
| memória operacional gravou episódio | 0 ms | 1 episódio |

Resultado: 9/9 PASS. O benchmark roda como teste (`AgenticBenchTest`), não
como script solto — falha de qualquer tarefa falha a suíte.

## Evolução 23/12/2026 — persistência/versionamento do modelo neural

Medido em JVM (`kof run` de script temporário, banco/dataset autorais):

| operação | tempo | observação |
|---|---|---|
| treino `IntentClassifier` 24×32, 80 épocas | 8.965 ms | `data/train/intents-ptbr.jsonl` |
| `saveIntentModel` v1 + checksum SHA-256 | 72 ms | gravação textual auditável |
| `loadIntentModel` (checksum/shapes) | 47 ms | ~190× mais rápido que retreinar |
| holdout autoral (20 frases inéditas) | 19/20 (95%) | idêntico no modelo treinado e no carregado |

Ver `docs/ADVANCED_EVOLUTION_BENCHMARKS.md`, `docs/ADVANCED_EVOLUTION_AUDIT.md` e `docs/REMAINING_LIMITATIONS.md`. O modelo continua experimental; a persistência elimina retreino no boot quando configurado, não altera a natureza estatística do classificador.

## Fase 8/8+ — cenários reais de custo (24/12/2026)

Medido por `bench/Perf.kf` (JVM, `--tag unit`, 496 testes no arquivo, 0 failed):

| cenário | p50 | p95 | p99 | mean | CPU (ticks) | heap (kB) |
|---|---|---|---|---|---|---|
| conversa (8 turnos com memória) | 5 ms | 24 ms | 24 ms | 9 ms | 21 | — |
| pesquisa adaptativa (provider fake, 8 consultas, 1 aceita, 0 redundantes) | — | — | — | 0 ms | 1 | 97.652 → 97.672 |

- `processCpuTicks()` lê utime+stime de `/proc/self/stat` (Linux; 0 fora dele);
  o delta é o do cenário inteiro, não por chamada isolada.
- `formatPerf` reporta `cpuTicks=` em ambos os cenários e `aceitas=` na
  pesquisa (valor do `ResearchReport.accepted`; antes o campo
  `ResearchPerf.sourcesAccepted` era fixo em 0 e o relatório era descartado).
- Re-medido 24/12 (Perf.kf, 497 testes no arquivo, 0 failed): conversa p50=5ms
  p95=20ms p99=20ms cpuTicks=20; pesquisa 8 consultas, 1 aceita, 0 redundantes.
- Os valores variam com a máquina e a carga (medido na máquina de
  desenvolvimento, JVM); a forma das estatísticas é determinística.

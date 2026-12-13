# Benchmarks — Kof Mind

> medido 13/12/2026 · máquina de desenvolvimento (JVM) · `kof run src/Main.kf --bench` + `kof profile`

| métrica | valor |
|---|---|
| treino da rede de intenções (160 exemplos, 80 épocas) | ~1.3 s |
| parâmetros do classificador | 20.027 (faixa de investigação: 5–20M; este é o piso mensurável) |
| latência do motor por turno (regras+memória+intenção) | ~2.7 ms |
| latência da rede neural por inferência | ~0.05 ms |
| memória do processo no pico (`kof profile` peak rss) | ~449 MB |
| acerto no conjunto de treino | 0.99 |
| acerto em validação (1/5 estratificado) | 0.59 |

## Leitura honesta

- A RAM do **processo de teste** (449 MB) inclui o compilador Kof embutido
  (`kof test --tests-only`) e a JVM; a meta de ≤256 MB refere-se ao agente em
  execução nativa — pendente de medir no binário nativo (`kof build --target native`).
- A validação 0.59 é o limite do dataset pequeno (160 frases autorais); o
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

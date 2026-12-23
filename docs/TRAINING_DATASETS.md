# Datasets de Treinamento e Avaliação (Lab Training)

> Atualizado em `2026-12-23T01:19:47+00:00` (UTC). Fonte canônica: `data/security/lab_training_cases.jsonl` (gerada por `scripts/lab_training/build_training_data.py`) e lista Kof equivalente em `src/kofmind/security/LabTrainingData.kf`.

## Procedência e sanitização

- Casos derivados de documentação textual dos 66 labs locais (`README.md`/`SOLUTION.md`/`CHALLENGES.md`), sem ler `.env` (600) e sem copiar flags, senhas, chaves ou tokens.
- Cada caso registra `id`, `lab_id`, `split`, `case_type`, `asset`, texto técnico sanitizado, rótulos esperados, `expected_positive`, proveniência e docs de origem.
- Controles benignos/negativos foram incluídos para medir falsos positivos; o dataset não afirma que um lab inteiro é benigno, apenas que aquela amostra representa comportamento legítimo/ruidoso.
- O gabarito autoral de `Eval.kf` (raciocínio, KB, política) é mantido separado do dataset de labs.

## Splits estritos por laboratório

Um laboratório pertence a exatamente um split; não há compartilhamento de lab entre calibração e holdout (verificado em código e em teste).

| Split | Casos | Positivos | Negativos/benignos | Uso |
|---|---:|---:|---:|---|
| `calibration` | 20 | 12 | 8 | Único conjunto usado para ajustar Platt (`SecCalibrator`); nunca usado como holdout. |
| `holdout` | 14 | 8 | 6 | Avaliação independente de raciocínio/calibração e holdout da política; nunca usado no ajuste. |
| `train` | 12 | 12 | 0 | Exemplos de treino da política logística (`secLabPolicyTexts`). |
| `dev` | 10 | 10 | 0 | Reservado para desenvolvimento/inspeção; não entra em ajuste de calibração. |
| `regression` | 10 | 10 | 0 | Regressão futura; não entra em ajuste de calibração. |

- Total de casos: **66**; laboratórios representados: **66**.

## Regra anti-leakage

- O calibrador Platt é ajustado SOMENTE com `SecLabTrainingCase.split == "calibration"` e avaliação usa `split == "holdout"`.
- O `Eval.kf` calcula `leakage_free` comparando os lab_ids de calibração e holdout; o teste unitário do dataset falha se um lab aparecer em mais de um split.
- Métricas autorais são reportadas antes/depois da calibração apenas para transparência; nenhum caso autoral entra no `fit`.
- Métricas de política em holdout de labs usam o split `holdout`; o treino adiciona apenas casos do split `train`.

## Métricas medidas (calibração independente)

| Conjunto | N | Brier bruto | Brier calibrado | ECE bruto | ECE calibrado |
|---|---:|---:|---:|---:|---:|
| Raciocínio autoral (não usado no fit) | 51 | 0.0726 | 0.002 | 0.2569 | 0.0361 |
| Holdout de labs (labs exclusivos) | 14 | 0.0359 | 0.0002 | 0.1807 | 0.0127 |

- Ajuste Platt: `a=2.951`, `b=0.6734`, `fit_cases=20`, `fit_exact=20`, `leakage_free=True`.
- Holdout de labs: `14/14` casos exatos; F1=`1.0`.
- Política em holdout de labs (n=14): F1 `0.7273` → `0.9333`; Brier `0.4251` → `0.0666`; acurácia `0.9286`.

> Limitação honesta: o conjunto de calibração/holdout é pequeno e derivado de documentação curada de labs; reduz ECE/Brier de forma mensurável nesses conjuntos, mas não prova calibração universal nem generalização semântica ampla.

## Reprodutibilidade

```bash
python3 scripts/lab_training/build_training_data.py
python3 scripts/lab_training/build_docs.py
kof sec eval --json
python3 scripts/lab_training/run_labs.py --rerun-failed  # somente se houver falha local; usa LAB_SUDO_PASS do ambiente
```


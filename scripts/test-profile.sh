#!/usr/bin/env bash
# Perfis de teste do kof-mind (Fase 7).
#
#   offline     (padrão) — só testes determinísticos, sem rede. É o gate de CI.
#   integration — testes que usam servidores/integrações controladas (hoje vazio).
#   live        — testes que falam com a Wikipédia de verdade (rede instável).
#
# Implementação: o runner do Kof filtra por TAG POR INCLUSÃO (--tag a,b = união).
# Todo teste offline carrega a tag "unit"; os 5 testes de rede carregam "network".
# Então:
#   offline -> --tag unit        (exclui network por construção)
#   live    -> --tag network
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
KOF="${KOF_BIN:-$HOME/Kof4j/bin/kof}"
PROFILE="${1:-offline}"
cd "$ROOT"

case "$PROFILE" in
  offline)
    echo "[profile] offline: rodando só a tag unit (sem rede, rápido)"
    exec "$KOF" test src --tests-only --module-root src --tag unit
    ;;
  slow)
    echo "[profile] slow: benchmarks pesados (150 perguntas, learning) — opt-in"
    exec "$KOF" test src --tests-only --module-root src --tag slow
    ;;
  network|live)
    echo "[profile] live: rodando só a tag network (rede real, pode flutuar)"
    exec "$KOF" test src --tests-only --module-root src --tag network
    ;;
  all)
    echo "[profile] all: tudo, inclusive rede"
    exec "$KOF" test src --tests-only --module-root src
    ;;
  *)
    echo "uso: scripts/test-profile.sh [offline|slow|live|all]" >&2
    exit 2
    ;;
esac

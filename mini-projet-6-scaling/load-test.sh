#!/usr/bin/env bash

set -euo pipefail

URL="${1:?Usage: ./load-test.sh <URL> [n] [total] [concurrence]}"
N="${2:-35}"
TOTAL="${3:-300}"
CONCURRENCY="${4:-50}"

TARGET="$URL/work?n=$N"

echo "==> Cible        : $TARGET"
echo "==> Requêtes     : $TOTAL au total, $CONCURRENCY en parallèle"
echo

if command -v hey >/dev/null 2>&1; then
  echo "==> Outil : hey"
  hey -n "$TOTAL" -c "$CONCURRENCY" "$TARGET"

else
  echo "==> 'hey' introuvable — fallback curl + xargs"
  echo "    (install conseillée : brew install hey)"
  echo

  TMP=$(mktemp)
  seq "$TOTAL" | xargs -P "$CONCURRENCY" -I{} \
    curl -s "$TARGET" -o - -w '\n' >> "$TMP"

  echo "==> Instances distinctes ayant répondu (preuve du scaling) :"
  grep -o '"instance":"[^"]*"' "$TMP" | sort | uniq -c | sort -rn
  echo
  echo "    Total réponses : $(grep -c instance "$TMP")"
  rm -f "$TMP"
fi

echo
echo "==> Vérifier le pic d'instances dans la Console Cloud Run :"
echo "    Cloud Run > service > onglet MÉTRIQUES > 'Instances de conteneur'"

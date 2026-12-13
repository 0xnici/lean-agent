#!/usr/bin/env bash
set -euo pipefail

# Caps verbose command/tool output to a hard maximum of MAX_LINES (default 200).
# Preserves head (30%) and tail (70%) with an explicit omission marker.

MAX_LINES="${1:-200}"
if ! [[ "$MAX_LINES" =~ ^[0-9]+$ ]] || [[ "$MAX_LINES" -lt 10 ]]; then
  echo "Error: max_lines must be an integer >= 10" >&2
  exit 1
fi

TMP_FILE="$(mktemp)"
trap 'rm -f "$TMP_FILE"' EXIT
cat > "$TMP_FILE"

TOTAL_LINES="$(wc -l < "$TMP_FILE" | tr -d ' ')"

if [[ "$TOTAL_LINES" -le "$MAX_LINES" ]]; then
  cat "$TMP_FILE"
  exit 0
fi

BUDGET=$((MAX_LINES - 1))
HEAD_LINES=$((BUDGET * 30 / 100))
if [[ "$HEAD_LINES" -lt 3 ]]; then HEAD_LINES=3; fi
TAIL_LINES=$((BUDGET - HEAD_LINES))
OMITTED=$((TOTAL_LINES - HEAD_LINES - TAIL_LINES))

head -n "$HEAD_LINES" "$TMP_FILE"
echo "... [compressed: ${OMITTED} middle lines omitted; total=${TOTAL_LINES}, cap=${MAX_LINES}] ..."
tail -n "$TAIL_LINES" "$TMP_FILE"

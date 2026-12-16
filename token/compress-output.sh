#!/usr/bin/env bash
set -euo pipefail

# Caps verbose output to MAX_LINES (default 200) with a structured envelope.
# Error lines are rescued BEFORE head/tail truncation (grep first), so a
# mid-output ERROR can never be silently dropped by the cap.
# Usage: compress-output.sh [--json] [--exit-code N] [--raw-file PATH] [max_lines]
# Text mode prints envelope lines, rescued error lines, then head/tail.
# JSON mode prints one object: schema_version, status, exit_code,
# total_lines, original_bytes, visible_lines, truncated, error_lines,
# raw_pointer, output. Raw input is kept at raw_pointer when truncated.

JSON=0; EXIT_CODE=0; RAW_FILE=""; MAX_LINES=200
while [[ $# -gt 0 ]]; do
  case "$1" in
    --json) JSON=1; shift ;;
    --exit-code) EXIT_CODE="${2:?--exit-code needs a value}"; shift 2 ;;
    --raw-file) RAW_FILE="${2:?--raw-file needs a value}"; shift 2 ;;
    *) MAX_LINES="$1"; shift ;;
  esac
done
if ! [[ "$MAX_LINES" =~ ^[0-9]+$ ]] || [[ "$MAX_LINES" -lt 10 ]]; then
  echo "Error: max_lines must be an integer >= 10" >&2; exit 1
fi
if ! [[ "$EXIT_CODE" =~ ^[0-9]+$ ]]; then
  echo "Error: --exit-code must be a non-negative integer" >&2; exit 1
fi

TMP_FILE="$(mktemp)"
cat > "$TMP_FILE"
TOTAL_LINES="$(wc -l < "$TMP_FILE" | tr -d ' ')"
ORIGINAL_BYTES="$(wc -c < "$TMP_FILE" | tr -d ' ')"
ERROR_RE='(^|[^A-Za-z])(ERROR|Error|error|FAIL|FAILURE|Failed|failed|Traceback|Exception|panic|FATAL|Fatal)([^A-Za-z]|$)'
ERROR_FILE="$(mktemp)"
grep -nE "$ERROR_RE" "$TMP_FILE" | head -n 50 > "$ERROR_FILE" || true
ERROR_COUNT="$(wc -l < "$ERROR_FILE" | tr -d ' ')"

TRUNCATED=0
[[ "$TOTAL_LINES" -gt "$MAX_LINES" ]] && TRUNCATED=1
STATUS="ok"
if [[ "$EXIT_CODE" -ne 0 || "$ERROR_COUNT" -gt 0 ]]; then STATUS="error"; fi

RAW_POINTER=""
if [[ "$TRUNCATED" -eq 1 ]]; then
  if [[ -n "$RAW_FILE" ]]; then cp "$TMP_FILE" "$RAW_FILE"; RAW_POINTER="$RAW_FILE";
  else RAW_POINTER="$(mktemp "${TMPDIR:-/tmp}/lean-agent-raw.XXXXXX")"; cp "$TMP_FILE" "$RAW_POINTER"; fi
fi

# Build visible body within cap: envelope(1) + error header + errors + marker + head/tail
BODY_FILE="$(mktemp)"
if [[ "$TRUNCATED" -eq 0 ]]; then
  cat "$TMP_FILE" > "$BODY_FILE"
else
  BUDGET=$((MAX_LINES - 2 - ERROR_COUNT))
  [[ "$ERROR_COUNT" -gt 0 ]] && BUDGET=$((BUDGET - 1))
  if [[ "$BUDGET" -lt 6 ]]; then BUDGET=6; fi
  HEAD_LINES=$((BUDGET * 30 / 100)); [[ "$HEAD_LINES" -lt 3 ]] && HEAD_LINES=3
  TAIL_LINES=$((BUDGET - HEAD_LINES))
  OMITTED=$((TOTAL_LINES - HEAD_LINES - TAIL_LINES))
  {
    if [[ "$ERROR_COUNT" -gt 0 ]]; then
      echo "[error-lines rescued before truncation: ${ERROR_COUNT}]"
      sed 's/^/  /' "$ERROR_FILE"
    fi
    head -n "$HEAD_LINES" "$TMP_FILE"
    echo "... [compressed: ${OMITTED} middle lines omitted; total=${TOTAL_LINES}, cap=${MAX_LINES}] ..."
    tail -n "$TAIL_LINES" "$TMP_FILE"
  } > "$BODY_FILE"
fi
VISIBLE_LINES="$(wc -l < "$BODY_FILE" | tr -d ' ')"

if [[ "$JSON" -eq 1 ]]; then
  command -v python3 >/dev/null 2>&1 || { echo "Error: --json needs python3" >&2; exit 1; }
  STATUS="$STATUS" EXIT_CODE="$EXIT_CODE" TOTAL_LINES="$TOTAL_LINES" \
  ORIGINAL_BYTES="$ORIGINAL_BYTES" VISIBLE_LINES="$VISIBLE_LINES" \
  TRUNCATED="$TRUNCATED" RAW_POINTER="$RAW_POINTER" \
  ERROR_FILE="$ERROR_FILE" BODY_FILE="$BODY_FILE" python3 - <<'PYEOF'
import json, os
errors = open(os.environ["ERROR_FILE"], encoding="utf-8", errors="replace").read().splitlines()
body = open(os.environ["BODY_FILE"], encoding="utf-8", errors="replace").read()
print(json.dumps({
    "schema_version": 1,
    "status": os.environ["STATUS"],
    "exit_code": int(os.environ["EXIT_CODE"]),
    "total_lines": int(os.environ["TOTAL_LINES"]),
    "original_bytes": int(os.environ["ORIGINAL_BYTES"]),
    "visible_lines": int(os.environ["VISIBLE_LINES"]),
    "truncated": os.environ["TRUNCATED"] == "1",
    "error_lines": errors,
    "raw_pointer": os.environ["RAW_POINTER"] or None,
    "output": body,
}, ensure_ascii=False))
PYEOF
else
  echo "[lean-agent-output status=${STATUS} exit_code=${EXIT_CODE} total_lines=${TOTAL_LINES} original_bytes=${ORIGINAL_BYTES} truncated=$([[ $TRUNCATED -eq 1 ]] && echo true || echo false) raw_pointer=${RAW_POINTER:-none}]"
  cat "$BODY_FILE"
fi
rm -f "$TMP_FILE" "$ERROR_FILE" "$BODY_FILE"

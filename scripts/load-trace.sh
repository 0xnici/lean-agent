#!/usr/bin/env bash
set -uo pipefail
# Runtime load-budget trace. Records what was actually loaded, in order,
# with exact bytes and the reason each file entered context.
# Usage: load-trace.sh --budget BYTES [--out TRACE.tsv] FILE[|REASON]...
# Exit: 0 within budget, 2 over budget, 1 usage or missing file.
BUDGET=""; OUT=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --budget) BUDGET="${2:?--budget requires bytes}"; shift 2 ;;
    --out) OUT="${2:?--out requires a path}"; shift 2 ;;
    -h|--help) sed -n '2,7p' "$0"; exit 0 ;;
    --) shift; break ;;
    -*) echo "Error: unknown option $1" >&2; exit 1 ;;
    *) break ;;
  esac
done
[[ "$BUDGET" =~ ^[0-9]+$ ]] || { echo "Error: --budget BYTES is required" >&2; exit 1; }
[[ $# -gt 0 ]] || { echo "Error: at least one FILE is required" >&2; exit 1; }
emit() { if [[ -n "$OUT" ]]; then printf '%s\n' "$1" >> "$OUT"; else printf '%s\n' "$1"; fi; }
[[ -n "$OUT" ]] && : > "$OUT"
emit $'seq\tpath\treason\tbytes\tcumulative\tbudget\tstatus'
seq=0; cumulative=0; over=0
for spec in "$@"; do
  path="${spec%%|*}"; reason="unspecified"
  [[ "$spec" == *"|"* ]] && reason="${spec#*|}"
  if [[ ! -f "$path" ]]; then
    emit "$((seq+1))	$path	$reason	0	$cumulative	$BUDGET	MISSING"
    echo "Error: missing load file: $path" >&2; exit 1
  fi
  seq=$((seq+1)); bytes="$(wc -c < "$path" | tr -d ' ')"
  cumulative=$((cumulative+bytes)); status="WITHIN"
  if [[ "$cumulative" -gt "$BUDGET" ]]; then status="OVER"; over=1; fi
  emit "$seq	$path	$reason	$bytes	$cumulative	$BUDGET	$status"
done
emit "TOTAL			$cumulative	$cumulative	$BUDGET	$([[ $over -eq 1 ]] && echo OVER || echo WITHIN)"
[[ $over -eq 1 ]] && exit 2
exit 0

#!/usr/bin/env bash
set -euo pipefail

# Per-Task, Per-Model, Per-Mode Token & Cost Telemetry Logger
# - Auto-ingests usage from provider/router JSON responses (OpenAI/OpenRouter, Anthropic, Gemini, generic)
#   capturing input, cached input, output, reasoning tokens, model, mode, and cost
# - Manual `add` remains as fallback
# - Generates overall `summary` and ISO-weekly breakdown (`weekly`) per model and per mode
#
# Usage:
#   ./token/log-usage.sh ingest <task_id> <mode> <json_file_or_dash> [cost_override_usd] [notes]
#   ./token/log-usage.sh add <task_id> <mode> <model> <in_tok> <cached_tok> <out_tok> <cost_usd> [notes] [reasoning_tok]
#   ./token/log-usage.sh summary [csv_file]
#   ./token/log-usage.sh weekly [csv_file]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CSV_FILE="${TELEMETRY_CSV:-${SCRIPT_DIR}/telemetry.csv}"

ensure_header() {
  if [[ ! -f "$CSV_FILE" ]]; then
    echo "timestamp_utc,task_id,mode,model,input_tokens,cached_tokens,output_tokens,reasoning_tokens,cost_usd,source,notes" > "$CSV_FILE"
  fi
}


validate_nonneg_int() { [[ "$1" =~ ^[0-9]+$ ]] || { echo "Error: $2 must be a non-negative integer, got '$1'." >&2; exit 1; }; }
validate_cost() { [[ "$1" =~ ^[0-9]+(\.[0-9]+)?$ ]] || { echo "Error: cost_usd must be a non-negative number, got '$1'." >&2; exit 1; }; }
append_csv() {
  local line="$1"
  if command -v flock >/dev/null 2>&1; then
    ( flock -x 9; ensure_header; printf '%s\n' "$line" >> "$CSV_FILE" ) 9>"${CSV_FILE}.lock"
  else
    ensure_header; printf '%s\n' "$line" >> "$CSV_FILE"
  fi
}

find_python() {
  if command -v python3 >/dev/null 2>&1; then
    echo "python3"
  elif command -v python >/dev/null 2>&1; then
    echo "python"
  else
    echo ""
  fi
}

cmd="${1:-}"
case "$cmd" in
  ingest)
    if [[ $# -lt 4 ]]; then
      echo "Usage: $0 ingest <task_id> <mode> <json_file_or_-> [cost_override_usd] [notes]" >&2
      exit 1
    fi
    TASK_ID="$2"
    MODE="$3"
    JSON_SRC="$4"
    COST_OVERRIDE="${5:-}"
    NOTES="${6:-}"
    NOTES="${NOTES//,/;}"

    PY_BIN="$(find_python)"
    if [[ -z "$PY_BIN" ]]; then
      echo "Error: python3/python not found for JSON auto-ingest. Use manual fallback: $0 add ..." >&2
      exit 1
    fi

    if [[ "$JSON_SRC" != "-" && ! -f "$JSON_SRC" ]]; then
      echo "Error: JSON response file not found: ${JSON_SRC}" >&2
      exit 1
    fi

    PY_PARSE_CODE='
import json, sys

src = sys.argv[1]
cost_override = sys.argv[2]

if src == "-":
    raw = sys.stdin.read()
else:
    with open(src, "r", encoding="utf-8") as fh:
        raw = fh.read()

data = json.loads(raw)

model = (
    data.get("model")
    or data.get("modelVersion")
    or (data.get("response", {}) or {}).get("model")
    or (data.get("metadata", {}) or {}).get("model")
    or "unknown-model"
)

usage = data.get("usage") or data.get("usageMetadata") or (data.get("response", {}) or {}).get("usage") or {}

in_tok = (
    usage.get("prompt_tokens")
    if usage.get("prompt_tokens") is not None else
    usage.get("input_tokens")
    if usage.get("input_tokens") is not None else
    usage.get("promptTokenCount")
    if usage.get("promptTokenCount") is not None else
    0
)

pt_details = usage.get("prompt_tokens_details") or usage.get("input_tokens_details") or {}
cached_tok = (
    pt_details.get("cached_tokens")
    if pt_details.get("cached_tokens") is not None else
    usage.get("cache_read_input_tokens")
    if usage.get("cache_read_input_tokens") is not None else
    usage.get("cachedContentTokenCount")
    if usage.get("cachedContentTokenCount") is not None else
    usage.get("cached_tokens")
    if usage.get("cached_tokens") is not None else
    0
)

out_tok = (
    usage.get("completion_tokens")
    if usage.get("completion_tokens") is not None else
    usage.get("output_tokens")
    if usage.get("output_tokens") is not None else
    usage.get("candidatesTokenCount")
    if usage.get("candidatesTokenCount") is not None else
    0
)

comp_details = usage.get("completion_tokens_details") or usage.get("output_tokens_details") or {}
reason_tok = (
    comp_details.get("reasoning_tokens")
    if comp_details.get("reasoning_tokens") is not None else
    usage.get("reasoning_tokens")
    if usage.get("reasoning_tokens") is not None else
    usage.get("thoughtsTokenCount")
    if usage.get("thoughtsTokenCount") is not None else
    0
)

cost = None
if cost_override != "":
    cost = float(cost_override)
else:
    for candidate in (
        usage.get("cost"),
        usage.get("total_cost"),
        usage.get("cost_usd"),
        data.get("cost"),
        data.get("cost_usd"),
        (data.get("metadata", {}) or {}).get("cost_usd"),
    ):
        if candidate is not None:
            cost = float(candidate)
            break
if cost is None:
    cost = 0.0

model_clean = str(model).replace(",", ";")
print(f"{model_clean}\t{int(in_tok)}\t{int(cached_tok)}\t{int(out_tok)}\t{int(reason_tok)}\t{cost:.6f}")
'

    PARSED="$("$PY_BIN" -c "$PY_PARSE_CODE" "$JSON_SRC" "$COST_OVERRIDE")"

    IFS=$'\t' read -r MODEL IN_TOK CACHED_TOK OUT_TOK REASON_TOK COST_USD <<< "$PARSED"
    TS="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    ensure_header
    validate_nonneg_int "$IN_TOK" input_tokens; validate_nonneg_int "$CACHED_TOK" cached_tokens; validate_nonneg_int "$OUT_TOK" output_tokens; validate_nonneg_int "$REASON_TOK" reasoning_tokens; validate_cost "$COST_USD"
    append_csv "${TS},${TASK_ID},${MODE},${MODEL},${IN_TOK},${CACHED_TOK},${OUT_TOK},${REASON_TOK},${COST_USD},auto-json,${NOTES}"
    echo "[telemetry:auto] Logged ${TASK_ID} (mode=${MODE}, model=${MODEL}, in=${IN_TOK}, cached=${CACHED_TOK}, out=${OUT_TOK}, reasoning=${REASON_TOK}, cost=\$${COST_USD}) -> ${CSV_FILE}"
    ;;

  add)
    if [[ $# -lt 8 ]]; then
      echo "Usage: $0 add <task_id> <mode> <model> <in_tok> <cached_tok> <out_tok> <cost_usd> [notes] [reasoning_tok]" >&2
      exit 1
    fi
    TASK_ID="$2"
    MODE="$3"
    MODEL="${4//,/;}"
    IN_TOK="$5"
    CACHED_TOK="$6"
    OUT_TOK="$7"
    COST_USD="$8"
    NOTES="${9:-}"
    NOTES="${NOTES//,/;}"
    REASON_TOK="${10:-0}"
    TS="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    ensure_header
    validate_nonneg_int "$IN_TOK" input_tokens; validate_nonneg_int "$CACHED_TOK" cached_tokens; validate_nonneg_int "$OUT_TOK" output_tokens; validate_nonneg_int "$REASON_TOK" reasoning_tokens; validate_cost "$COST_USD"
    append_csv "${TS},${TASK_ID},${MODE},${MODEL},${IN_TOK},${CACHED_TOK},${OUT_TOK},${REASON_TOK},${COST_USD},manual,${NOTES}"
    echo "[telemetry:manual] Logged ${TASK_ID} (mode=${MODE}, model=${MODEL}, cost=\$${COST_USD}) -> ${CSV_FILE}"
    ;;

  summary)
    TARGET_CSV="${2:-$CSV_FILE}"
    if [[ ! -f "$TARGET_CSV" ]]; then
      echo "No telemetry file found at ${TARGET_CSV}."
      exit 0
    fi
    echo "=== Telemetry Summary (${TARGET_CSV}) ==="
    echo "Note: Always reconcile totals against provider usage dashboard and invoice."
    awk -F',' '
      NR==1 { next }
      {
        m_runs[$4]++; m_in[$4]+=$5; m_cache[$4]+=$6; m_out[$4]+=$7; m_reas[$4]+=$8; m_cost[$4]+=$9
        mode_runs[$3]++; mode_in[$3]+=$5; mode_cache[$3]+=$6; mode_out[$3]+=$7; mode_reas[$3]+=$8; mode_cost[$3]+=$9
        tot_runs++; tot_in+=$5; tot_cache+=$6; tot_out+=$7; tot_reas+=$8; tot_cost+=$9
      }
      END {
        print "-- By Model --"
        for (m in m_runs) {
          printf "  model=%-28s runs=%-4d in=%-8d cached=%-8d out=%-8d reas=%-7d cost=$%.4f\n", m, m_runs[m], m_in[m], m_cache[m], m_out[m], m_reas[m], m_cost[m]
        }
        print "-- By Mode --"
        for (md in mode_runs) {
          printf "  mode=%-16s runs=%-4d in=%-8d cached=%-8d out=%-8d reas=%-7d cost=$%.4f\n", md, mode_runs[md], mode_in[md], mode_cache[md], mode_out[md], mode_reas[md], mode_cost[md]
        }
        printf "  TOTAL: runs=%d in=%d cached=%d out=%d reas=%d cost=$%.4f\n", tot_runs, tot_in, tot_cache, tot_out, tot_reas, tot_cost
      }
    ' "$TARGET_CSV"
    ;;

  weekly)
    TARGET_CSV="${2:-$CSV_FILE}"
    if [[ ! -f "$TARGET_CSV" ]]; then
      echo "No telemetry file found at ${TARGET_CSV}."
      exit 0
    fi
    PY_BIN="$(find_python)"
    if [[ -z "$PY_BIN" ]]; then
      echo "Error: python3/python required for ISO-week grouping. Use '$0 summary' instead." >&2
      exit 1
    fi
    PY_WEEKLY_CODE='
import csv, sys
from collections import defaultdict
from datetime import datetime

path = sys.argv[1]
by_week_model = defaultdict(lambda: [0, 0, 0, 0, 0, 0.0])
by_week_mode = defaultdict(lambda: [0, 0, 0, 0, 0, 0.0])
weeks = set()

with open(path, "r", encoding="utf-8", newline="") as fh:
    reader = csv.DictReader(fh)
    for row in reader:
        ts = row["timestamp_utc"].replace("Z", "+00:00")
        dt = datetime.fromisoformat(ts)
        iso_year, iso_week, _ = dt.isocalendar()
        wk = f"{iso_year}-W{iso_week:02d}"
        weeks.add(wk)
        in_t = int(row["input_tokens"])
        ca_t = int(row["cached_tokens"])
        ou_t = int(row["output_tokens"])
        re_t = int(row.get("reasoning_tokens") or 0)
        cost = float(row["cost_usd"])
        for bucket in (by_week_model[(wk, row["model"])], by_week_mode[(wk, row["mode"])]):
            bucket[0] += 1
            bucket[1] += in_t
            bucket[2] += ca_t
            bucket[3] += ou_t
            bucket[4] += re_t
            bucket[5] += cost

print(f"=== Weekly Telemetry Report ({path}) ===")
print("Note: Measure real savings against provider usage dashboard and monthly invoice.")
for wk in sorted(weeks):
    print(f"\n[Week {wk}]")
    print("  By Model:")
    for (w, model), v in sorted(by_week_model.items()):
        if w == wk:
            print(f"    model={model:<28} runs={v[0]:<4} in={v[1]:<8} cached={v[2]:<8} out={v[3]:<8} reas={v[4]:<7} cost=${v[5]:.4f}")
    print("  By Mode:")
    for (w, mode), v in sorted(by_week_mode.items()):
        if w == wk:
            print(f"    mode={mode:<16} runs={v[0]:<4} in={v[1]:<8} cached={v[2]:<8} out={v[3]:<8} reas={v[4]:<7} cost=${v[5]:.4f}")
'
    "$PY_BIN" -c "$PY_WEEKLY_CODE" "$TARGET_CSV"
    ;;

  *)
    echo "Usage: $0 {ingest|add|summary|weekly} ..." >&2
    exit 1
    ;;
esac

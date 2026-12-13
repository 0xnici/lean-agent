#!/usr/bin/env bash
set -euo pipefail

# Lean Agent - Multi-Agent Async Bridge Dispatcher
# Features:
# - Commands: run, status, read (max 200 lines), stop (process-group kill)
# - Non-blocking flock per lane (1 active ticket per lane, fd closed in worker)
# - Hard timeout (default 900s, override via BRIDGE_TIMEOUT_SEC)
# - Automatic Task Envelope prepended to prompt.txt
# - Clean separation: prompt.txt, result.md (stdout), run.log (stderr), status.json

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
JOBS_ROOT="${BRIDGE_JOBS_DIR:-${SCRIPT_DIR}/jobs}"
TIMEOUT_SEC="${BRIDGE_TIMEOUT_SEC:-900}"
WORKER_CMD="${BRIDGE_WORKER_CMD:-}"

mkdir -p "${JOBS_ROOT}/locks"

usage() {
  cat <<EOF
Usage:
  ./bridge/dispatch.sh run <lane> <role:map|deep|custom> <prompt_file>
  ./bridge/dispatch.sh status [lane]
  ./bridge/dispatch.sh read <lane> [ticket_id] [max_lines<=200]
  ./bridge/dispatch.sh stop <lane>

Environment variables:
  BRIDGE_WORKER_CMD   Worker script/command taking prompt file path as final arg
                      See bridge/RUNNERS.md for Hermes, Claude Code, Codex, generic examples.
  BRIDGE_TIMEOUT_SEC  Hard timeout in seconds (default: 900)
  BRIDGE_JOBS_DIR     Directory for tickets and locks (default: bridge/jobs)
EOF
}

validate_lane() {
  local lane="$1"
  if ! [[ "$lane" =~ ^[a-zA-Z0-9_-]+$ ]]; then
    echo "Error: Invalid lane name '${lane}'." >&2
    exit 1
  fi
}

envelope_for_role() {
  local role="$1"
  case "$role" in
    map)
      echo "[TASK ENVELOPE: MAPPING ONLY. Focus on surface discovery, structure, and ranked hypotheses. Do not execute destructive or invasive actions. Follow existing workspace protocols without modifying configs.]"
      ;;
    deep)
      echo "[TASK ENVELOPE: ISOLATED DEEP-DIVE (1 TICKET). Do not run broad recon. Verify this single hypothesis in isolation and return raw reproducible evidence and concrete impact.]"
      ;;
    custom)
      echo "[TASK ENVELOPE: SCOPED WORKER TASK. Stay strictly inside the stated task boundaries and never alter system configs or gateways.]"
      ;;
    *)
      echo "Error: Invalid role '${role}'. Use map, deep, or custom." >&2
      exit 1
      ;;
  esac
}

is_lane_busy() {
  local lock_file="${JOBS_ROOT}/locks/${1}.lock"
  if [[ ! -f "$lock_file" ]]; then
    return 1
  fi
  if flock -n "$lock_file" true 2>/dev/null; then
    return 1
  else
    return 0
  fi
}

cmd="${1:-}"
case "$cmd" in
  run)
    if [[ $# -lt 4 ]]; then
      usage
      exit 1
    fi
    LANE="$2"
    ROLE="$3"
    SRC_PROMPT="$4"
    validate_lane "$LANE"
    ENVELOPE="$(envelope_for_role "$ROLE")"

    if [[ ! -f "$SRC_PROMPT" ]]; then
      echo "Error: Prompt file not found: ${SRC_PROMPT}" >&2
      exit 1
    fi
    if [[ -z "$WORKER_CMD" ]]; then
      echo "Error: BRIDGE_WORKER_CMD is not set. See bridge/RUNNERS.md for examples." >&2
      exit 1
    fi

    LOCK_FILE="${JOBS_ROOT}/locks/${LANE}.lock"
    if is_lane_busy "$LANE"; then
      echo "Error: Lane '${LANE}' is BUSY (1 active ticket max per lane)." >&2
      exit 1
    fi

    for lf in "${JOBS_ROOT}/locks"/*.lock; do
      [[ -e "$lf" ]] || continue
      OTHER_LANE="$(basename "$lf" .lock)"
      if [[ "$OTHER_LANE" != "$LANE" ]] && is_lane_busy "$OTHER_LANE"; then
        echo "[pacing-warn] Another lane ('${OTHER_LANE}') is currently RUNNING. Watch shared model rate limits." >&2
      fi
    done

    TICKET_ID="${LANE}-$(date -u +%Y%m%d-%H%M%S)-$$"
    JOB_DIR="${JOBS_ROOT}/${LANE}/${TICKET_ID}"
    mkdir -p "$JOB_DIR"
    echo "$TICKET_ID" > "${JOBS_ROOT}/${LANE}/LATEST"

    {
      echo "$ENVELOPE"
      echo ""
      cat "$SRC_PROMPT"
    } > "${JOB_DIR}/prompt.txt"

    setsid bash -c '
      set -uo pipefail
      LOCK_FILE="$1"
      JOB_DIR="$2"
      TIMEOUT_SEC="$3"
      WORKER_CMD="$4"
      LANE="$5"
      TICKET_ID="$6"

      exec 9>"$LOCK_FILE"
      if ! flock -n 9; then
        exit 99
      fi

      PGID="$(ps -o pgid= -p $$ | tr -d " ")"
      PROC_START="$(ps -o lstart= -p $$ | sed "s/^ *//")"
      START_TS="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
      cat > "${JOB_DIR}/status.json.tmp" <<JSON
{"ticket_id":"${TICKET_ID}","lane":"${LANE}","status":"RUNNING","exit_code":null,"pgid":${PGID},"pid":$$,"proc_start":"${PROC_START}","start_ts":"${START_TS}","end_ts":null}
JSON
      mv "${JOB_DIR}/status.json.tmp" "${JOB_DIR}/status.json"
      read -r -a WORKER_ARGV <<< "$WORKER_CMD"
      timeout --foreground "$TIMEOUT_SEC" "${WORKER_ARGV[@]}" "${JOB_DIR}/prompt.txt" \
        9>&- < /dev/null > "${JOB_DIR}/result.md" 2> "${JOB_DIR}/run.log"
      RC=$?

      END_TS="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
      FINAL_STATUS="DONE"
      if [[ "$RC" -eq 124 ]]; then
        FINAL_STATUS="TIMEOUT"
      elif [[ "$RC" -ne 0 ]]; then
        FINAL_STATUS="FAILED"
      fi

      cat > "${JOB_DIR}/status.json.tmp" <<JSON
{"ticket_id":"${TICKET_ID}","lane":"${LANE}","status":"${FINAL_STATUS}","exit_code":${RC},"pgid":${PGID},"pid":$$,"proc_start":"${PROC_START}","start_ts":"${START_TS}","end_ts":"${END_TS}"}
JSON
      mv "${JOB_DIR}/status.json.tmp" "${JOB_DIR}/status.json"
    ' _ "$LOCK_FILE" "$JOB_DIR" "$TIMEOUT_SEC" "$WORKER_CMD" "$LANE" "$TICKET_ID" \
      </dev/null >/dev/null 2>&1 &

    for _ in 1 2 3 4 5 6 7 8 9 10; do
      [[ -f "${JOB_DIR}/status.json" ]] && break
      sleep 0.1
    done

    echo "[dispatched] lane=${LANE} ticket=${TICKET_ID} job_dir=${JOB_DIR}"
    ;;

  status)
    LANE_FILTER="${2:-}"
    if [[ -n "$LANE_FILTER" ]]; then
      validate_lane "$LANE_FILTER"
      LANES=("$LANE_FILTER")
    else
      LANES=()
      if [[ -d "$JOBS_ROOT" ]]; then
        for d in "${JOBS_ROOT}"/*; do
          [[ -d "$d" ]] || continue
          B="$(basename "$d")"
          [[ "$B" == "locks" ]] && continue
          LANES+=("$B")
        done
      fi
    fi

    if [[ "${#LANES[@]}" -eq 0 ]]; then
      echo "No bridge lanes recorded yet."
      exit 0
    fi

    for lane in "${LANES[@]}"; do
      STATE="IDLE"
      if is_lane_busy "$lane"; then STATE="BUSY"; fi
      LATEST_FILE="${JOBS_ROOT}/${lane}/LATEST"
      if [[ -f "$LATEST_FILE" ]]; then
        TID="$(cat "$LATEST_FILE")"
        SJSON="${JOBS_ROOT}/${lane}/${TID}/status.json"
        if [[ -f "$SJSON" ]]; then
          echo "lane=${lane} lock=${STATE} latest=${TID} meta=$(cat "$SJSON")"
        else
          echo "lane=${lane} lock=${STATE} latest=${TID} meta=initializing"
        fi
      else
        echo "lane=${lane} lock=${STATE} latest=none"
      fi
    done
    ;;

  read)
    if [[ $# -lt 2 ]]; then
      usage
      exit 1
    fi
    LANE="$2"
    validate_lane "$LANE"
    TID="${3:-}"
    MAX_LINES="${4:-200}"
    if ! [[ "$MAX_LINES" =~ ^[0-9]+$ ]] || [[ "$MAX_LINES" -gt 200 ]]; then
      MAX_LINES=200
    fi

    if [[ -z "$TID" ]]; then
      if [[ ! -f "${JOBS_ROOT}/${LANE}/LATEST" ]]; then
        echo "Error: No tickets found for lane '${LANE}'." >&2
        exit 1
      fi
      TID="$(cat "${JOBS_ROOT}/${LANE}/LATEST")"
    fi

    JOB_DIR="${JOBS_ROOT}/${LANE}/${TID}"
    if [[ ! -d "$JOB_DIR" ]]; then
      echo "Error: Ticket directory not found: ${JOB_DIR}" >&2
      exit 1
    fi

    echo "=== STATUS ==="
    if [[ -f "${JOB_DIR}/status.json" ]]; then
      cat "${JOB_DIR}/status.json"
    else
      echo '{"status":"UNKNOWN"}'
    fi
    echo "=== RESULT (max ${MAX_LINES} lines) ==="
    if [[ -f "${JOB_DIR}/result.md" ]]; then
      tail -n "$MAX_LINES" "${JOB_DIR}/result.md"
    else
      echo "(no result.md yet)"
    fi
    ;;

  stop)
    if [[ $# -lt 2 ]]; then
      usage
      exit 1
    fi
    LANE="$2"
    validate_lane "$LANE"
    LATEST_FILE="${JOBS_ROOT}/${LANE}/LATEST"
    if [[ ! -f "$LATEST_FILE" ]]; then
      echo "No active ticket found for lane '${LANE}'."
      exit 0
    fi
    TID="$(cat "$LATEST_FILE")"
    JOB_DIR="${JOBS_ROOT}/${LANE}/${TID}"
    SJSON="${JOB_DIR}/status.json"
    if [[ ! -f "$SJSON" ]]; then
      echo "No status.json for ticket '${TID}'."
      exit 0
    fi
    PGID="$(grep -oE '"pgid":[0-9]+' "$SJSON" | head -n 1 | cut -d':' -f2 || true)"
    PID="$(grep -oE '"pid":[0-9]+' "$SJSON" | head -n 1 | cut -d':' -f2 || true)"
    RECORDED_START="$(sed -n 's/.*"proc_start":"\([^"]*\)".*/\1/p' "$SJSON" | head -n 1)"
    # Verify process identity before kill: PID must exist, belong to recorded PGID,
    # and start time must match the record, guarding against PID reuse.
    if [[ -n "$PID" && "$PID" -gt 1 ]] && kill -0 "$PID" 2>/dev/null; then
      LIVE_PGID="$(ps -o pgid= -p "$PID" 2>/dev/null | tr -d ' ')"
      LIVE_START="$(ps -o lstart= -p "$PID" 2>/dev/null | sed 's/^ *//')"
      if [[ -n "$PGID" && "$LIVE_PGID" != "$PGID" ]]; then
        echo "Error: PID ${PID} PGID mismatch (recorded ${PGID}, live ${LIVE_PGID}). Refusing kill." >&2; exit 1
      fi
      if [[ -n "$RECORDED_START" && "$LIVE_START" != "$RECORDED_START" ]]; then
        echo "Error: PID ${PID} start time mismatch, possible PID reuse. Refusing kill." >&2; exit 1
      fi
    else
      PGID=""; PID=""
    fi
    if [[ -n "$PGID" && "$PGID" -gt 1 ]]; then
      kill -TERM -- "-${PGID}" 2>/dev/null || true
    fi
    if [[ -n "$PID" && "$PID" -gt 1 ]]; then
      kill -TERM "$PID" 2>/dev/null || true
    fi
    sleep 0.2
    if [[ -n "$PGID" && "$PGID" -gt 1 ]]; then
      kill -KILL -- "-${PGID}" 2>/dev/null || true
    fi
    if [[ -n "$PID" && "$PID" -gt 1 ]]; then
      kill -KILL "$PID" 2>/dev/null || true
    fi
    END_TS="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    cat > "${SJSON}.tmp" <<JSON
{"ticket_id":"${TID}","lane":"${LANE}","status":"STOPPED","exit_code":143,"pgid":${PGID:-0},"pid":${PID:-0},"start_ts":null,"end_ts":"${END_TS}"}
JSON
    mv "${SJSON}.tmp" "$SJSON"
    echo "[stopped] lane=${LANE} ticket=${TID} pgid=${PGID:-unknown}"
    ;;

  *)
    usage
    exit 1
    ;;
esac

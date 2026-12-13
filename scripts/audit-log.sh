#!/usr/bin/env bash
set -euo pipefail
# Append-only audit log. Never log secrets.
# Usage: audit-log.sh <log_file> <agent> <task_id> <event> <detail>
LOG="${1:?log file}"; AGENT="${2:-unknown}"; TASK="${3:-none}"; EVENT="${4:?event}"; DETAIL="${5:-}"
case "$DETAIL" in *api_key*|*password*|*secret*|*token=*) DETAIL="[redacted]";; esac
TS="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
LINE="${TS} agent=${AGENT} task=${TASK} event=${EVENT} detail=${DETAIL}"
if command -v flock >/dev/null 2>&1; then ( flock -x 9; printf '%s\n' "$LINE" >> "$LOG" ) 9>"${LOG}.lock"; else printf '%s\n' "$LINE" >> "$LOG"; fi

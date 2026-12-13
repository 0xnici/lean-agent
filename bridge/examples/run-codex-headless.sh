#!/usr/bin/env bash
set -euo pipefail

# Headless Codex CLI runner for bridge/dispatch.sh (isolated non-interactive exec)
PROMPT_FILE="${1:?Prompt file path required}"
CODEX_BIN="${CODEX_BIN:-codex}"
WORKDIR="${CODEX_WORKDIR:-$PWD}"
SANDBOX_MODE="${CODEX_SANDBOX_MODE:-read-only}"

"$CODEX_BIN" exec --cd "$WORKDIR" --sandbox "$SANDBOX_MODE" - < "$PROMPT_FILE"

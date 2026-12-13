#!/usr/bin/env bash
set -euo pipefail

# Headless Claude Code runner for bridge/dispatch.sh (ephemeral isolated session)
PROMPT_FILE="${1:?Prompt file path required}"
CLAUDE_BIN="${CLAUDE_BIN:-claude}"
EXTRA_ARGS="${CLAUDE_EXTRA_ARGS:-}"

# shellcheck disable=SC2086
"$CLAUDE_BIN" -p "$(cat "$PROMPT_FILE")" --no-session-persistence --output-format text $EXTRA_ARGS

#!/usr/bin/env bash
set -euo pipefail

# Headless Hermes runner for bridge/dispatch.sh
PROMPT_FILE="${1:?Prompt file path required}"
PROFILE_HOME="${HERMES_PROFILE_HOME:?Set HERMES_PROFILE_HOME to target Hermes profile directory}"
HERMES_BIN="${HERMES_BIN:-hermes}"

HERMES_HOME="$PROFILE_HOME" "$HERMES_BIN" chat --query-file "$PROMPT_FILE" --oneshot

#!/usr/bin/env bash
set -euo pipefail

# Generic headless runner wrapper for bridge/dispatch.sh
PROMPT_FILE="${1:?Prompt file path required}"
CLI_CMD="${GENERIC_CLI_CMD:?Set GENERIC_CLI_CMD (e.g., 'my-cli --oneshot --file')}"

# shellcheck disable=SC2086
exec $CLI_CMD "$PROMPT_FILE"

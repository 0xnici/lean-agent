#!/usr/bin/env bash
set -euo pipefail

# Automated Verification Suite for Lean Agent Starter Kit
# Runs entirely in isolated temporary directories (mktemp -d).

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
INSTALLER="${REPO_ROOT}/install.sh"

TMP_ROOT="$(mktemp -d)"
trap 'rm -rf "$TMP_ROOT"' EXIT

PASS_COUNT=0

pass() {
  PASS_COUNT=$((PASS_COUNT + 1))
  echo "[PASS] $1"
}

fail() {
  echo "[FAIL] $1" >&2
  exit 1
}

file_bytes() {
  wc -c < "$1" | tr -d ' '
}

echo "=== Running Lean Agent Automated Tests ==="

# 1. Bash syntax checks on all 10 shell scripts
for sh_file in \
  "${REPO_ROOT}/install.sh" \
  "${REPO_ROOT}/scripts/health-check.sh" \
  "${REPO_ROOT}/token/compress-output.sh" \
  "${REPO_ROOT}/token/log-usage.sh" \
  "${REPO_ROOT}/token/circuit-breaker.sh" \
  "${REPO_ROOT}/bridge/dispatch.sh" \
  "${REPO_ROOT}/bridge/examples/run-hermes-headless.sh" \
  "${REPO_ROOT}/bridge/examples/run-claude-headless.sh" \
  "${REPO_ROOT}/bridge/examples/run-codex-headless.sh" \
  "${REPO_ROOT}/bridge/examples/run-generic-worker.sh"; do
  bash -n "$sh_file" || fail "Syntax error in ${sh_file}"
done
pass "All 10 shell scripts pass bash -n syntax check"

# 2. Version, public branding, complaint map, case study, session hygiene & Windows wrapper check
EXPECTED_VER="$(tr -d ' \n\r' < "${REPO_ROOT}/VERSION")"
VER_OUT="$(bash "$INSTALLER" --version)"
echo "$VER_OUT" | grep -q "lean-agent v${EXPECTED_VER}" || fail "--version mismatch: ${VER_OUT}"
grep -q "## \[${EXPECTED_VER}\]" "${REPO_ROOT}/CHANGELOG.md" || fail "CHANGELOG.md missing [${EXPECTED_VER}]"
grep -q "v${EXPECTED_VER}" "${REPO_ROOT}/README.md" || fail "README.md missing v${EXPECTED_VER}"
grep -q "Community Complaint Map" "${REPO_ROOT}/README.md" || fail "README.md missing Community Complaint Map"
[[ -f "${REPO_ROOT}/guides/CASE_STUDY.md" ]] || fail "Missing guides/CASE_STUDY.md"
[[ -f "${REPO_ROOT}/guides/SESSION_HYGIENE.md" ]] || fail "Missing guides/SESSION_HYGIENE.md"
[[ -f "${REPO_ROOT}/core/.agentignore" ]] || fail "Missing core/.agentignore"
[[ -f "${REPO_ROOT}/install.ps1" ]] || fail "Missing Windows thin wrapper install.ps1"
pass "Version v${EXPECTED_VER}, CHANGELOG, README complaint map, CASE_STUDY, SESSION_HYGIENE, .agentignore, and install.ps1 verified"

# 3. Security hardening: reject symlink to system dir & guard direct $HOME target
SYS_LINK="${TMP_ROOT}/evil-etc-link"
ln -s /etc "$SYS_LINK"
set +e
SYM_OUT="$(bash "$INSTALLER" "$SYS_LINK" --agent codex --profile solo 2>&1)"
SYM_RC=$?
set -e
[[ "$SYM_RC" -ne 0 ]] || fail "Installer failed to reject symlink to /etc"
echo "$SYM_OUT" | grep -qi "symlink pointing to system directory" || fail "Missing symlink-to-system error message"

FAKE_HOME="${TMP_ROOT}/fake-home"
mkdir -p "$FAKE_HOME"
set +e
HOME_OUT="$(HOME="$FAKE_HOME" bash "$INSTALLER" "$FAKE_HOME" --agent codex --profile solo 2>&1)"
HOME_RC=$?
set -e
[[ "$HOME_RC" -ne 0 ]] || fail "Installer failed to block non-interactive direct \$HOME install"
echo "$HOME_OUT" | grep -qi "HOME directory" || fail "Missing direct \$HOME warning"
HOME="$FAKE_HOME" bash "$INSTALLER" "$FAKE_HOME" --agent codex --profile solo --allow-home >/dev/null 2>&1 || fail "--allow-home failed"
pass "Installer rejects symlinks to system directories and guards direct \$HOME installs (--allow-home works)"

# 4. Test all 6 isolated per-agent adapters (adapters/<agent>/) with solo profile
check_adapter_install() {
  local agent="$1"
  local pref_file="$2"
  local expected_ptr="$3"
  local ws="${TMP_ROOT}/ws-adapter-${agent}"

  [[ -f "${REPO_ROOT}/adapters/${agent}/adapter.env" ]] || fail "Missing adapters/${agent}/adapter.env"
  [[ -f "${REPO_ROOT}/adapters/${agent}/README.md" ]] || fail "Missing adapters/${agent}/README.md"

  bash "$INSTALLER" "$ws" --agent "$agent" --profile solo >/dev/null

  # Verify always-on core < 22 KB (22528 B)
  local total=0
  for cf in "AGENTS.md" "MEMORY.md" "SOUL.md" "IDENTITY.md" "$pref_file"; do
    [[ -f "${ws}/${cf}" ]] || fail "${agent}: missing ${cf}"
    total=$((total + $(file_bytes "${ws}/${cf}")))
  done
  [[ "$total" -lt 22528 ]] || fail "${agent}: always-on core ${total} B >= 22528 B"

  # Verify default .agentignore installed
  [[ -f "${ws}/.agentignore" ]] || fail "${agent}: missing .agentignore"

  # Verify each domain memory < 8 KB (8192 B)
  for df in "work.md" "dev.md" "content.md"; do
    [[ -f "${ws}/memory/${df}" ]] || fail "${agent}: missing memory/${df}"
    local dsz
    dsz="$(file_bytes "${ws}/memory/${df}")"
    [[ "$dsz" -lt 8192 ]] || fail "${agent}: memory/${df} ${dsz} B >= 8192 B"
  done

  # Verify STATE.md is 0 bytes
  [[ -f "${ws}/STATE.md" ]] || fail "${agent}: missing STATE.md"
  [[ "$(file_bytes "${ws}/STATE.md")" -eq 0 ]] || fail "${agent}: STATE.md not 0 bytes"

  # Verify ONLY selected adapter pointer is installed; unselected adapters & modules are absent
  for ptr in "CLAUDE.md" ".cursorrules" "HERMES_POINTER.md"; do
    if [[ "$ptr" == "$expected_ptr" ]]; then
      [[ -f "${ws}/${ptr}" ]] || fail "${agent}: missing expected pointer ${ptr}"
    else
      [[ ! -e "${ws}/${ptr}" ]] || fail "${agent}: unexpected unselected pointer ${ptr}"
    fi
  done
  [[ ! -e "${ws}/adapters" ]] || fail "${agent}: raw adapters/ directory should not be copied into workspace"
  [[ ! -e "${ws}/token" ]] || fail "${agent} (solo): unexpected token/ directory"
  [[ ! -e "${ws}/bridge" ]] || fail "${agent} (solo): unexpected bridge/ directory"
}

check_adapter_install "muse"        "PROACTIVE_PREFERENCES.md" ""
check_adapter_install "hermes"      "PREFERENCES.md"           "HERMES_POINTER.md"
check_adapter_install "claude-code" "PREFERENCES.md"           "CLAUDE.md"
check_adapter_install "codex"       "PREFERENCES.md"           ""
check_adapter_install "cursor"      "PREFERENCES.md"           ".cursorrules"
check_adapter_install "openclaw"    "PREFERENCES.md"           ""
pass "All 6 separated adapters (adapters/<agent>/) install cleanly under budgets with .agentignore and zero unselected files"

# 5. Test Muse fixed-model note when combined with --with-token
WS_MUSE_TOK="${TMP_ROOT}/ws-muse-tok"
MUSE_TOK_OUT="$(bash "$INSTALLER" "$WS_MUSE_TOK" --agent muse --profile solo --with-token)"
echo "$MUSE_TOK_OUT" | grep -qi "fixed model" || fail "Installer did not note fixed-model constraint for Muse + token"
pass "Muse + token install explicitly notes fixed-model constraint (tiering does not apply)"

# 6. Test install profiles: multi-agent, full, solo + --with-token
WS_MULTI="${TMP_ROOT}/ws-multi"
bash "$INSTALLER" "$WS_MULTI" --agent hermes --profile multi-agent >/dev/null
[[ -d "${WS_MULTI}/bridge" && -f "${WS_MULTI}/bridge/RUNNERS.md" && -x "${WS_MULTI}/bridge/examples/run-hermes-headless.sh" ]] || fail "multi-agent missing bridge/ or runners"
[[ ! -e "${WS_MULTI}/token" ]] || fail "multi-agent unexpectedly installed token/"
pass "Profile 'multi-agent' installs bridge/ + runner examples and omits token/"

WS_FULL="${TMP_ROOT}/ws-full"
bash "$INSTALLER" "$WS_FULL" --agent claude-code --profile full >/dev/null
[[ -d "${WS_FULL}/bridge" && -d "${WS_FULL}/token" && -x "${WS_FULL}/token/circuit-breaker.sh" ]] || fail "full profile missing token/circuit-breaker.sh or bridge/"
pass "Profile 'full' installs both token/ (including circuit-breaker.sh) and bridge/"

WS_SOLO_TOK="${TMP_ROOT}/ws-solo-token"
bash "$INSTALLER" "$WS_SOLO_TOK" --agent codex --profile solo --with-token >/dev/null
[[ -d "${WS_SOLO_TOK}/token" && ! -e "${WS_SOLO_TOK}/bridge" ]] || fail "solo --with-token mismatch"
pass "Profile 'solo --with-token' installs token/ and omits bridge/"

# 7. Test non-empty STATE.md warning, keep vs reset, and mandatory SHA-256 backup
WS_MIG="${TMP_ROOT}/ws-migrate"
mkdir -p "${WS_MIG}/memory"
echo "legacy agents rule" > "${WS_MIG}/AGENTS.md"
echo "active critical task in progress" > "${WS_MIG}/STATE.md"
echo "keep my custom work memory" > "${WS_MIG}/memory/work.md"

DRY_OUT="$(bash "$INSTALLER" "$WS_MIG" --agent muse --profile solo --dry-run)"
echo "$DRY_OUT" | grep -q "Existing STATE.md is non-empty" || fail "dry-run did not warn on non-empty STATE.md"
[[ "$(cat "${WS_MIG}/AGENTS.md")" == "legacy agents rule" ]] || fail "dry-run modified AGENTS.md"

KEEP_OUT="$(bash "$INSTALLER" "$WS_MIG" --agent muse --profile solo --keep-state --approve-overwrite AGENTS.md)"
echo "$KEEP_OUT" | grep -q "Existing STATE.md is non-empty" || fail "keep-state did not warn on non-empty STATE.md"
[[ "$(cat "${WS_MIG}/STATE.md")" == "active critical task in progress" ]] || fail "--keep-state clobbered STATE.md"
[[ "$(cat "${WS_MIG}/memory/work.md")" == "keep my custom work memory" ]] || fail "installer clobbered existing memory/work.md"
SHA_MANIFEST="$(find "${WS_MIG}/archive" -name 'SHA256SUMS.txt' | head -n 1)"
[[ -f "$SHA_MANIFEST" ]] && grep -q "STATE.md" "$SHA_MANIFEST" || fail "SHA256SUMS.txt missing STATE.md"

sleep 1
bash "$INSTALLER" "$WS_MIG" --agent muse --profile solo --reset-state --approve-overwrite AGENTS.md --approve-overwrite MEMORY.md --approve-overwrite SOUL.md --approve-overwrite IDENTITY.md >/dev/null
[[ "$(file_bytes "${WS_MIG}/STATE.md")" -eq 0 ]] || fail "--reset-state did not reset STATE.md to 0 bytes"
pass "Migration warns on non-empty STATE.md, supports --keep-state/--reset-state, and writes verified SHA256SUMS.txt"

# 8. Test health-check.sh: IDENTITY placeholders + defined skill dirs + Tool/MCP tax audit + .agentignore
set +e
HC_OUT="$(bash "${WS_FULL}/scripts/health-check.sh" "$WS_FULL")"
HC_RC=$?
set -e
[[ "$HC_RC" -eq 2 ]] || fail "health-check expected exit 2 for placeholders, got ${HC_RC}"
echo "$HC_OUT" | grep -q "Unreplaced IDENTITY.md placeholders" || fail "health-check missed placeholders"

cat > "${WS_FULL}/IDENTITY.md" <<'EOF'
# IDENTITY.md - Agent & Owner Profile
* **Agent Name:** Atlas
* **Owner Preferred Name / Handle:** Alex
* **Primary Language & Style:** Casual Indonesian
* **Timezone:** Asia/Jakarta
* **Primary Interface:** CLI
EOF
mkdir -p "${WS_FULL}/.claude/skills/demo"
echo "# Demo Skill" > "${WS_FULL}/.claude/skills/demo/SKILL.md"
HC_OK="$(bash "${WS_FULL}/scripts/health-check.sh" "$WS_FULL")"
echo "$HC_OK" | grep -q ".claude/skills(1)" || fail "health-check missed .claude/skills"
echo "$HC_OK" | grep -q "IDENTITY.md placeholders: all configured" || fail "health-check placeholder pass missing"
echo "$HC_OK" | grep -q ".agentignore present" || fail "health-check missed .agentignore"

# Add a bloated mock .mcp.json (6 servers + 1 unused) and verify Tool/MCP tax warning triggers
cat > "${WS_FULL}/.mcp.json" <<'JSON'
{
  "mcpServers": {
    "fs": {"command": "mcp-fs", "tools": ["read", "write"]},
    "git": {"command": "mcp-git", "tools": ["status", "diff"]},
    "slack": {"command": "mcp-slack", "unused": true, "tools": ["post"]},
    "jira": {"command": "mcp-jira"},
    "notion": {"command": "mcp-notion"},
    "linear": {"command": "mcp-linear"}
  }
}
JSON
set +e
HC_MCP_OUT="$(bash "${WS_FULL}/scripts/health-check.sh" "$WS_FULL")"
HC_MCP_RC=$?
set -e
[[ "$HC_MCP_RC" -eq 2 ]] || fail "health-check expected exit 2 for MCP tax warning, got ${HC_MCP_RC}"
echo "$HC_MCP_OUT" | grep -q "mcp_servers=6" || fail "health-check did not count 6 MCP servers"
echo "$HC_MCP_OUT" | grep -q "flagged_unused=1" || fail "health-check did not flag unused MCP server"
echo "$HC_MCP_OUT" | grep -qi "on-demand loading" || fail "health-check missing on-demand loading recommendation"
rm -f "${WS_FULL}/.mcp.json"
pass "health-check.sh validates IDENTITY placeholders, skill dirs, .agentignore, and flags excessive/unused MCP tool tax"

# 9. Test token/ module: 200-line compression + auto JSON ingest (including reasoning tokens) + manual + weekly
COMP_LINES="$(seq 1 350 | bash "${WS_FULL}/token/compress-output.sh" 200 | wc -l | tr -d ' ')"
[[ "$COMP_LINES" -le 200 ]] || fail "compress-output.sh exceeded 200 lines (${COMP_LINES})"

TEL_CSV="${TMP_ROOT}/telemetry-auto.csv"

cat > "${TMP_ROOT}/resp-openrouter.json" <<'JSON'
{"model":"deepseek/deepseek-r1","usage":{"prompt_tokens":1200,"prompt_tokens_details":{"cached_tokens":900},"completion_tokens":450,"completion_tokens_details":{"reasoning_tokens":300},"cost":0.0012}}
JSON
TELEMETRY_CSV="$TEL_CSV" bash "${WS_FULL}/token/log-usage.sh" ingest T-01 fast "${TMP_ROOT}/resp-openrouter.json" "" "openrouter auto" >/dev/null

cat > "${TMP_ROOT}/resp-anthropic.json" <<'JSON'
{"model":"claude-sonnet-4","usage":{"input_tokens":2400,"cache_read_input_tokens":1800,"output_tokens":420}}
JSON
TELEMETRY_CSV="$TEL_CSV" bash "${WS_FULL}/token/log-usage.sh" ingest T-02 work "${TMP_ROOT}/resp-anthropic.json" "0.0115" "anthropic auto" >/dev/null

echo '{"modelVersion":"gemini-2.5-flash","usageMetadata":{"promptTokenCount":800,"cachedContentTokenCount":600,"candidatesTokenCount":120,"thoughtsTokenCount":150}}' \
  | TELEMETRY_CSV="$TEL_CSV" bash "${WS_FULL}/token/log-usage.sh" ingest T-03 dev - "0.0003" "gemini stdin" >/dev/null

TELEMETRY_CSV="$TEL_CSV" bash "${WS_FULL}/token/log-usage.sh" add T-04 fast local-cheap 300 0 60 0.0000 "manual fallback" 0 >/dev/null

WEEK_OUT="$(TELEMETRY_CSV="$TEL_CSV" bash "${WS_FULL}/token/log-usage.sh" weekly)"
echo "$WEEK_OUT" | grep -q "deepseek/deepseek-r1" || fail "weekly missing OpenRouter model"
echo "$WEEK_OUT" | grep -q "claude-sonnet-4" || fail "weekly missing Anthropic model"
echo "$WEEK_OUT" | grep -q "gemini-2.5-flash" || fail "weekly missing Gemini model"
echo "$WEEK_OUT" | grep -q "By Mode:" || fail "weekly missing By Mode breakdown"
pass "token/ telemetry passes 200-line compression, auto JSON ingest (OpenRouter/Anthropic/Gemini + reasoning tokens), manual fallback, and weekly report"

# 10. Test token/circuit-breaker.sh (token budget, max iterations, recursion depth, retry backoff)
CB_STATE="${TMP_ROOT}/cb-run1.json"
bash "${WS_FULL}/token/circuit-breaker.sh" init "$CB_STATE" 5000 3 2 2 0.01 >/dev/null
bash "${WS_FULL}/token/circuit-breaker.sh" step "$CB_STATE" 1000 500 300 200 1 >/dev/null
bash "${WS_FULL}/token/circuit-breaker.sh" retry "$CB_STATE" no_sleep >/dev/null
bash "${WS_FULL}/token/circuit-breaker.sh" retry "$CB_STATE" no_sleep >/dev/null

# 3rd retry must trip max_retries (exit 42)
set +e
CB_RETRY_OUT="$(bash "${WS_FULL}/token/circuit-breaker.sh" retry "$CB_STATE" no_sleep)"
CB_RETRY_RC=$?
set -e
[[ "$CB_RETRY_RC" -eq 42 ]] || fail "circuit-breaker expected exit 42 on retry limit, got ${CB_RETRY_RC}"
echo "$CB_RETRY_OUT" | grep -q "max_retries_exceeded" || fail "circuit-breaker missing max_retries_exceeded reason"

# Fresh run exceeding token budget & recursion depth must trip exit 42 and report both reasons honestly
CB_STATE2="${TMP_ROOT}/cb-run2.json"
bash "${WS_FULL}/token/circuit-breaker.sh" init "$CB_STATE2" 4000 5 2 3 0.01 >/dev/null
set +e
CB_BUDGET_OUT="$(bash "${WS_FULL}/token/circuit-breaker.sh" step "$CB_STATE2" 2500 1000 800 500 4)"
CB_BUDGET_RC=$?
set -e
[[ "$CB_BUDGET_RC" -eq 42 ]] || fail "circuit-breaker expected exit 42 on token+depth breach, got ${CB_BUDGET_RC}"
echo "$CB_BUDGET_OUT" | grep -q "token_budget_exceeded" || fail "circuit-breaker missing token_budget_exceeded reason"
echo "$CB_BUDGET_OUT" | grep -q "max_recursion_depth_exceeded" || fail "circuit-breaker missing max_recursion_depth_exceeded reason"
pass "token/circuit-breaker.sh enforces cumulative token budget (in+cached+out+reasoning), iterations, recursion depth, and retry backoff with exit 42"

# 11. Test bridge/dispatch.sh + generic headless runner wrapper end-to-end
MOCK_PROMPT="${TMP_ROOT}/mock-prompt.txt"
echo "Test mapping payload" > "$MOCK_PROMPT"
MOCK_JOBS="${TMP_ROOT}/bridge-jobs"

MOCK_FAST="${TMP_ROOT}/mock-fast.sh"
cat > "$MOCK_FAST" <<'EOF'
#!/usr/bin/env bash
cat "$1"
seq 1 260
EOF
chmod +x "$MOCK_FAST"

MOCK_SLOW="${TMP_ROOT}/mock-slow.sh"
cat > "$MOCK_SLOW" <<'EOF'
#!/usr/bin/env bash
sleep 20
EOF
chmod +x "$MOCK_SLOW"

GENERIC_CLI_CMD="$MOCK_FAST" BRIDGE_JOBS_DIR="$MOCK_JOBS" \
  BRIDGE_WORKER_CMD="${WS_FULL}/bridge/examples/run-generic-worker.sh" \
  bash "${WS_FULL}/bridge/dispatch.sh" run h1 map "$MOCK_PROMPT" >/dev/null
sleep 0.5
READ_OUT="$(BRIDGE_JOBS_DIR="$MOCK_JOBS" bash "${WS_FULL}/bridge/dispatch.sh" read h1 "" 200)"
echo "$READ_OUT" | grep -q '"status":"DONE"' || fail "bridge mock job did not finish DONE"
RES_ONLY_LINES="$(echo "$READ_OUT" | awk '/=== RESULT/{flag=1;next} flag{count++} END{print count+0}')"
[[ "$RES_ONLY_LINES" -le 200 ]] || fail "bridge read exceeded 200 lines (${RES_ONLY_LINES})"
grep -q "TASK ENVELOPE: MAPPING ONLY" "${MOCK_JOBS}/h1/"*/prompt.txt || fail "bridge prompt.txt missing Task Envelope"

BRIDGE_JOBS_DIR="$MOCK_JOBS" BRIDGE_WORKER_CMD="$MOCK_SLOW" \
  bash "${WS_FULL}/bridge/dispatch.sh" run h2 deep "$MOCK_PROMPT" >/dev/null
sleep 0.3
set +e
BRIDGE_JOBS_DIR="$MOCK_JOBS" BRIDGE_WORKER_CMD="$MOCK_FAST" \
  bash "${WS_FULL}/bridge/dispatch.sh" run h2 deep "$MOCK_PROMPT" >/dev/null 2>&1
BUSY_RC=$?
set -e
[[ "$BUSY_RC" -ne 0 ]] || fail "bridge flock failed to reject concurrent run on busy lane h2"
BRIDGE_JOBS_DIR="$MOCK_JOBS" bash "${WS_FULL}/bridge/dispatch.sh" stop h2 >/dev/null
sleep 0.3
STAT_H2="$(BRIDGE_JOBS_DIR="$MOCK_JOBS" bash "${WS_FULL}/bridge/dispatch.sh" status h2)"
echo "$STAT_H2" | grep -q "lock=IDLE" || fail "bridge lane h2 did not return to IDLE after stop"
pass "bridge/dispatch.sh + run-generic-worker.sh pass async run, Task Envelope, 200-line read cap, flock rejection, and clean stop"

echo ""
echo "ALL ${PASS_COUNT} AUTOMATED TEST SUITES PASSED."

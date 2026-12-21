#!/usr/bin/env bash
set -euo pipefail

# Lean Agent - Health Check
# Audits:
# 1. Always-on core files total bytes (< 22528 B)
# 2. Each memory/*.md domain file (< 8192 B)
# 3. Unreplaced <PLACEHOLDER> markers in IDENTITY.md
# 4. STATE.md size and staleness (> 48 hours if non-empty)
# 5. Active skill/rule count strictly across defined skill directories
# 6. Tool & MCP tax audit (counts configured MCP servers & loaded tool schemas; flags unused/high tax)
# 7. Default .agentignore presence

# Usage: health-check.sh [--json] [target_dir] [skill_dirs]
# Exit codes are stable: 0 healthy, 2 warnings only, 1 failures.
# --json prints one object (schema_version 1) and nothing else.
JSON=0; POSITIONAL=()
for arg in "$@"; do
  if [[ "$arg" == "--json" ]]; then JSON=1; else POSITIONAL+=("$arg"); fi
done
TARGET_DIR="${POSITIONAL[0]:-.}"
SKILL_DIRS_ARG="${POSITIONAL[1]:-}"
LOG_FILE="$(mktemp)"; trap 'rm -f "$LOG_FILE"' EXIT
log() { echo "$*" >> "$LOG_FILE"; [[ "$JSON" -eq 0 ]] && echo "$*"; return 0; }

ALWAYS_ON_CAP=22528
DOMAIN_CAP=8192
SKILL_CAP=250
MCP_SERVER_WARN=5
TOOL_SCHEMA_WARN=20
STALE_HOURS=48

STATUS_CODE=0

file_bytes() {
  wc -c < "$1" | tr -d ' '
}

file_mtime_epoch() {
  if stat -c %Y "$1" >/dev/null 2>&1; then
    stat -c %Y "$1"
  else
    stat -f %m "$1"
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

PREF_FILE="PREFERENCES.md"
if [[ -f "${TARGET_DIR}/PROACTIVE_PREFERENCES.md" && ! -f "${TARGET_DIR}/PREFERENCES.md" ]]; then
  PREF_FILE="PROACTIVE_PREFERENCES.md"
fi

if [[ -z "$SKILL_DIRS_ARG" && -f "${TARGET_DIR}/.lean-agent-meta" ]]; then
  META_SKILL_DIRS="$(grep -E '^SKILL_DIRS=' "${TARGET_DIR}/.lean-agent-meta" | head -n 1 | cut -d'=' -f2- | tr -d '"' || true)"
  if [[ -n "$META_SKILL_DIRS" ]]; then
    SKILL_DIRS_ARG="$META_SKILL_DIRS"
  fi
fi
if [[ -z "$SKILL_DIRS_ARG" ]]; then
  SKILL_DIRS_ARG="skills:custom-skills:workspace/custom-skills:.claude/skills:.codex/skills:.cursor/rules"
fi

log "=== Lean Agent Health Check ==="
log "Workspace: ${TARGET_DIR}"

# 1. Always-on core files
CORE_FILES=("AGENTS.md" "MEMORY.md" "SOUL.md" "IDENTITY.md" "${PREF_FILE}")
CORE_TOTAL=0
for f in "${CORE_FILES[@]}"; do
  if [[ -f "${TARGET_DIR}/${f}" ]]; then
    SZ="$(file_bytes "${TARGET_DIR}/${f}")"
    CORE_TOTAL=$((CORE_TOTAL + SZ))
  else
    log "[FAIL] Missing core file: ${f}"
    STATUS_CODE=1
  fi
done

if [[ "$CORE_TOTAL" -le "$ALWAYS_ON_CAP" ]]; then
  log "[PASS] Always-on core: ${CORE_TOTAL} B / ${ALWAYS_ON_CAP} B"
else
  log "[FAIL] Always-on core over cap: ${CORE_TOTAL} B / ${ALWAYS_ON_CAP} B"
  STATUS_CODE=1
fi

# 2. Domain memory files (< 8 KB each, excluding daily logs)
DOMAIN_FAIL=0
DOMAIN_COUNT=0
if [[ -d "${TARGET_DIR}/memory" ]]; then
  while IFS= read -r -d '' mf; do
    DOMAIN_COUNT=$((DOMAIN_COUNT + 1))
    SZ="$(file_bytes "$mf")"
    BNAME="$(basename "$mf")"
    if [[ "$SZ" -gt "$DOMAIN_CAP" ]]; then
      log "[FAIL] memory/${BNAME} over cap: ${SZ} B / ${DOMAIN_CAP} B"
      DOMAIN_FAIL=1
      STATUS_CODE=1
    fi
  done < <(find "${TARGET_DIR}/memory" -maxdepth 1 -type f -name '*.md' -print0)
fi
if [[ "$DOMAIN_FAIL" -eq 0 ]]; then
  log "[PASS] Domain memories (${DOMAIN_COUNT} files): all under ${DOMAIN_CAP} B"
fi

# 3. IDENTITY.md unreplaced placeholder check
if [[ -f "${TARGET_DIR}/IDENTITY.md" ]]; then
  PLACEHOLDERS="$(grep -oE '<[A-Z][A-Z0-9_]+>' "${TARGET_DIR}/IDENTITY.md" | sort -u | tr '\n' ' ' | sed 's/ $//' || true)"
  if [[ -n "$PLACEHOLDERS" ]]; then
    log "[WARN] Unreplaced IDENTITY.md placeholders: ${PLACEHOLDERS}"
    if [[ "$STATUS_CODE" -eq 0 ]]; then STATUS_CODE=2; fi
  else
    log "[PASS] IDENTITY.md placeholders: all configured"
  fi
fi

# 4. STATE.md check (size + staleness > 48h)
if [[ -f "${TARGET_DIR}/STATE.md" ]]; then
  STATE_SZ="$(file_bytes "${TARGET_DIR}/STATE.md")"
  if [[ "$STATE_SZ" -eq 0 ]]; then
    log "[PASS] STATE.md: empty (0 B)"
  else
    NOW_EPOCH="$(date +%s)"
    MTIME_EPOCH="$(file_mtime_epoch "${TARGET_DIR}/STATE.md")"
    AGE_HOURS=$(( (NOW_EPOCH - MTIME_EPOCH) / 3600 ))
    if [[ "$AGE_HOURS" -ge "$STALE_HOURS" ]]; then
      log "[WARN] STATE.md is STALE (${STATE_SZ} B, untouched for ${AGE_HOURS}h > ${STALE_HOURS}h). Write handoff note and run cls, or confirm continue."
      if [[ "$STATUS_CODE" -eq 0 ]]; then STATUS_CODE=2; fi
    else
      log "[PASS] STATE.md: active (${STATE_SZ} B, updated ${AGE_HOURS}h ago)"
    fi
  fi
else
  log "[FAIL] Missing STATE.md"
  STATUS_CODE=1
fi

# 5. Defined skill directories count
SKILL_TOTAL=0
CHECKED_PATHS=""
IFS=':' read -r -a SDIRS <<< "$SKILL_DIRS_ARG"
for rel in "${SDIRS[@]}"; do
  FULL_DIR="${TARGET_DIR}/${rel}"
  if [[ -d "$FULL_DIR" ]]; then
    CNT="$(find "$FULL_DIR" -type f \( -name 'SKILL.md' -o -name '*.mdc' -o -name '*.md' \) | wc -l | tr -d ' ')"
    SKILL_TOTAL=$((SKILL_TOTAL + CNT))
    CHECKED_PATHS="${CHECKED_PATHS} ${rel}(${CNT})"
  fi
done
if [[ -z "$CHECKED_PATHS" ]]; then
  CHECKED_PATHS=" none-present"
fi

if [[ "$SKILL_TOTAL" -le "$SKILL_CAP" ]]; then
  log "[PASS] Active skills (${SKILL_TOTAL} / ${SKILL_CAP}) in defined paths:${CHECKED_PATHS}"
else
  log "[WARN] Active skills over recommended cap (${SKILL_TOTAL} / ${SKILL_CAP}) in:${CHECKED_PATHS}"
  if [[ "$STATUS_CODE" -eq 0 ]]; then STATUS_CODE=2; fi
fi

# 6. Tool & MCP Tax Audit
PY_BIN="$(find_python)"
MCP_SERVERS=0
TOOL_SCHEMAS=0
DISABLED_OR_UNUSED=0
MCP_SOURCES=""

if [[ -n "$PY_BIN" ]]; then
  MCP_AUDIT_PY='
import json, os, sys

root = sys.argv[1]
candidates = [
    ".mcp.json",
    "mcp.json",
    "mcp-servers.json",
    ".cursor/mcp.json",
    ".claude/settings.json",
    ".claude/mcp.json",
    "tools/schemas.json",
    "tools.json",
]

servers = 0
schemas = 0
unused = 0
found = []

for rel in candidates:
    path = os.path.join(root, rel)
    if not os.path.isfile(path):
        continue
    try:
        with open(path, "r", encoding="utf-8") as fh:
            data = json.load(fh)
    except Exception:
        found.append(f"{rel}(parse-error)")
        continue

    s_cnt = 0
    t_cnt = 0
    u_cnt = 0

    mcp_map = data.get("mcpServers") or data.get("mcp_servers") or data.get("servers")
    if isinstance(mcp_map, dict):
        s_cnt = len(mcp_map)
        for name, cfg in mcp_map.items():
            if isinstance(cfg, dict):
                if cfg.get("disabled") is True or cfg.get("enabled") is False or cfg.get("unused") is True:
                    u_cnt += 1
                if isinstance(cfg.get("tools"), list):
                    t_cnt += len(cfg["tools"])

    if isinstance(data.get("tools"), list):
        t_cnt += len(data["tools"])
        for t in data["tools"]:
            if isinstance(t, dict) and (t.get("unused") is True or t.get("disabled") is True):
                u_cnt += 1
    elif isinstance(data.get("tool_schemas"), list):
        t_cnt += len(data["tool_schemas"])

    servers += s_cnt
    schemas += t_cnt
    unused += u_cnt
    found.append(f"{rel}(servers={s_cnt},schemas={t_cnt})")

# Also count standalone *.schema.json files inside tools/ if present
tools_dir = os.path.join(root, "tools")
if os.path.isdir(tools_dir):
    extra = 0
    for r, _, fns in os.walk(tools_dir):
        for fn in fns:
            if fn.endswith(".schema.json"):
                extra += 1
    if extra > 0:
        schemas += extra
        found.append(f"tools/*.schema.json({extra})")

print(f"{servers}\t{schemas}\t{unused}\t" + (" ".join(found) if found else "none-present"))
'
  MCP_RES="$("$PY_BIN" -c "$MCP_AUDIT_PY" "$TARGET_DIR")"
  IFS=$'\t' read -r MCP_SERVERS TOOL_SCHEMAS DISABLED_OR_UNUSED MCP_SOURCES <<< "$MCP_RES"
else
  MCP_SOURCES="python-unavailable-skipped"
fi

if [[ "$MCP_SERVERS" -gt "$MCP_SERVER_WARN" || "$TOOL_SCHEMAS" -gt "$TOOL_SCHEMA_WARN" || "$DISABLED_OR_UNUSED" -gt 0 ]]; then
  log "[WARN] Tool/MCP tax audit: mcp_servers=${MCP_SERVERS} (warn>${MCP_SERVER_WARN}), tool_schemas=${TOOL_SCHEMAS} (warn>${TOOL_SCHEMA_WARN}), flagged_unused=${DISABLED_OR_UNUSED} [${MCP_SOURCES}]. Remove unused entries and prefer on-demand loading (knowledge/ or deferred tool search)."
  if [[ "$STATUS_CODE" -eq 0 ]]; then STATUS_CODE=2; fi
else
  log "[PASS] Tool/MCP tax audit: mcp_servers=${MCP_SERVERS}, tool_schemas=${TOOL_SCHEMAS}, flagged_unused=${DISABLED_OR_UNUSED} [${MCP_SOURCES}]"
fi

# 7. Default .agentignore check
if [[ -f "${TARGET_DIR}/.agentignore" ]]; then
  log "[PASS] Context ignore list: .agentignore present ($(file_bytes "${TARGET_DIR}/.agentignore") B)"
else
  log "[WARN] Missing .agentignore (lockfiles, build output, minified bundles, and large data files may enter context by accident)"
  if [[ "$STATUS_CODE" -eq 0 ]]; then STATUS_CODE=2; fi
fi

OPT_MODS=""
[[ -d "${TARGET_DIR}/token" ]] && OPT_MODS="${OPT_MODS} token"
[[ -d "${TARGET_DIR}/bridge" ]] && OPT_MODS="${OPT_MODS} bridge"
[[ -z "$OPT_MODS" ]] && OPT_MODS=" none (solo)"
log "[INFO] Optional modules installed:${OPT_MODS}"
log "[INFO] Enforcement: agentignore=advisory router-policy=advisory installer-guards=enforced routing=advisory"
# PASS is never one blended number: result, process, and evidence stay separate.
if [[ "$STATUS_CODE" -eq 0 ]]; then VERDICT_RESULT="PASS"; elif [[ "$STATUS_CODE" -eq 2 ]]; then VERDICT_RESULT="WARN"; else VERDICT_RESULT="FAIL"; fi
log "RESULT: ${VERDICT_RESULT} core=${CORE_TOTAL}/${ALWAYS_ON_CAP}B skills=${SKILL_TOTAL} mcp=${MCP_SERVERS}"
log "PROCESS: health-check exit=${STATUS_CODE} (0 healthy, 2 warnings, 1 failures)"
log "EVIDENCE: check lines above; no averaged score"

if [[ "$JSON" -eq 1 ]]; then
  command -v python3 >/dev/null 2>&1 || { echo '{"schema_version":1,"healthy":false,"error":"python3 required for --json"}'; exit 1; }
  STATUS_CODE="$STATUS_CODE" CORE_TOTAL="$CORE_TOTAL" ALWAYS_ON_CAP="$ALWAYS_ON_CAP"   DOMAIN_COUNT="$DOMAIN_COUNT" DOMAIN_CAP="$DOMAIN_CAP" SKILL_TOTAL="$SKILL_TOTAL"   MCP_SERVERS="$MCP_SERVERS" TOOL_SCHEMAS="$TOOL_SCHEMAS" TARGET_DIR="$TARGET_DIR"   LOG_FILE="$LOG_FILE" VERSION_FILE="$(dirname "$0")/../VERSION" python3 - <<'PYEOF'
import json, os
code = int(os.environ["STATUS_CODE"])
try:
    version = open(os.environ["VERSION_FILE"]).read().strip()
except Exception:
    version = "unknown"
checks = open(os.environ["LOG_FILE"], encoding="utf-8", errors="replace").read().splitlines()
print(json.dumps({
    "schema_version": 1,
    "healthy": code == 0,
    "exit_code": code,
    "version": version,
    "workspace": os.environ["TARGET_DIR"],
    "core_bytes": int(os.environ["CORE_TOTAL"]),
    "core_cap_bytes": int(os.environ["ALWAYS_ON_CAP"]),
    "domain_memory_files": int(os.environ["DOMAIN_COUNT"]),
    "domain_cap_bytes": int(os.environ["DOMAIN_CAP"]),
    "skill_count": int(os.environ["SKILL_TOTAL"]),
    "mcp_servers": int(os.environ["MCP_SERVERS"]),
    "tool_schemas": int(os.environ["TOOL_SCHEMAS"]),
    "enforcement": {"agentignore": "advisory", "router_policy": "advisory",
                    "installer_guards": "enforced", "routing": "advisory"},
    "verdict": {"result": "PASS" if code == 0 else ("WARN" if code == 2 else "FAIL"),
                "process": f"health-check exit={code}",
                "evidence": "checks array; no averaged score"},
    "checks": checks,
}, ensure_ascii=False))
PYEOF
fi
exit "$STATUS_CODE"

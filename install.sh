#!/usr/bin/env bash
set -euo pipefail

# Lean Agent - Universal Safe Installer
# Versioned, SHA-256 backup verified, hardened against system-symlink targets and direct $HOME installs.
# Selects exactly one adapter from adapters/<agent>/; unselected adapters and modules are never installed.

STARTER_VERSION="1.1.5"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [[ -f "${SCRIPT_DIR}/VERSION" ]]; then
  STARTER_VERSION="$(tr -d ' \n\r' < "${SCRIPT_DIR}/VERSION")"
fi

TARGET_DIR=""
AGENT="codex"
AGENT_EXPLICIT=0
YES_DETECTED=0
PROFILE="solo"
WITH_TOKEN=0
STATE_ACTION="prompt"   # prompt | keep | reset
ALLOW_HOME=0
APPROVED_PROFILE_FILES=""
FORCE_MEMORY=0
DRY_RUN=0
SHOW_DIFF=0
SIMULATE_FAILURE_AFTER=""

usage() {
  cat <<EOF
Lean Agent Starter Kit Installer v${STARTER_VERSION}

Usage: ./install.sh <target_workspace_dir> [options]

Options:
  --agent <name>      Target agent adapter (default: codex):
                      muse | hermes | claude-code | codex | cursor | openclaw | auto
                      auto probes target markers, prints the result, and asks
                      for confirmation; it never chooses silently. In a
                      noninteractive shell auto fails unless --yes-detected
                      is passed after reviewing the printed detection.
  --yes-detected      Confirm the single adapter found by --agent auto
  --profile <name>    Install profile (default: solo):
                      solo        - core + .agentignore + 1 adapter + memory + health-check
                      multi-agent - solo + bridge/ (no token/)
                      full        - solo + token/ + bridge/
  --with-token        Add optional token/ module without installing bridge/
  --keep-state        Preserve existing non-empty STATE.md without prompting
  --reset-state       Truncate existing non-empty STATE.md to 0 bytes (after SHA-256 backup)
  --allow-home        Explicitly allow installing directly into \$HOME
  --approve-overwrite <FILE>  Explicit per-file approval to overwrite one profile file, repeat per file
  --force-memory      Overwrite existing memory/*.md files (backed up first)
  --dry-run           Preview actions without modifying any files
  --diff              Dry-run plus unified diff for existing differing files
  --simulate-failure-after <stage>  Test transaction rollback (backup|core|guides)
  -v, --version       Print Starter Kit version and exit
  -h, --help          Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --agent)
      [[ $# -ge 2 ]] || { echo "Error: --agent requires a value." >&2; exit 1; }
      AGENT="$2"; AGENT_EXPLICIT=1
      shift 2
      ;;
    --profile)
      [[ $# -ge 2 ]] || { echo "Error: --profile requires a value." >&2; exit 1; }
      PROFILE="$2"
      shift 2
      ;;
    --yes-detected)
      YES_DETECTED=1; shift ;;
    --with-token)
      WITH_TOKEN=1
      shift
      ;;
    --keep-state)
      STATE_ACTION="keep"
      shift
      ;;
    --reset-state)
      STATE_ACTION="reset"
      shift
      ;;
    --allow-home)
      ALLOW_HOME=1
      shift
      ;;
    --allow-profile-overwrite)
      echo "Error: --allow-profile-overwrite is removed. Use --approve-overwrite <FILE> per file." >&2; exit 1
      ;;
    --approve-overwrite)
      APPROVED_PROFILE_FILES="${APPROVED_PROFILE_FILES} $2"
      shift 2
      ;;
    --force-memory)
      FORCE_MEMORY=1
      shift
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    --diff)
      DRY_RUN=1; SHOW_DIFF=1
      shift
      ;;
    --simulate-failure-after)
      [[ $# -ge 2 ]] || { echo "Error: --simulate-failure-after requires a stage." >&2; exit 1; }
      SIMULATE_FAILURE_AFTER="$2"; shift 2
      ;;
    -v|--version)
      echo "lean-agent v${STARTER_VERSION}"
      exit 0
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    -*)
      echo "Error: Unknown option '$1'" >&2
      usage
      exit 1
      ;;
    *)
      if [[ -z "$TARGET_DIR" ]]; then
        TARGET_DIR="$1"
      else
        echo "Error: Unexpected argument '$1'" >&2
        usage
        exit 1
      fi
      shift
      ;;
  esac
done

if [[ -z "$TARGET_DIR" ]]; then
  echo "Error: Please specify a target workspace directory." >&2
  usage
  exit 1
fi

if [[ "$AGENT" == "auto" ]]; then
  DETECTED=""
  [[ -e "${TARGET_DIR}/PROACTIVE_PREFERENCES.md" ]] && DETECTED="${DETECTED} muse"
  [[ -e "${TARGET_DIR}/.hermes" ]] && DETECTED="${DETECTED} hermes"
  [[ -e "${TARGET_DIR}/.claude" || -e "${TARGET_DIR}/CLAUDE.md" ]] && DETECTED="${DETECTED} claude-code"
  [[ -e "${TARGET_DIR}/.codex" ]] && DETECTED="${DETECTED} codex"
  [[ -e "${TARGET_DIR}/.cursor" || -e "${TARGET_DIR}/.cursorrules" ]] && DETECTED="${DETECTED} cursor"
  [[ -e "${TARGET_DIR}/.openclaw" || -e "${TARGET_DIR}/openclaw.json" ]] && DETECTED="${DETECTED} openclaw"
  DETECTED="$(echo "$DETECTED" | tr -s ' ' | sed 's/^ //;s/ $//')"
  echo "[detect] Adapter markers in '${TARGET_DIR}': ${DETECTED:-none}"
  COUNT="$(echo "$DETECTED" | wc -w | tr -d ' ')"
  if [[ -z "$DETECTED" || "$COUNT" -ne 1 ]]; then
    echo "Error: auto-detect needs exactly one adapter; found '${DETECTED:-none}'. Re-run with explicit --agent <name>." >&2
    exit 1
  fi
  if [[ "$YES_DETECTED" -eq 1 ]]; then
    echo "[detect] Confirmed by --yes-detected: ${DETECTED}"
  elif [[ -t 0 ]]; then
    read -r -p "Use detected adapter '${DETECTED}'? [y/N]: " REPLY_DETECT
    if ! [[ "${REPLY_DETECT:-N}" =~ ^[Yy]$ ]]; then
      echo "Aborted. Re-run with explicit --agent <name>." >&2; exit 1
    fi
  else
    echo "Error: noninteractive auto-detect refuses to choose silently. Re-run with --agent ${DETECTED} or --agent auto --yes-detected." >&2
    exit 1
  fi
  AGENT="$DETECTED"
fi

ADAPTER_FILE="${SCRIPT_DIR}/adapters/${AGENT}/adapter.env"
if [[ ! -f "$ADAPTER_FILE" ]]; then
  echo "Error: Unsupported agent '${AGENT}'. Choose: muse, hermes, claude-code, codex, cursor, openclaw." >&2
  exit 1
fi

case "$PROFILE" in
  solo|multi-agent|full) ;;
  *)
    echo "Error: Unsupported profile '${PROFILE}'. Choose: solo, multi-agent, or full." >&2
    exit 1
    ;;
esac

resolve_path() {
  local p="$1"
  if command -v readlink >/dev/null 2>&1 && readlink -f "$p" >/dev/null 2>&1; then
    readlink -f "$p"
  elif command -v python3 >/dev/null 2>&1; then
    python3 -c 'import os,sys; print(os.path.realpath(sys.argv[1]))' "$p"
  else
    echo "$p"
  fi
}

is_system_path() {
  local p="$1"
  [[ "$p" != "/" ]] && p="${p%/}"
  case "$p" in
    /|/bin|/bin/*|/sbin|/sbin/*|/usr|/usr/*|/etc|/etc/*|/lib|/lib/*|/lib64|/lib64/*|\
    /boot|/boot/*|/dev|/dev/*|/proc|/proc/*|/sys|/sys/*|/var|/var/*|/opt|/root|\
    /System|/System/*|/Library|/Library/*|/Applications|/Applications/*|\
    /c/Windows|/c/Windows/*|/mnt/c/Windows|/mnt/c/Windows/*|/mnt/c/Program\ Files|/mnt/c/Program\ Files/*)
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

# Security Check 1: Reject symlink to system directory or direct system directory
CLEAN_TARGET="${TARGET_DIR%/}"
[[ -z "$CLEAN_TARGET" ]] && CLEAN_TARGET="/"
RESOLVED_TARGET="$(resolve_path "$CLEAN_TARGET")"

if [[ -L "$CLEAN_TARGET" ]]; then
  if is_system_path "$RESOLVED_TARGET"; then
    echo "Error: Refusing target '${TARGET_DIR}' because it is a symlink pointing to system directory '${RESOLVED_TARGET}'." >&2
    exit 1
  fi
fi

if is_system_path "$RESOLVED_TARGET"; then
  echo "Error: Refusing to install into system directory '${RESOLVED_TARGET}'." >&2
  exit 1
fi

# Security Check 2: Warn and guard when target resolves directly to $HOME
RESOLVED_HOME=""
if [[ -n "${HOME:-}" ]]; then
  RESOLVED_HOME="$(resolve_path "${HOME%/}")"
fi

if [[ -n "$RESOLVED_HOME" && "$RESOLVED_TARGET" == "$RESOLVED_HOME" ]]; then
  echo "[WARNING] Target '${TARGET_DIR}' resolves directly to your HOME directory (${RESOLVED_HOME})!" >&2
  echo "          Installing directly into \$HOME is discouraged; prefer a dedicated workspace subdirectory." >&2
  if [[ "$ALLOW_HOME" -eq 0 ]]; then
    if [[ "$DRY_RUN" -eq 1 ]]; then
      echo "[dry-run] Would require confirmation or --allow-home before installing directly into \$HOME."
    elif [[ -t 0 ]]; then
      read -r -p "Continue installing directly into \$HOME? [y/N]: " REPLY_HOME
      if ! [[ "${REPLY_HOME:-N}" =~ ^[Yy]$ ]]; then
        echo "Aborted. Choose a dedicated workspace directory (e.g., ~/agent-workspace)." >&2
        exit 1
      fi
    else
      echo "Error: Non-interactive install directly into \$HOME blocked for safety. Pass --allow-home to override." >&2
      exit 1
    fi
  fi
fi


# Security Check 3: refuse writes through symlinks inside the target tree
guard_no_symlink_escape() {
  local dst="$1" parent resolved_parent
  if [[ -L "$dst" ]]; then
    echo "Error: Refusing to write through symlink '${dst}'." >&2; exit 1
  fi
  parent="$(dirname "$dst")"
  while [[ "$parent" != "/" && "$parent" != "." ]]; do
    if [[ -L "$parent" ]]; then
      resolved_parent="$(resolve_path "$parent")"
      case "$resolved_parent" in
        "$RESOLVED_TARGET"|"$RESOLVED_TARGET"/*) ;;
        *) echo "Error: Refusing path escaping target via symlink '${parent}' -> '${resolved_parent}'." >&2; exit 1 ;;
      esac
      break
    fi
    parent="$(dirname "$parent")"
  done
}


# Security Check 4: refuse to overwrite a live agent profile by default
PROFILE_CONFLICTS=""
for pf in SOUL.md AGENTS.md MEMORY.md IDENTITY.md; do
  if [[ -s "${CLEAN_TARGET}/${pf}" ]]; then
    case " ${APPROVED_PROFILE_FILES} " in
      *" ${pf} "*) ;;
      *) PROFILE_CONFLICTS="${PROFILE_CONFLICTS} ${pf}" ;;
    esac
  fi
done
if [[ -n "$PROFILE_CONFLICTS" ]]; then
  echo "Warning: existing profile file(s) not approved for overwrite:${PROFILE_CONFLICTS}" >&2
  if [[ "$DRY_RUN" -eq 0 ]]; then
    echo "Error: Refusing to overwrite unapproved profile file(s). Install into a separate directory, or approve each file explicitly with --approve-overwrite <FILE>." >&2
    exit 1
  else
    echo "[dry-run] Profile conflict warning only, no filesystem changes." >&2
  fi
fi

# Load single selected thin adapter mapping
# shellcheck source=/dev/null
source "$ADAPTER_FILE"

INSTALL_TOKEN=0
INSTALL_BRIDGE=0
if [[ "$PROFILE" == "multi-agent" ]]; then
  INSTALL_BRIDGE=1
elif [[ "$PROFILE" == "full" ]]; then
  INSTALL_TOKEN=1
  INSTALL_BRIDGE=1
fi
if [[ "$WITH_TOKEN" -eq 1 ]]; then
  INSTALL_TOKEN=1
fi

hash_file() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{print $1}'
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$1" | awk '{print $1}'
  else
    echo "Error: Neither sha256sum nor shasum found for mandatory SHA-256 backup." >&2
    exit 1
  fi
}

file_bytes() {
  wc -c < "$1" | tr -d ' '
}

print_diff() {
  local src="$1" rel="$2" dst="${TARGET_DIR}/$2"
  [[ "$SHOW_DIFF" -eq 1 ]] || return 0
  if [[ -f "$dst" ]]; then
    if cmp -s "$src" "$dst"; then echo "[diff] unchanged $rel";
    else echo "[diff] $rel"; diff -u "$dst" "$src" | head -n 120 || true; fi
  else
    echo "[diff] create $rel ($(file_bytes "$src") B)"
  fi
}

maybe_simulate_failure() {
  if [[ -n "$SIMULATE_FAILURE_AFTER" && "$SIMULATE_FAILURE_AFTER" == "$1" ]]; then
    echo "Error: simulated failure after stage: $1" >&2
    return 1
  fi
}

ALWAYS_ON_TARGETS=(
  "AGENTS.md"
  "MEMORY.md"
  "SOUL.md"
  "IDENTITY.md"
  "${PREF_TARGET_NAME}"
)
DOMAIN_FILES=("work.md" "dev.md" "content.md")

TIMESTAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="${TARGET_DIR}/archive/pre-100-bootstrap-${TIMESTAMP}"

echo "=== Lean Agent Starter Kit Installer v${STARTER_VERSION} ==="
echo "Agent   : ${ADAPTER_NAME} (${ADAPTER_STATUS:-experimental})"
echo "Profile : ${PROFILE} (token=${INSTALL_TOKEN}, bridge=${INSTALL_BRIDGE})"
echo "Target  : ${TARGET_DIR}"
if [[ "$DRY_RUN" -eq 1 ]]; then
  echo "Mode    : DRY-RUN (no files modified)"
else
  echo "Mode    : LIVE INSTALL"
fi
if [[ "$INSTALL_TOKEN" -eq 1 && "${MODEL_TIERING_SUPPORTED:-1}" -eq 0 ]]; then
  echo "[NOTE]  Agent '${ADAPTER_NAME}' uses a fixed model; model-tiering policies in token/ do not apply."
fi
echo ""

# Security Check 3: Warn on existing non-empty STATE.md before touching anything
EXISTING_STATE_NONEMPTY=0
EXISTING_STATE_BYTES=0
if [[ -f "${TARGET_DIR}/STATE.md" ]]; then
  EXISTING_STATE_BYTES="$(file_bytes "${TARGET_DIR}/STATE.md")"
  if [[ "$EXISTING_STATE_BYTES" -gt 0 ]]; then
    EXISTING_STATE_NONEMPTY=1
    echo "[WARNING] Existing STATE.md is non-empty (${EXISTING_STATE_BYTES} bytes)!"
    if [[ "$STATE_ACTION" == "prompt" ]]; then
      if [[ "$DRY_RUN" -eq 1 ]]; then
        echo "[dry-run] Would ask whether to keep or reset STATE.md (or honor --keep-state / --reset-state)."
      elif [[ -t 0 ]]; then
        read -r -p "Keep existing STATE.md or reset to 0 bytes? [K/r]: " REPLY_STATE
        if [[ "${REPLY_STATE:-K}" =~ ^[Rr]$ ]]; then
          STATE_ACTION="reset"
        else
          STATE_ACTION="keep"
        fi
      else
        echo "[safe-default] Non-interactive shell detected with non-empty STATE.md: preserving existing STATE.md. Pass --reset-state to truncate."
        STATE_ACTION="keep"
      fi
    fi
  fi
fi

# Transaction snapshot: every path this installer may touch is recorded
# before the first write. On any failure, pre-existing files are restored
# from the snapshot and files created by this run are removed.
TX_CANDIDATES=("${ALWAYS_ON_TARGETS[@]}" "ROUTING.md" "STATE.md" ".agentignore" ".lean-agent-meta" "scripts/health-check.sh" "scripts/load-trace.sh" "scripts/skill-audit.sh" "scripts/visual-reference-check.sh" "knowledge/history/.gitkeep" "knowledge/lean-agent/MASTER_ROUTER.md" "knowledge/lean-agent/SKILL_STANDARD.md" "knowledge/lean-agent/VISUAL_REFERENCE.md" "knowledge/lean-agent/RUBRIC_AND_EVAL.md")
[[ -n "$POINTER_DST" ]] && TX_CANDIDATES+=("$POINTER_DST")
for f in "${DOMAIN_FILES[@]}"; do TX_CANDIDATES+=("memory/${f}"); done
if [[ "$INSTALL_TOKEN" -eq 1 ]]; then
  for f in TOKEN_OPTIMIZATION.md router-policy.example.yaml compress-output.sh log-usage.sh circuit-breaker.sh; do TX_CANDIDATES+=("token/${f}"); done
fi
if [[ "$INSTALL_BRIDGE" -eq 1 ]]; then
  for f in BRIDGE_SOP.md RUNNERS.md SKILL.md TRACKER_TEMPLATE.md dispatch.sh; do TX_CANDIDATES+=("bridge/${f}"); done
  for f in run-hermes-headless.sh run-claude-headless.sh run-codex-headless.sh run-generic-worker.sh; do TX_CANDIDATES+=("bridge/examples/${f}"); done
fi
TX_DIR=""; TX_ACTIVE=0
transaction_begin() {
  [[ "$DRY_RUN" -eq 1 ]] && return 0
  mkdir -p "$TARGET_DIR"
  TX_DIR="${TARGET_DIR}/.lean-agent-tx.$$"
  rm -rf "$TX_DIR"; mkdir -p "$TX_DIR/files"
  : > "$TX_DIR/manifest.tsv"
  local rel
  for rel in "${TX_CANDIDATES[@]}"; do
    if [[ -f "${TARGET_DIR}/${rel}" ]]; then
      mkdir -p "$TX_DIR/files/$(dirname "$rel")"
      cp -p "${TARGET_DIR}/${rel}" "$TX_DIR/files/${rel}"
      printf 'existed\t%s\t%s\n' "$rel" "$(hash_file "${TARGET_DIR}/${rel}")" >> "$TX_DIR/manifest.tsv"
    else
      printf 'created\t%s\t-\n' "$rel" >> "$TX_DIR/manifest.tsv"
    fi
  done
  TX_ACTIVE=1
  trap transaction_rollback ERR INT TERM
}
transaction_rollback() {
  local code=$?
  trap - ERR INT TERM
  if [[ "$TX_ACTIVE" -eq 1 && -n "$TX_DIR" && -f "$TX_DIR/manifest.tsv" ]]; then
    echo "[rollback] Install failed; restoring pre-install state." >&2
    local kind rel hash
    while IFS=$'\t' read -r kind rel hash; do
      if [[ "$kind" == "existed" ]]; then
        mkdir -p "${TARGET_DIR}/$(dirname "$rel")"
        cp -p "$TX_DIR/files/${rel}" "${TARGET_DIR}/${rel}"
      else
        rm -f "${TARGET_DIR}/${rel}"
      fi
    done < "$TX_DIR/manifest.tsv"
    rm -rf "$TX_DIR"
    echo "[rollback] Pre-install state restored." >&2
  fi
  exit "$code"
}
transaction_commit() {
  [[ "$TX_ACTIVE" -eq 1 ]] || return 0
  trap - ERR INT TERM
  mkdir -p "${TARGET_DIR}/archive"
  cp "$TX_DIR/manifest.tsv" "${TARGET_DIR}/archive/lean-agent-transaction-${TIMESTAMP}.tsv"
  rm -rf "$TX_DIR"; TX_ACTIVE=0
  echo "[transaction] Committed. Manifest: archive/lean-agent-transaction-${TIMESTAMP}.tsv"
}
transaction_begin

# 1. Prepare target directories (only selected modules)
if [[ "$DRY_RUN" -eq 1 ]]; then
  echo "[dry-run] Would ensure directories: memory/, knowledge/history/, scripts/"
  [[ "$INSTALL_TOKEN" -eq 1 ]] && echo "[dry-run] Would install optional module: token/"
  [[ "$INSTALL_BRIDGE" -eq 1 ]] && echo "[dry-run] Would install optional module: bridge/ and bridge/examples/"
else
  mkdir -p "${TARGET_DIR}/memory" "${TARGET_DIR}/knowledge/history" "${TARGET_DIR}/knowledge/lean-agent" "${TARGET_DIR}/scripts"
  [[ "$INSTALL_TOKEN" -eq 1 ]] && mkdir -p "${TARGET_DIR}/token"
  [[ "$INSTALL_BRIDGE" -eq 1 ]] && mkdir -p "${TARGET_DIR}/bridge/examples"
fi

# 2. Mandatory SHA-256 backup of any existing target files
BACKUP_LIST=("${TX_CANDIDATES[@]}")
if [[ -n "$POINTER_DST" ]]; then
  BACKUP_LIST+=("${POINTER_DST}")
fi
if [[ "$FORCE_MEMORY" -eq 1 ]]; then
  for f in "${DOMAIN_FILES[@]}"; do
    BACKUP_LIST+=("memory/${f}")
  done
fi

NEED_BACKUP=0
for rel in "${BACKUP_LIST[@]}"; do
  if [[ -f "${TARGET_DIR}/${rel}" ]]; then
    NEED_BACKUP=1
    break
  fi
done

if [[ "$NEED_BACKUP" -eq 1 ]]; then
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "[dry-run] Existing files detected; would back up with SHA-256 verification to ${BACKUP_DIR}"
  else
    mkdir -p "${BACKUP_DIR}"
    MANIFEST="${BACKUP_DIR}/SHA256SUMS.txt"
    guard_no_symlink_escape "$MANIFEST"
    : > "$MANIFEST"
    for rel in "${BACKUP_LIST[@]}"; do
      if [[ -f "${TARGET_DIR}/${rel}" ]]; then
        mkdir -p "${BACKUP_DIR}/$(dirname "${rel}")"
        ORIG_HASH="$(hash_file "${TARGET_DIR}/${rel}")"
        cp -p "${TARGET_DIR}/${rel}" "${BACKUP_DIR}/${rel}"
        COPY_HASH="$(hash_file "${BACKUP_DIR}/${rel}")"
        if [[ "$ORIG_HASH" != "$COPY_HASH" ]]; then
          echo "Error: SHA-256 mismatch backing up ${rel}. Aborting." >&2
          exit 1
        fi
        echo "${COPY_HASH}  ${rel}" >> "$MANIFEST"
      fi
    done
    echo "[backup] Existing files backed up and SHA-256 verified at ${BACKUP_DIR}"
  fi
else
  echo "[backup] Fresh target workspace detected; no backup required."
fi

maybe_simulate_failure backup

# 3. Install shared core files & default .agentignore
for f in "AGENTS.md" "MEMORY.md" "SOUL.md" "IDENTITY.md" "ROUTING.md" ".agentignore"; do
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "[dry-run] Would copy core/${f} -> ${TARGET_DIR}/${f}"; print_diff "${SCRIPT_DIR}/core/${f}" "$f"
  else
    guard_no_symlink_escape "${TARGET_DIR}/${f}"

    cp "${SCRIPT_DIR}/core/${f}" "${TARGET_DIR}/${f}"
  fi
done

if [[ "$DRY_RUN" -eq 1 ]]; then
  echo "[dry-run] Would copy core/PREFERENCES.md -> ${TARGET_DIR}/${PREF_TARGET_NAME}"; print_diff "${SCRIPT_DIR}/core/PREFERENCES.md" "$PREF_TARGET_NAME"
else
  guard_no_symlink_escape "${TARGET_DIR}/${PREF_TARGET_NAME}"

  cp "${SCRIPT_DIR}/core/PREFERENCES.md" "${TARGET_DIR}/${PREF_TARGET_NAME}"
fi

maybe_simulate_failure core

# 4. Install thin pointer ONLY for the single selected adapter (if any)
if [[ -n "$POINTER_SRC" && -n "$POINTER_DST" ]]; then
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "[dry-run] Would copy thin adapter pointer ${POINTER_SRC} -> ${TARGET_DIR}/${POINTER_DST}"
  else
    guard_no_symlink_escape "${TARGET_DIR}/${POINTER_DST}"

    cp "${SCRIPT_DIR}/${POINTER_SRC}" "${TARGET_DIR}/${POINTER_DST}"
  fi
fi

# 5. Handle STATE.md safely
if [[ "$EXISTING_STATE_NONEMPTY" -eq 1 && "$STATE_ACTION" == "keep" ]]; then
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "[dry-run] Would KEEP existing non-empty STATE.md (${EXISTING_STATE_BYTES} B)"
  else
    echo "[state]  Kept existing non-empty STATE.md (${EXISTING_STATE_BYTES} B); SHA-256 backup saved."
  fi
else
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "[dry-run] Would set STATE.md to 0 bytes"
  else
    guard_no_symlink_escape "${TARGET_DIR}/STATE.md"
    : > "${TARGET_DIR}/STATE.md.tmp.$$" && mv "${TARGET_DIR}/STATE.md.tmp.$$" "${TARGET_DIR}/STATE.md"
    if [[ "$EXISTING_STATE_NONEMPTY" -eq 1 ]]; then
      echo "[state]  Reset existing STATE.md to 0 bytes (SHA-256 backup saved)."
    fi
  fi
fi

# 6. Install domain memories (non-destructive by default)
for f in "${DOMAIN_FILES[@]}"; do
  if [[ -f "${TARGET_DIR}/memory/${f}" && "$FORCE_MEMORY" -eq 0 ]]; then
    echo "[skip]   memory/${f} already exists (use --force-memory to overwrite)"
  else
    if [[ "$DRY_RUN" -eq 1 ]]; then
      echo "[dry-run] Would copy memory/${f} -> ${TARGET_DIR}/memory/${f}"
    else
      guard_no_symlink_escape "${TARGET_DIR}/memory/${f}"

      cp "${SCRIPT_DIR}/memory/${f}" "${TARGET_DIR}/memory/${f}"
    fi
  fi
done

# 7. Install health-check script, cold archive marker & workspace metadata
if [[ "$DRY_RUN" -eq 1 ]]; then
  echo "[dry-run] Would install scripts/health-check.sh, load-trace.sh, skill-audit.sh, visual-reference-check.sh and knowledge/history/.gitkeep"
else
  guard_no_symlink_escape "${TARGET_DIR}/scripts/health-check.sh"

  cp "${SCRIPT_DIR}/scripts/health-check.sh" "${TARGET_DIR}/scripts/health-check.sh"
  cp "${SCRIPT_DIR}/scripts/load-trace.sh" "${TARGET_DIR}/scripts/load-trace.sh"
  cp "${SCRIPT_DIR}/scripts/skill-audit.sh" "${TARGET_DIR}/scripts/skill-audit.sh"
  cp "${SCRIPT_DIR}/scripts/visual-reference-check.sh" "${TARGET_DIR}/scripts/visual-reference-check.sh"
  chmod +x "${TARGET_DIR}/scripts/health-check.sh" "${TARGET_DIR}/scripts/load-trace.sh" "${TARGET_DIR}/scripts/skill-audit.sh" "${TARGET_DIR}/scripts/visual-reference-check.sh"
  touch "${TARGET_DIR}/knowledge/history/.gitkeep"
  guard_no_symlink_escape "${TARGET_DIR}/.lean-agent-meta"
  cat > "${TARGET_DIR}/.lean-agent-meta.tmp.$$" <<META
STARTER_VERSION="${STARTER_VERSION}"
ADAPTER_NAME="${ADAPTER_NAME}"
ADAPTER_STATUS="${ADAPTER_STATUS:-experimental}"
MODEL_TIERING_SUPPORTED="${MODEL_TIERING_SUPPORTED:-1}"
PROFILE="${PROFILE}"
SKILL_DIRS="${SKILL_DIRS}"
TOKEN_MODULE="${INSTALL_TOKEN}"
BRIDGE_MODULE="${INSTALL_BRIDGE}"
META
  mv "${TARGET_DIR}/.lean-agent-meta.tmp.$$" "${TARGET_DIR}/.lean-agent-meta"
fi

# 7b. Install craft guides on demand (full skill standard, master router,
# visual reference gate, rubric and eval). Knowledge, never always-on.
for gf in "MASTER_ROUTER.md" "SKILL_HYGIENE.md" "VISUAL_REFERENCE.md" "RUBRIC_AND_EVAL.md"; do
  dst="knowledge/lean-agent/${gf}"
  if [[ "$gf" == "SKILL_HYGIENE.md" ]]; then dst="knowledge/lean-agent/SKILL_STANDARD.md"; fi
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "[dry-run] Would copy guides/${gf} -> ${TARGET_DIR}/${dst}"; print_diff "${SCRIPT_DIR}/guides/${gf}" "$dst"
  else
    guard_no_symlink_escape "${TARGET_DIR}/${dst}"
    cp "${SCRIPT_DIR}/guides/${gf}" "${TARGET_DIR}/${dst}"
  fi
done

maybe_simulate_failure guides

# 8. Install optional modules ONLY when selected
if [[ "$INSTALL_TOKEN" -eq 1 ]]; then
  for tf in "TOKEN_OPTIMIZATION.md" "router-policy.example.yaml" "compress-output.sh" "log-usage.sh" "circuit-breaker.sh"; do
    if [[ "$DRY_RUN" -eq 1 ]]; then
      echo "[dry-run] Would copy token/${tf} -> ${TARGET_DIR}/token/${tf}"
    else
      guard_no_symlink_escape "${TARGET_DIR}/token/${tf}"

      cp "${SCRIPT_DIR}/token/${tf}" "${TARGET_DIR}/token/${tf}"
    fi
  done
  if [[ "$DRY_RUN" -eq 0 ]]; then
    chmod +x "${TARGET_DIR}/token/compress-output.sh" "${TARGET_DIR}/token/log-usage.sh" "${TARGET_DIR}/token/circuit-breaker.sh"
  fi
fi

if [[ "$INSTALL_BRIDGE" -eq 1 ]]; then
  for bf in "BRIDGE_SOP.md" "RUNNERS.md" "SKILL.md" "TRACKER_TEMPLATE.md" "dispatch.sh"; do
    if [[ "$DRY_RUN" -eq 1 ]]; then
      echo "[dry-run] Would copy bridge/${bf} -> ${TARGET_DIR}/bridge/${bf}"
    else
      guard_no_symlink_escape "${TARGET_DIR}/bridge/${bf}"

      cp "${SCRIPT_DIR}/bridge/${bf}" "${TARGET_DIR}/bridge/${bf}"
    fi
  done
  for ef in "run-hermes-headless.sh" "run-claude-headless.sh" "run-codex-headless.sh" "run-generic-worker.sh"; do
    if [[ "$DRY_RUN" -eq 1 ]]; then
      echo "[dry-run] Would copy bridge/examples/${ef} -> ${TARGET_DIR}/bridge/examples/${ef}"
    else
      guard_no_symlink_escape "${TARGET_DIR}/bridge/examples/${ef}"

      cp "${SCRIPT_DIR}/bridge/examples/${ef}" "${TARGET_DIR}/bridge/examples/${ef}"
    fi
  done
  if [[ "$DRY_RUN" -eq 0 ]]; then
    chmod +x "${TARGET_DIR}/bridge/dispatch.sh" "${TARGET_DIR}/bridge/examples/"*.sh
  fi
fi

transaction_commit

# 9. Verification report
echo ""
if [[ "$DRY_RUN" -eq 1 ]]; then
  echo "Dry-run complete. Re-run without --dry-run to apply changes."
else
  TOTAL_BYTES=0
  echo "=== Verification Report (v${STARTER_VERSION}) ==="
  for f in "${ALWAYS_ON_TARGETS[@]}"; do
    SZ="$(file_bytes "${TARGET_DIR}/${f}")"
    TOTAL_BYTES=$((TOTAL_BYTES + SZ))
    printf "  %-28s %6d B\n" "${f}" "${SZ}"
  done
  printf "  %-28s %6d B (hard cap: 22528 B)\n" "TOTAL always-on" "${TOTAL_BYTES}"
  printf "  %-28s %6d B\n" "STATE.md" "$(file_bytes "${TARGET_DIR}/STATE.md")"
  printf "  %-28s %6d B\n" ".agentignore" "$(file_bytes "${TARGET_DIR}/.agentignore")"
  if [[ -n "$POINTER_DST" ]]; then
    printf "  %-28s %6d B (thin adapter pointer)\n" "${POINTER_DST}" "$(file_bytes "${TARGET_DIR}/${POINTER_DST}")"
  fi
  echo ""
  echo "RESULT: installed files listed above"
  echo "PROCESS: transaction committed; overwrite approvals honored"
  echo "EVIDENCE: archive/lean-agent-transaction-${TIMESTAMP}.tsv plus health-check output"
  echo "Next steps:"
  echo "  2. Run: bash ${TARGET_DIR}/scripts/health-check.sh ${TARGET_DIR}"
  echo "  3. Run all 16 verification checks in guides/TRAP_TESTS.md."
fi

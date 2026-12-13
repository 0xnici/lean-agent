#!/usr/bin/env bash
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT; FAIL=0
ok(){ echo "[PASS] $1"; }; bad(){ echo "[FAIL] $1"; FAIL=1; }
# symlink file overwrite
mkdir -p "$TMP/t1"; ln -s "$TMP/outside.md" "$TMP/t1/AGENTS.md"
bash "$ROOT/install.sh" "$TMP/t1" --agent muse >/dev/null 2>&1 && bad "symlink file" || ok "symlink file overwrite refused"
[[ ! -e "$TMP/outside.md" ]] && ok "outside file untouched" || bad "outside touched"
# symlink directory escape
mkdir -p "$TMP/t2" "$TMP/evil"; ln -s "$TMP/evil" "$TMP/t2/memory"
bash "$ROOT/install.sh" "$TMP/t2" --agent muse >/dev/null 2>&1 && bad "symlink dir" || ok "symlink directory escape refused"
# dry-run no change
mkdir -p "$TMP/t3"; bash "$ROOT/install.sh" "$TMP/t3" --agent muse --dry-run >/dev/null 2>&1
[[ -z "$(ls -A "$TMP/t3")" ]] && ok "dry-run modifies nothing" || bad "dry-run modified"
# rollback integrity
mkdir -p "$TMP/t4"; echo "original soul" > "$TMP/t4/SOUL.md"
bash "$ROOT/install.sh" "$TMP/t4" --agent muse --approve-overwrite SOUL.md >/dev/null 2>&1
BK="$(ls -d "$TMP/t4"/archive/pre-100-bootstrap-* | head -1)"
bash "$ROOT/scripts/rollback.sh" "$TMP/t4" "$BK" >/dev/null 2>&1 && grep -q "original soul" "$TMP/t4/SOUL.md" && ok "rollback restores verified backup" || bad "rollback"
# invalid token rejected
bash "$ROOT/token/log-usage.sh" add t fast m -5 0 0 0.01 >/dev/null 2>&1 && bad "negative token" || ok "negative token rejected"
# audit log redacts secret detail
bash "$ROOT/scripts/audit-log.sh" "$TMP/audit.log" muse task1 install "api_key=abc"
grep -q redacted "$TMP/audit.log" && ! grep -q "abc" "$TMP/audit.log" && ok "audit log redacts secrets" || bad "audit redaction"

# profile protection: 1 to 4 existing profile files all refused
for n in 1 2 3 4; do
  mkdir -p "$TMP/pg$n"; i=0
  for f in SOUL.md AGENTS.md MEMORY.md IDENTITY.md; do i=$((i+1)); [ $i -le $n ] && echo live > "$TMP/pg$n/$f"; done
  bash "$ROOT/install.sh" "$TMP/pg$n" --agent muse >/dev/null 2>&1 && bad "profile $n files" || ok "profile protection refuses $n existing file(s)"
done


# per-file approval does not authorize other files
mkdir -p "$TMP/pf"; echo live-soul > "$TMP/pf/SOUL.md"; echo live-agents > "$TMP/pf/AGENTS.md"
bash "$ROOT/install.sh" "$TMP/pf" --agent muse --approve-overwrite SOUL.md >/dev/null 2>&1 && bad "per-file approval leaked" || ok "per-file approval does not authorize other files"
grep -q live-soul "$TMP/pf/SOUL.md" && grep -q live-agents "$TMP/pf/AGENTS.md" && ok "unapproved profile files preserved" || bad "profile preserved"
bash "$ROOT/install.sh" "$TMP/pf" --agent muse --dry-run >/dev/null 2>"$TMP/dry.err"; grep -q "not approved" "$TMP/dry.err" && ok "dry-run warns profile conflict" || bad "dry-run warning"


# symlink on every installer-written file refused
for f in STATE.md .lean-agent-meta ROUTING.md .agentignore; do
  rm -rf "$TMP/sl"; mkdir -p "$TMP/sl"; ln -s "$TMP/out-$f" "$TMP/sl/$f"
  bash "$ROOT/install.sh" "$TMP/sl" --agent muse --profile full >/dev/null 2>&1 && bad "symlink $f" || ok "symlink $f refused"
  [[ ! -e "$TMP/out-$f" ]] && ok "outside $f untouched" || bad "outside $f touched"
done

exit $FAIL

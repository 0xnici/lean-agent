#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fail(){ echo "[FAIL] $1" >&2; exit 1; }
ok(){ echo "[PASS] $1"; }
bytes(){ wc -c < "$1" | tr -d ' '; }

[[ "$(tr -d ' \n\r' < "$ROOT/VERSION")" == "1.2.0" ]] || fail "VERSION not 1.2.0"
grep -q '## \[1.2.0\]' "$ROOT/CHANGELOG.md" || fail "CHANGELOG missing 1.2.0"
ok "version 1.2.0 in VERSION and CHANGELOG"

# Charter is living, not dieted: floors and cap
[[ $(bytes "$ROOT/core/SOUL.md") -gt 4000 ]] || fail "SOUL still dieted"
[[ $(bytes "$ROOT/core/AGENTS.md") -gt 5000 ]] || fail "AGENTS still dieted"
[[ $(bytes "$ROOT/core/IDENTITY.md") -gt 1500 ]] || fail "IDENTITY still dieted"
total=0
for f in AGENTS.md MEMORY.md SOUL.md IDENTITY.md PREFERENCES.md; do
  total=$((total + $(bytes "$ROOT/core/$f")))
done
[[ $total -lt 22528 ]] || fail "always-on core $total >= 22528"
[[ $total -gt 12000 ]] || fail "always-on core $total still dieted"
ok "living charter floors pass, always-on core ${total} B under 22528 B cap"

for kw in "Truth" "Beauty" "Respect" "Fun" "Delight" "Connection" "Curiosity" "Due diligence" "colored boxes" "Self-Audit"; do
  grep -qi "$kw" "$ROOT/core/SOUL.md" || fail "SOUL missing: $kw"
done
ok "SOUL carries values, voice, visual gate, self-audit"

for kw in "No-Diet Rule" "Master Router Contract" "Skill Meat Standard" "owner's decision" "OUT_OF_SCOPE" "Eval before release"; do
  grep -qi "$kw" "$ROOT/core/AGENTS.md" || fail "AGENTS missing: $kw"
done
ok "AGENTS carries no-diet, master router, skill standard, overwrite policy"

# Thin-skill rule deleted everywhere it was guidance
if grep -RIn "Keep each active skill thin" "$ROOT/guides" "$ROOT/core" "$ROOT/README.md" | grep -v "deleted\|old\|misread" >/dev/null; then
  fail "thin-skill guidance still present"
fi
for g in MASTER_ROUTER.md VISUAL_REFERENCE.md RUBRIC_AND_EVAL.md SKILL_HYGIENE.md; do
  [[ -s "$ROOT/guides/$g" ]] || fail "missing guides/$g"
done
ok "thin-skill rule deleted, four craft guides present"

[[ $(grep -c '^## Test' "$ROOT/guides/TRAP_TESTS.md") -eq 16 ]] || fail "trap tests not 16"
ok "16 trap tests"

# Installer delivers craft guides on demand, into a temp dir only
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
bash "$ROOT/install.sh" "$TMP/ws" --agent muse --profile solo >/dev/null
for g in MASTER_ROUTER.md SKILL_STANDARD.md VISUAL_REFERENCE.md RUBRIC_AND_EVAL.md; do
  [[ -s "$TMP/ws/knowledge/lean-agent/$g" ]] || fail "installer missing knowledge/lean-agent/$g"
done
grep -qi "colored boxes" "$TMP/ws/SOUL.md" || fail "installed SOUL missing visual gate"
ok "installer delivers craft guides on demand with living charter"

# Living profile still protected: unapproved overwrite refused
mkdir -p "$TMP/live"; echo "my living soul" > "$TMP/live/SOUL.md"
if bash "$ROOT/install.sh" "$TMP/live" --agent muse --profile solo >/dev/null 2>&1; then
  fail "installer overwrote living profile without approval"
fi
[[ "$(cat "$TMP/live/SOUL.md")" == "my living soul" ]] || fail "living SOUL changed"
ok "living profile overwrite refused without per-file owner approval"

# 1. Runtime load budget trace: exact cumulative bytes, over-budget exit 2
printf '12345' > "$TMP/a.md"; printf '1234567' > "$TMP/b.md"
bash "$ROOT/scripts/load-trace.sh" --budget 12 --out "$TMP/trace.tsv" "$TMP/a.md|always-on" "$TMP/b.md|routed-skill" >/dev/null
grep -q $'TOTAL\t\t\t12\t12\t12\tWITHIN' "$TMP/trace.tsv" || fail "load trace total wrong"
if bash "$ROOT/scripts/load-trace.sh" --budget 11 "$TMP/a.md" "$TMP/b.md" >"$TMP/trace-over.tsv"; then
  fail "load trace over budget exited 0"
else [[ $? -eq 2 ]] || fail "load trace over budget exit not 2"; fi
grep -q "OVER" "$TMP/trace-over.tsv" || fail "load trace missing OVER"
ok "runtime load budget trace records order bytes reason and over-budget"

# 2. Visual reference needs a real approved asset, boxes/text fail
printf '\211PNG\r\n\032\nreal-image-bytes' > "$TMP/ref.png"
printf 'asset\tintent\ttraits\tapproval\nref.png\thero card\tsilhouette hair outfit\tapproved\n' > "$TMP/visual.tsv"
bash "$ROOT/scripts/visual-reference-check.sh" "$TMP/visual.tsv" >"$TMP/visual.out"
grep -q '^\[PASS\] ref.png' "$TMP/visual.out" || fail "real visual asset did not pass"
printf 'orange box labeled hero\n' > "$TMP/box.txt"
printf 'asset\tintent\ttraits\tapproval\nbox.txt\thero card\torange\tapproved\n' > "$TMP/visual-bad.tsv"
if bash "$ROOT/scripts/visual-reference-check.sh" "$TMP/visual-bad.tsv" >/dev/null 2>&1; then
  fail "colored box text passed visual reference check"
fi
sed 's/approved/pending/' "$TMP/visual.tsv" > "$TMP/visual-pending.tsv"
if bash "$ROOT/scripts/visual-reference-check.sh" "$TMP/visual-pending.tsv" >/dev/null 2>&1; then
  fail "unapproved visual reference passed"
fi
ok "visual reference gate requires real approved assets"

# 3. Specialist skill audit opens the inside
mkdir -p "$TMP/skill-good" "$TMP/skill-empty"
cat > "$TMP/skill-good/SKILL.md" <<'EOF'
---
name: demo
description: Trigger when owner asks for demo work.
---
## Workflow
1. Capture intent. 2. Build. 3. Prove.
## Examples
Good example and bad example with reasons.
## Failure cases
Stop condition when evidence is missing.
## Rubric
Score 0 1 2, threshold stated before the run.
## Evidence
Screenshot and test output receipt.
## Boundaries
Out of scope and approval gates.
EOF
printf '# Demo\nHeadings only.\n' > "$TMP/skill-empty/SKILL.md"
bash "$ROOT/scripts/skill-audit.sh" "$TMP/skill-good" >/dev/null || fail "full skill failed audit"
if bash "$ROOT/scripts/skill-audit.sh" "$TMP/skill-empty" >/dev/null 2>&1; then
  fail "empty specialist skill passed audit"
fi
ok "skill audit passes full craft and fails empty template"

# 4. Transactional installer on a copy of a living profile:
# dry-run diff changes nothing, simulated failure rolls back, success commits,
# and rollback.sh restores the living originals from the verified backup.
mkdir -p "$TMP/livecopy"
for f in SOUL.md AGENTS.md MEMORY.md IDENTITY.md; do echo "living $f" > "$TMP/livecopy/$f"; done
before="$(cat "$TMP/livecopy/SOUL.md")"
bash "$ROOT/install.sh" "$TMP/livecopy" --agent muse --profile solo --diff >"$TMP/diff.out" 2>&1
grep -q '^\[diff\] SOUL.md' "$TMP/diff.out" || fail "dry-run diff missing SOUL.md"
[[ "$(cat "$TMP/livecopy/SOUL.md")" == "$before" ]] || fail "dry-run diff modified living profile"
[[ ! -e "$TMP/livecopy/knowledge/lean-agent/MASTER_ROUTER.md" ]] || fail "dry-run created files"
ok "installer dry-run diff leaves living-profile copy untouched"

if bash "$ROOT/install.sh" "$TMP/livecopy" --agent muse --profile solo \
  --approve-overwrite SOUL.md --approve-overwrite AGENTS.md \
  --approve-overwrite MEMORY.md --approve-overwrite IDENTITY.md \
  --simulate-failure-after core >"$TMP/tx-fail.out" 2>&1; then
  fail "simulated installer failure exited 0"
fi
grep -q 'Pre-install state restored' "$TMP/tx-fail.out" || fail "transaction rollback not reported"
for f in SOUL.md AGENTS.md MEMORY.md IDENTITY.md; do
  [[ "$(cat "$TMP/livecopy/$f")" == "living $f" ]] || fail "rollback did not restore $f"
done
[[ ! -e "$TMP/livecopy/knowledge/lean-agent/MASTER_ROUTER.md" ]] || fail "rollback left created guide behind"
ok "installer transaction rolls back living-profile copy on failure"

bash "$ROOT/install.sh" "$TMP/livecopy" --agent muse --profile solo \
  --approve-overwrite SOUL.md --approve-overwrite AGENTS.md \
  --approve-overwrite MEMORY.md --approve-overwrite IDENTITY.md >"$TMP/tx-ok.out"
grep -q '^\[transaction\] Committed' "$TMP/tx-ok.out" || fail "transaction commit missing"
grep -q '^RESULT:' "$TMP/tx-ok.out" || fail "installer RESULT line missing"
grep -q '^PROCESS:' "$TMP/tx-ok.out" || fail "installer PROCESS line missing"
grep -q '^EVIDENCE:' "$TMP/tx-ok.out" || fail "installer EVIDENCE line missing"
for sc in load-trace.sh skill-audit.sh visual-reference-check.sh; do
  [[ -x "$TMP/livecopy/scripts/$sc" ]] || fail "installer missing scripts/$sc"
done
BACKUP_DIR="$(find "$TMP/livecopy/archive" -maxdepth 1 -type d -name 'pre-100-bootstrap-*' | sort | tail -n 1)"
[[ -n "$BACKUP_DIR" && -f "$BACKUP_DIR/SHA256SUMS.txt" ]] || fail "verified backup missing"
bash "$ROOT/scripts/rollback.sh" "$TMP/livecopy" "$BACKUP_DIR" >/dev/null
for f in SOUL.md AGENTS.md MEMORY.md IDENTITY.md; do
  [[ "$(cat "$TMP/livecopy/$f")" == "living $f" ]] || fail "rollback.sh did not restore $f"
done
ok "installer commits with backup and rollback.sh restores living originals"

# 5. PASS separated: result, process, evidence in text and JSON
bash "$ROOT/install.sh" "$TMP/verdict" --agent muse --profile solo >/dev/null
bash "$ROOT/scripts/health-check.sh" "$TMP/verdict" >"$TMP/health.out" || true
grep -q '^RESULT:' "$TMP/health.out" || fail "health RESULT missing"
grep -q '^PROCESS:' "$TMP/health.out" || fail "health PROCESS missing"
grep -q '^EVIDENCE:' "$TMP/health.out" || fail "health EVIDENCE missing"
bash "$ROOT/scripts/health-check.sh" --json "$TMP/verdict" >"$TMP/health.json" || true
grep -q '"verdict"' "$TMP/health.json" || fail "health JSON verdict missing"
grep -q '"evidence"' "$TMP/health.json" || fail "health JSON evidence missing"
ok "PASS result process evidence reported separately"


echo "All v1.2.0 tests passed."

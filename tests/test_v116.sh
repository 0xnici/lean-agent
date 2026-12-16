#!/usr/bin/env bash
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT; FAIL=0
ok() { echo "[PASS] $1"; }; bad() { echo "[FAIL] $1"; FAIL=1; }

# 1. compress-output rescues ERROR at line 2501 of 5000 under a 200 cap
seq 1 5000 | sed '2501s/.*/ERROR boom at 2501/' > "$TMP/big.txt"
OUT="$(bash "$ROOT/token/compress-output.sh" 200 < "$TMP/big.txt")"
echo "$OUT" | grep -q "ERROR boom at 2501" && ok "error line 2501 rescued" || bad "error line 2501 lost"
echo "$OUT" | head -1 | grep -q "status=error" && ok "envelope status" || bad "envelope status"
echo "$OUT" | head -1 | grep -q "truncated=true" && ok "envelope truncated" || bad "envelope truncated"
LINES="$(echo "$OUT" | wc -l | tr -d ' ')"
[[ "$LINES" -le 201 ]] && ok "cap respected ($LINES lines)" || bad "cap exceeded ($LINES)"

# 2. compress-output --json envelope
bash "$ROOT/token/compress-output.sh" --json --exit-code 1 200 < "$TMP/big.txt" > "$TMP/out.json"
python3 - "$TMP/out.json" <<'PY' && ok "json envelope fields" || bad "json envelope fields"
import json, sys
d = json.load(open(sys.argv[1]))
assert d["schema_version"] == 1 and d["status"] == "error" and d["exit_code"] == 1
assert d["truncated"] is True and d["total_lines"] == 5000
assert any("ERROR boom" in e for e in d["error_lines"])
assert d["raw_pointer"]
PY

# 3. small output passes through untruncated
SMALL="$(printf 'hello\nworld\n' | bash "$ROOT/token/compress-output.sh" 200)"
echo "$SMALL" | grep -q "truncated=false" && ok "small output untruncated" || bad "small output"

# 4. health-check --json schema and exit codes
mkdir -p "$TMP/ws"
bash "$ROOT/install.sh" "$TMP/ws" --agent muse >/dev/null 2>&1
bash "$ROOT/scripts/health-check.sh" --json "$TMP/ws" > "$TMP/h.json"; HC=$?
python3 - "$TMP/h.json" <<'PY' && ok "health json schema" || bad "health json schema"
import json, sys
d = json.load(open(sys.argv[1]))
assert d["schema_version"] == 1 and d["core_cap_bytes"] == 22528
assert d["enforcement"]["agentignore"] == "advisory"
assert d["enforcement"]["installer_guards"] == "enforced"
assert isinstance(d["checks"], list) and d["checks"]
PY
[[ "$HC" -eq 0 || "$HC" -eq 2 ]] && ok "health exit code sane ($HC)" || bad "health exit code $HC"
bash "$ROOT/scripts/health-check.sh" --json "$TMP/does-not-exist" > "$TMP/h2.json"; HC2=$?
[[ "$HC2" -eq 1 ]] && ok "health missing workspace exits 1" || bad "health missing exit $HC2"
python3 -c "import json; json.load(open('$TMP/h2.json'))" && ok "health json valid on failure" || bad "health json invalid on failure"

# 5. adapter auto-detect: noninteractive refuses silent choice
mkdir -p "$TMP/det/.cursor"
bash "$ROOT/install.sh" "$TMP/det" --agent auto --dry-run >"$TMP/det.out" 2>&1 \
  && bad "auto noninteractive chose silently" || ok "auto noninteractive fails closed"
grep -q "cursor" "$TMP/det.out" && ok "auto prints detection" || bad "auto detection not printed"
bash "$ROOT/install.sh" "$TMP/det" --agent auto --yes-detected --dry-run >/dev/null 2>&1 \
  && ok "auto with --yes-detected proceeds" || bad "auto --yes-detected"
mkdir -p "$TMP/det-none"
bash "$ROOT/install.sh" "$TMP/det-none" --agent auto --yes-detected --dry-run >/dev/null 2>&1 \
  && bad "auto with no markers proceeded" || ok "auto with no markers fails"

# 6. docs carry the honest claims
grep -q "advisory" "$ROOT/adapters/openclaw/README.md" && ok "openclaw advisory labeled" || bad "openclaw advisory"
grep -q "direct-evidence" "$ROOT/adapters/VERIFICATION_MATRIX.md" && ok "five-status matrix" || bad "matrix"
grep -q "Fail-Closed Routing" "$ROOT/core/ROUTING.md" && ok "fail-closed routing doc" || bad "routing doc"
grep -q "Status Isolation" "$ROOT/core/ROUTING.md" && ok "status isolation doc" || bad "status isolation"
grep -q "Measurement contract" "$ROOT/guides/HARDENING.md" && ok "measurement contract" || bad "measurement"
grep -q "Threat model" "$ROOT/guides/HARDENING.md" && ok "threat model" || bad "threat model"

exit "$FAIL"

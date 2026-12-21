#!/usr/bin/env bash
set -uo pipefail
# Audit the inside of specialist skills, not their names or pack size.
# Usage: skill-audit.sh SKILL_DIR_OR_SKILL_MD...
# A skill passes only with a trigger, ordered workflow, worked examples,
# edge/failure cases, a versioned rubric or threshold, evidence of done,
# and boundaries. Exit 0 all pass, 1 any fail, 2 usage error.
[[ $# -gt 0 ]] || { echo "Usage: skill-audit.sh SKILL_DIR_OR_SKILL_MD..." >&2; exit 2; }
failures=0; audited=0
has() { grep -Eqi "$1" "$2"; }
for input in "$@"; do
  file="$input"; [[ -d "$input" ]] && file="$input/SKILL.md"
  audited=$((audited+1)); missing=""
  if [[ ! -s "$file" ]]; then
    echo "[FAIL] $input missing-or-empty SKILL.md"; failures=$((failures+1)); continue
  fi
  bytes="$(wc -c < "$file" | tr -d ' ')"
  has '(^description:|trigger|when to use|use when|pemicu)' "$file" || missing="$missing trigger"
  has '(workflow|procedure|steps|urutan|langkah)' "$file" || missing="$missing workflow"
  has '(example|contoh)' "$file" || missing="$missing examples"
  has '(edge case|failure|fail|gagal|kondisi gagal|stop condition)' "$file" || missing="$missing failure-cases"
  has '(rubric|rubrik|threshold|ambang|score|skor)' "$file" || missing="$missing rubric"
  has '(evidence|bukti|receipt|screenshot|test output)' "$file" || missing="$missing evidence"
  has '(boundary|boundaries|out.of.scope|approval|acc|batas)' "$file" || missing="$missing boundaries"
  if [[ -n "$missing" ]]; then
    echo "[FAIL] $file bytes=$bytes missing:$missing"; failures=$((failures+1))
  else
    echo "[PASS] $file bytes=$bytes trigger workflow examples failure-cases rubric evidence boundaries"
  fi
done
echo "RESULT audited=$audited failed=$failures"
echo "PROCESS audit-inside-each-skill"
echo "EVIDENCE per-skill lines above"
[[ "$failures" -eq 0 ]]

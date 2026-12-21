#!/usr/bin/env bash
set -uo pipefail
# Verify a visual-reference manifest points at real assets, not boxes/text.
# Manifest TSV columns: asset<TAB>intent<TAB>traits<TAB>approval
# approval is approved or pending. Paths resolve relative to the manifest.
# Exit 0 only when every row is a real image/video asset and approved.
MANIFEST="${1:-}"
[[ -n "$MANIFEST" && -f "$MANIFEST" ]] || { echo "Usage: visual-reference-check.sh MANIFEST.tsv" >&2; exit 2; }
BASE="$(cd "$(dirname "$MANIFEST")" && pwd)"; rows=0; failures=0
is_real_asset() {
  local f="$1" magic
  [[ -s "$f" ]] || return 1
  magic="$(head -c 16 "$f" | od -An -tx1 | tr -d ' \n')"
  case "$magic" in
    89504e47*|ffd8ff*|47494638*|52494646????????57454250*|000000*66747970*|1a45dfa3*) return 0 ;;
  esac
  # SVG is a real rendered asset only when it contains drawing elements,
  # not merely a labeled rectangle used as a placeholder card.
  if head -c 65536 "$f" | grep -Eqi '<svg' && head -c 65536 "$f" | grep -Eqi '<(path|circle|ellipse|polygon|image|use)[ >]'; then
    return 0
  fi
  return 1
}
while IFS=$'\t' read -r asset intent traits approval extra || [[ -n "${asset:-}" ]]; do
  [[ -z "${asset:-}" || "$asset" == \#* || "$asset" == "asset" ]] && continue
  rows=$((rows+1)); path="$asset"; [[ "$path" != /* ]] && path="$BASE/$asset"
  problem=""
  is_real_asset "$path" || problem="$problem not-a-real-image-or-video-asset"
  [[ -n "${intent:-}" ]] || problem="$problem missing-intent"
  [[ -n "${traits:-}" ]] || problem="$problem missing-distinguishing-traits"
  [[ "${approval:-}" == "approved" ]] || problem="$problem not-owner-approved"
  if [[ -n "$problem" ]]; then
    echo "[FAIL] $asset$problem"; failures=$((failures+1))
  else
    echo "[PASS] $asset bytes=$(wc -c < "$path" | tr -d ' ') intent-and-traits-present owner-approved"
  fi
done < "$MANIFEST"
[[ "$rows" -gt 0 ]] || { echo "[FAIL] manifest has no reference rows"; exit 1; }
echo "RESULT rows=$rows failed=$failures"
echo "PROCESS real-asset-and-approval-gate"
echo "EVIDENCE per-asset lines above"
[[ "$failures" -eq 0 ]]

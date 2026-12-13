#!/usr/bin/env bash
set -euo pipefail
# Rollback a Lean Agent install from its SHA-256 verified backup.
# Usage: rollback.sh <target_dir> <backup_dir> [--dry-run]
TARGET="${1:?target dir required}"; BACKUP="${2:?backup dir required}"; DRY="${3:-}"
[[ -f "$BACKUP/SHA256SUMS.txt" ]] || { echo "Error: no SHA256SUMS.txt in backup." >&2; exit 1; }
while read -r hash rel; do
  [[ -z "${rel:-}" ]] && continue
  src="$BACKUP/$rel"; dst="$TARGET/$rel"
  [[ -L "$dst" ]] && { echo "Error: refusing rollback through symlink $dst" >&2; exit 1; }
  if [[ "$DRY" == "--dry-run" ]]; then echo "[dry-run] restore $rel"; continue; fi
  mkdir -p "$(dirname "$dst")"; cp -p "$src" "$dst"
  actual="$(sha256sum "$dst" | awk '{print $1}')"
  [[ "$actual" == "$hash" ]] || { echo "Error: hash mismatch after restore $rel" >&2; exit 1; }
  echo "restored $rel"
done < "$BACKUP/SHA256SUMS.txt"
echo "Rollback complete and hash verified."

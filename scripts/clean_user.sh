#!/usr/bin/env bash
# monnezzaio — deletes the configured regenerable caches. Dry-run by default.
# Usage:  bash clean_user.sh            (show what it would do)
#         bash clean_user.sh --apply
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
. "$HERE/_config.sh"

APPLY=0
[ "${1:-}" = "--apply" ] && APPLY=1

total=0
for rel in "${MONNEZZAIO_CACHE_TARGETS[@]}"; do
  p="$HOME/$rel"
  [ -e "$p" ] || continue
  if [ -L "$p" ]; then
    printf '%10s  %s (symlink -> %s, skipped)\n' "-" "$rel" "$(readlink "$p")"
    continue
  fi
  if ! monnezzaio_on_target "$p"; then
    printf '%10s  %s (outside the target disk, skipped)\n' \
      "$(du -sh "$p" 2>/dev/null | cut -f1)" "$rel"
    continue
  fi
  size=$(du -sh "$p" 2>/dev/null | cut -f1)
  kb=$(du -sk "$p" 2>/dev/null | cut -f1)
  printf '%10s  %s\n' "$size" "$rel"
  total=$((total + kb))
  if [ "$APPLY" -eq 1 ]; then
    rm -rf "$p" && echo "          removed"
  fi
done

printf '\nTotal: %s\n' "$(numfmt --to=iec --suffix=B $((total*1024)) 2>/dev/null || echo "${total}K")"
if [ "$APPLY" -eq 0 ]; then
  echo ">>> DRY-RUN. Run with: bash $0 --apply"
else
  df -h "$MONNEZZAIO_ROOT" | tail -1
fi

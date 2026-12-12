#!/usr/bin/env bash
# monnezzaio — read-only disk inventory. Deletes nothing.
# Usage: bash report.sh
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
. "$HERE/_config.sh"

hr() { printf '\n=== %s\n' "$1"; }

hr "Target filesystem ($MONNEZZAIO_ROOT)"
df -h "$MONNEZZAIO_ROOT" 2>/dev/null
if [ -n "$MONNEZZAIO_ARCHIVE" ]; then
  df -h "$MONNEZZAIO_ARCHIVE" 2>/dev/null
fi
if findmnt -no FSTYPE "$MONNEZZAIO_ROOT" 2>/dev/null | grep -q btrfs; then
  echo "btrfs: 'df' reports the whole pool, not the directory."
fi

hr "Symlinks in \$HOME pointing elsewhere (do NOT count on the target disk)"
find "$HOME" -maxdepth 1 -type l -printf '%f -> %l\n' 2>/dev/null | sort

hr "Top 10 directories in \$HOME (target filesystem only)"
du -xh --max-depth=1 "$HOME" 2>/dev/null | sort -rh | head -10

hr "Files over 300 MB on the target filesystem"
find "$HOME" -xdev -type f -size +300M -printf '%s\t%p\n' 2>/dev/null \
  | sort -rn | head -15 | awk -F'\t' '{printf "%8.1f MB  %s\n", $1/1048576, $2}'

hr "Configured caches"
for rel in "${MONNEZZAIO_CACHE_TARGETS[@]}"; do
  p="$HOME/$rel"
  [ -e "$p" ] || continue
  if monnezzaio_on_target "$p"; then
    printf '%8s  %s\n' "$(du -sh "$p" 2>/dev/null | cut -f1)" "$rel"
  else
    printf '%8s  %s  (outside the target disk: frees nothing here)\n' \
      "$(du -sh "$p" 2>/dev/null | cut -f1)" "$rel"
  fi
done

hr "Project build directories (first 10)"
find "$HOME" -xdev -maxdepth 5 -type d \
  \( -name target -o -name node_modules -o -name build -o -name dist \) \
  -prune -printf '%p\n' 2>/dev/null | while read -r p; do
    printf '%8s  %s\n' "$(du -sh "$p" 2>/dev/null | cut -f1)" "${p/#$HOME/\~}"
  done | sort -rh | head -10

hr "System (non-interactive sudo, if available)"
if sudo -n true 2>/dev/null; then
  for d in /var/cache/pacman/pkg /var/lib/systemd/coredump; do
    [ -d "$d" ] && printf '%8s  %s\n' "$(sudo -n du -sh "$d" 2>/dev/null | cut -f1)" "$d"
  done
  if compgen -G "/var/cache/pacman/pkg/download-*" >/dev/null; then
    printf '%8s  partial download-* directories\n' \
      "$(sudo -n du -shc /var/cache/pacman/pkg/download-* 2>/dev/null | tail -1 | cut -f1)"
  fi
  for d in /var/cache/apt/archives /var/cache/dnf /var/cache/zypp/packages; do
    [ -d "$d" ] && printf '%8s  %s\n' "$(sudo -n du -sh "$d" 2>/dev/null | cut -f1)" "$d"
  done
else
  echo "non-interactive sudo unavailable: privileged measurements skipped"
fi
journalctl --disk-usage 2>/dev/null | tail -1

hr "Snapshots"
if command -v snapper >/dev/null 2>&1; then
  if sudo -n true 2>/dev/null; then
    sudo -n snapper -c "$MONNEZZAIO_SNAPPER_CONF" --csvout list 2>/dev/null \
      | awk -F, 'NR>1 && $3 ~ /^[0-9]+$/ {printf "#%-4s %-6s %-20s %s\n", $3, $6, $8, $12}'
    echo "prunable: sudo python3 $HERE/snapshot_keep_last2.py"
  else
    echo "requires sudo: sudo snapper -c $MONNEZZAIO_SNAPPER_CONF list"
  fi
else
  echo "snapper not installed"
fi

hr "Existing quarantine"
[ -n "$MONNEZZAIO_ARCHIVE" ] && du -sh "$MONNEZZAIO_ARCHIVE"/monnezzaio-* 2>/dev/null | sort -rh | head

hr "Note"
echo "The gap between 'df' and the sum of 'du' is almost always space held by"
echo "snapshots (btrfs) or by deleted files still open by a process."

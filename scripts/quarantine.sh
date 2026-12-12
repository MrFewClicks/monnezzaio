#!/usr/bin/env bash
# monnezzaio — quarantines a directory using tar.
# Uses tar instead of mv because filesystems such as NTFS/exFAT reject names
# containing ':' and other forbidden characters, leaving a half copy behind.
#
# Usage: bash quarantine.sh <directory>
set -eu
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
. "$HERE/_config.sh"

SRC="${1:?usage: quarantine.sh <directory>}"
[ -d "$SRC" ] || { echo "not a directory: $SRC" >&2; exit 1; }

if [ -z "$MONNEZZAIO_ARCHIVE" ]; then
  cat >&2 <<'EOF'
MONNEZZAIO_ARCHIVE is not set.
Pick a disk other than the one you want to free, for example:
  export MONNEZZAIO_ARCHIVE=/mnt/disk2/quarantine
or put it in ~/.config/monnezzaio/config.sh.
EOF
  exit 1
fi

mkdir -p "$MONNEZZAIO_ARCHIVE"
D="$MONNEZZAIO_ARCHIVE/monnezzaio-$(date +%F)"
mkdir -p "$D"
NAME="$(basename "$SRC")"
PARENT="$(cd "$(dirname "$SRC")" && pwd)"
TAR="$D/$NAME.tar.gz"
[ -e "$TAR" ] && { echo "already exists: $TAR" >&2; exit 1; }

tar czf "$TAR" -C "$PARENT" "$NAME"
n_tar=$(tar tzf "$TAR" | wc -l)
n_src=$(find "$SRC" -type f | wc -l)
echo "tar:  $TAR ($(du -h "$TAR" | cut -f1), $n_tar entries)"
echo "orig: $SRC ($n_src files)"

if [ "$n_tar" -lt "$n_src" ]; then
  echo "ERROR: the tarball has fewer entries than the original files. Deleting nothing." >&2
  exit 2
fi

rm -rf "$SRC"
echo "original removed."
echo "to restore: tar xzf '$TAR' -C '$PARENT'"

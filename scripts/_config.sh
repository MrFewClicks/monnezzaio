#!/usr/bin/env bash
# Loads the monnezzaio configuration. Sourced by every script.
# Order: sensible defaults -> ~/.config/monnezzaio/config.sh -> environment.

MONNEZZAIO_ROOT="${MONNEZZAIO_ROOT:-/}"
MONNEZZAIO_ARCHIVE="${MONNEZZAIO_ARCHIVE:-}"
MONNEZZAIO_SNAPPER_CONF="${MONNEZZAIO_SNAPPER_CONF:-root}"
MONNEZZAIO_CACHE_TARGETS=(
  ".gradle/caches"
  ".cache/thumbnails"
  ".cache/ms-playwright"
  ".cache/uv"
  ".cache/cargo-xwin"
  ".config/chromium/Default/Cache"
)

# ~/.config/monnezzaio/config.sh may override anything above.
_CFG="${XDG_CONFIG_HOME:-$HOME/.config}/monnezzaio/config.sh"
if [ -f "$_CFG" ]; then
  # shellcheck disable=SC1090
  . "$_CFG"
fi

# A cache on another filesystem does not free space on the target.
# Returns 0 (true) when the path sits on the SAME device as the target.
# The check is by device, not by path prefix: with MONNEZZAIO_ROOT="/" every
# path would start with "/" and the test would always pass.
monnezzaio_on_target() {
  local dev_root dev_path
  dev_root=$(stat -c '%d' -- "$MONNEZZAIO_ROOT" 2>/dev/null) || return 1
  dev_path=$(stat -Lc '%d' -- "$1" 2>/dev/null) || return 1
  [ "$dev_root" = "$dev_path" ]
}

# monnezzaio configuration — copy this file to
#   ~/.config/monnezzaio/config.sh
# and adapt the values to your machine. If the file does not exist, defaults apply.

# Filesystem you want to free space on (the one `df` should report).
MONNEZZAIO_ROOT="${MONNEZZAIO_ROOT:-/}"

# Where user data is quarantined (projects, vaults, artifacts).
# Prefer another disk: if it is the same filesystem, quarantine frees nothing.
# If left empty, quarantine.sh refuses to run.
MONNEZZAIO_ARCHIVE="${MONNEZZAIO_ARCHIVE:-}"

# Snapper configuration to use (see /etc/snapper/configs/).
MONNEZZAIO_SNAPPER_CONF="${MONNEZZAIO_SNAPPER_CONF:-root}"

# Regenerable caches, paths relative to $HOME. Add your own.
MONNEZZAIO_CACHE_TARGETS=(
  ".gradle/caches"
  ".cache/thumbnails"
  ".cache/ms-playwright"
  ".cache/uv"
  ".cache/cargo-xwin"
  ".cache/huggingface"
  ".config/chromium/Default/Cache"
)

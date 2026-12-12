# monnezzaio

A skill for [OpenCode](https://opencode.ai) that frees disk space **without
breaking anything**: measure first, propose, delete only regenerable data,
quarantine user data to another disk, then verify.

Born from a real cleanup that reclaimed **44 GB** on a btrfs machine without
losing a single file.

## What it does

- **Measures** the disk while telling apart what actually matters: caches living
  on other filesystems (symlinks), btrfs snapshot space, rebuildable build dirs.
- **Clears caches**, user and system, dry-run by default.
- **Quarantines** projects and folders as dated `tar.gz`, checking the archive
  holds as many entries as the original before removing it.
- **Prunes snapper snapshots**, keeping the last N and explicitly protecting the
  `current` snapshot and any marked `important=yes`.

## Install

```bash
git clone https://github.com/MrFewClicks/monnezzaio ~/.config/opencode/skills/monnezzaio
mkdir -p ~/.config/monnezzaio
cp ~/.config/opencode/skills/monnezzaio/scripts/config.example.sh \
   ~/.config/monnezzaio/config.sh
$EDITOR ~/.config/monnezzaio/config.sh
```

Then, in OpenCode: `/monnezzaio`, or simply ask "free some disk space".

## Command line usage

```bash
S=~/.config/opencode/skills/monnezzaio/scripts

bash $S/report.sh                  # inventory, read-only
bash $S/clean_user.sh              # show what it would delete
bash $S/clean_user.sh --apply      # delete the configured caches
bash $S/quarantine.sh ~/projects/old-project

sudo python3 $S/snapshot_keep_last2.py            # dry-run
sudo python3 $S/snapshot_keep_last2.py --apply    # keep the last 2
```

## Configuration

Everything lives in `~/.config/monnezzaio/config.sh` (see
`scripts/config.example.sh`):

| Variable | Meaning |
|---|---|
| `MONNEZZAIO_ROOT` | filesystem to free (default `/`) |
| `MONNEZZAIO_ARCHIVE` | quarantine disk — **preferably another disk** |
| `MONNEZZAIO_SNAPPER_CONF` | snapper config (default `root`) |
| `MONNEZZAIO_CACHE_TARGETS` | regenerable caches, paths relative to `$HOME` |

## The traps this skill exists to avoid

1. **`df` on btrfs reports the whole pool**, not the subdirectory. `du` tells the
   real content.
2. **Symlinks fool the sizes**: `~/.cache` on another disk does not free the disk
   you are looking at. The scripts label every such entry as "outside the target".
3. **`mv` to NTFS fails** on names containing `:` and leaves half copies — which
   is why quarantine uses `tar`.
4. **`snapper --columns` does not exist** in every version: a parser expecting CSV
   from a failed command reads zero snapshots. If the script reads zero snapshots
   while the table is full, it stops with an error instead of proceeding.
5. **Snapshot `#0` and `important=yes` ones must not be touched**: they can be the
   only base you can restore from.

## Requirements

Linux, `bash`, `python3`, `tar`, `du`, `find`. `snapper` and `btrfs-progs` only
for the snapshot part. `pacman`/`apt`/`dnf` are detected automatically by the
report; the package cache cleanup is left to you.

## License

MIT — see [LICENSE](LICENSE).

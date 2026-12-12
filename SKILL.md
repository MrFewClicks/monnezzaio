---
name: monnezzaio
description: Frees disk space with a method: measure first, propose, delete only what is regenerable, quarantine user data to another disk, then verify. Handles user and system caches, build directories, btrfs/snapper snapshots and quarantine. Use it when the disk is full or when the user asks to free space, clean the disk, clear caches, delete snapshots, or says "monnezzaio". Triggers - free space, disk cleanup, disk full, df, cache, snapper snapshot, paccache, coredump, quarantine.
---

# Monnezzaio — free space without breaking anything

**Rule number one: nothing gets deleted before measuring, and before the user
has chosen.** Measure, show a table with sizes, act only on confirmed items.

## Install

```bash
git clone https://github.com/MrFewClicks/monnezzaio ~/.config/opencode/skills/monnezzaio
mkdir -p ~/.config/monnezzaio
cp ~/.config/opencode/skills/monnezzaio/scripts/config.example.sh \
   ~/.config/monnezzaio/config.sh      # then edit it
```

`config.sh` defines the target filesystem (`MONNEZZAIO_ROOT`), the quarantine
disk (`MONNEZZAIO_ARCHIVE`), the snapper config (`MONNEZZAIO_SNAPPER_CONF`) and
the list of regenerable caches (`MONNEZZAIO_CACHE_TARGETS`).

## 1. Measure

```bash
bash ~/.config/opencode/skills/monnezzaio/scripts/report.sh
```

What it looks at, and why:

| Item | Why |
|---|---|
| `df` on the target + `findmnt` | on btrfs `df` reports the **whole pool**, not the directory |
| `du -xh --max-depth=1 $HOME` | `-x` stays on one filesystem: skips symlinks to other disks |
| files > 300 MB | the single monsters: ISOs, disk images, `.so` files |
| configured caches | labelled "outside the target disk" when they do not count |
| build dirs (`target`, `node_modules`, `build`, `dist`) | often tens of GB, fully rebuildable |
| package manager cache, coredumps, journal | the always-regenerable system items |
| snapper snapshots | number, date, description |

**Symlink trap**: it is normal for `~/.cache`, `~/.cargo`, `~/.npm`, `~/.lmstudio`
to point to another disk. Deleting there **does not free the target disk**.
Check with `stat -c %d` (device) before counting a size: `report.sh` already does
it and labels such entries.

**btrfs trap**: `df /home` reports the pool. The gap between `df` and the sum of
`du` is almost always **snapshot** space — often the largest item of all.

## 2. Sort into three buckets

1. **Regenerable, no sudo** — user caches:
   `bash scripts/clean_user.sh` (dry-run) then `--apply`.
2. **Regenerable, with sudo** — package caches (`paccache -rk1` on Arch,
   `apt clean` / `dnf clean all` elsewhere), partial `download-*` directories,
   `/var/lib/systemd/coredump/*`, `journalctl --vacuum-size=100M`, build
   directories of known projects **only if** the user confirms they rebuild.
3. **User data → quarantine, never `rm`** — projects, vaults, artifacts:
   `bash scripts/quarantine.sh <directory>`.

Before any system deletion, show the size and ask.

## 3. Quarantine

```bash
bash scripts/quarantine.sh "$HOME/projects/old-project"
```

The script writes a dated `tar.gz` under `MONNEZZAIO_ARCHIVE`, compares the
number of entries in the tarball with the number of original files, and
**refuses to delete** if the tarball has fewer. It uses `tar` instead of `mv`
because NTFS/exFAT reject names containing `:` (error `Invalid argument`) and
leave half-copied directories behind.

Always report: where the tarball is, how many entries, and how to restore it
(`tar xzf … -C <parent>`).

## 4. Snapshots — the delicate part

```bash
sudo python3 scripts/snapshot_keep_last2.py           # dry-run
sudo python3 scripts/snapshot_keep_last2.py --apply
sudo python3 scripts/snapshot_keep_last2.py --keep 3  # keep the last 3
```

Non-negotiable rules:

- **never** `#0` (the `current` snapshot, not deletable);
- **never** snapshots whose `userdata` contains `important=yes`: those are the
  bases you restore from (e.g. "Fresh Installation");
- it keeps the last N by number and deletes the rest in ascending order;
- if a delete fails because the snapshot has children, re-run the script.

**Known bug not to reintroduce**: some snapper versions reject `--columns`
(`unknown global option`). A parser that expects CSV from a failed command gets
zero rows: if the count says "0 snapshots" while the table is full, **stop**, do
not proceed. The script uses `--csvout list` with Python's `csv` module and exits
with an error when it reads zero snapshots.

Space does not come back immediately after a delete: run
`sudo btrfs filesystem sync /`, then read `df` again.

## 5. Final verification (mandatory)

```bash
df -h "$MONNEZZAIO_ROOT"
du -xh --max-depth=1 "$HOME" | sort -rh | head -10
sudo snapper -c "$MONNEZZAIO_SNAPPER_CONF" list
```

If you moved directories containing notes (Obsidian, wikis), put the `.md` files
back or fix the links: a moved notes folder means dozens of broken wikilinks.

## 6. Safety

- The sudo password is never stored, never pasted into a file, never reused:
  ask for it and use it once (`printf '%s\n' "$PW" | sudo -S -p ''`).
- Back up before touching sources or a vault, and **not in `/tmp`** (it can be
  wiped mid-job): use `MONNEZZAIO_ARCHIVE`.
- If an item is not clearly regenerable, ask. Never assume a project is
  disposable because of its name.
- One writer at a time: first delete, then update the notes.

## Real-world reference case

Arch/CachyOS, btrfs with `/` and `/home` on the same pool, NTFS archive on a
second NVMe: **81 GB → 37 GB used, 44 GB freed** in one pass, with no data loss.
Where it came from: antiX build dir (`rootfs`+`builder`+`iso`, 7.5 GB), 39
snapshots spanning two weeks (~28 GB), pacman cache (1.22 GB), coredumps
(266 MB), partial downloads (479 MB), plus ~3 GB of user caches.

---

## Navigation

- `README.md`: overview and license
- `scripts/config.example.sh`: what to configure

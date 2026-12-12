#!/usr/bin/env python3
"""monnezzaio — deletes snapper snapshots except the last N (default 2).

Always excludes:
  - number 0 ("current", not deletable)
  - snapshots whose userdata contains important=yes (restore bases)

Note: some snapper versions do NOT support --columns. That is why this uses
`--csvout list` and reads the "number" column with Python's csv module.

Usage:
  sudo python3 snapshot_keep_last2.py              # dry-run
  sudo python3 snapshot_keep_last2.py --apply
  sudo python3 snapshot_keep_last2.py --keep 3
Environment: SNAPPER_CONFIG (default "root")
"""
import csv
import io
import os
import subprocess
import sys

CONF = os.environ.get("SNAPPER_CONFIG", "root")
APPLY = "--apply" in sys.argv
KEEP_N = 2
if "--keep" in sys.argv:
    i = sys.argv.index("--keep")
    try:
        KEEP_N = max(0, int(sys.argv[i + 1]))
    except (IndexError, ValueError):
        sys.exit("--keep requires a number")


def run(cmd):
    return subprocess.run(cmd, capture_output=True, text=True)


def list_snapshots():
    p = run(["snapper", "-c", CONF, "--csvout", "list"])
    if p.returncode != 0:
        sys.exit(f"snapper list failed: {p.stderr.strip()}")
    snaps = []
    for r in csv.DictReader(io.StringIO(p.stdout)):
        num = (r.get("number") or "").strip()
        if not num.isdigit():
            continue
        snaps.append({
            "number": int(num),
            "type": (r.get("type") or "").strip(),
            "date": (r.get("date") or "").strip(),
            "userdata": (r.get("userdata") or "").strip(),
            "desc": (r.get("description") or "").strip(),
        })
    if not snaps:
        sys.exit("ERROR: 0 snapshots parsed but snapper answered. "
                 "Do not proceed: the parser is broken, not the system.")
    return snaps


def main():
    snaps = list_snapshots()
    protected = [s for s in snaps if s["number"] == 0 or "important=yes" in s["userdata"]]
    candidates = sorted((s for s in snaps if s not in protected), key=lambda s: s["number"])

    print(f"snapshots total: {len(snaps)}  protected: {len(protected)}  "
          f"candidates: {len(candidates)}")
    for s in protected:
        print(f"  PROTECTED #{s['number']:<4} {s['type']:<6} {s['date']:<20} {s['desc'][:40]}")

    if len(candidates) <= KEEP_N:
        print(f"\nCandidates <= {KEEP_N}: nothing to do.")
        return 0

    keep = candidates[-KEEP_N:] if KEEP_N else []
    delete = candidates[:-KEEP_N] if KEEP_N else candidates
    print(f"\nKEEPING ({len(keep)}): " + ", ".join(f"#{s['number']}" for s in keep))
    print(f"DELETING ({len(delete)}): " + " ".join(f"#{s['number']}" for s in delete))

    if not APPLY:
        print(f"\n>>> DRY-RUN. Run with: sudo python3 {sys.argv[0]} --apply")
        return 0

    print("\n=== delete ===")
    failed = []
    for s in delete:
        p = run(["snapper", "-c", CONF, "delete", str(s["number"])])
        ok = p.returncode == 0
        print(f"  #{s['number']}: {'ok' if ok else 'FAILED ' + p.stderr.strip()[:100]}")
        if not ok:
            failed.append(s["number"])

    run(["btrfs", "filesystem", "sync", "/"])
    print("\n=== remaining ===")
    for s in list_snapshots():
        print(f"  #{s['number']:<4} {s['type']:<6} {s['date']}")
    if failed:
        print(f"\nfailed: {failed} — re-run the script: children must go after parents")
    print("\nSpace returns after the sync, not immediately: read df again.")
    return 0


if __name__ == "__main__":
    sys.exit(main())

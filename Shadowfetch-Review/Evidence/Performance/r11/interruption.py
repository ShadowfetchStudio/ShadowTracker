"""Characterize the recorded timestamp failure without relabeling it a passed trial."""
import csv
import json
from pathlib import Path
import subprocess
import sys
from board import BASE, WORK, SHAPES, FILES, OLD, verify, check, sha

assert __debug__
root = Path(sys.argv[1]).resolve()
assert root.parent == WORK
label = sys.argv[2]
assert label in ["interrupted", "original/144"]
folder = root / label
for name in ["run.log", "process.csv", "stages.csv"]:
    assert sha(folder / name) == sha(BASE / label / name)
subprocess.run(["python3", "-B", BASE.parent / "final/check.py", folder, "144"], check=True)
subprocess.run(["python3", "-B", BASE.parent / "summary.py", folder], check=True)
timestamp_failures = []
fractions = 0
stores = 0
for line in (folder / "run.log").read_text().splitlines()[1:3]:
    side, rev, checksum = line.split()
    assert sha(root / f"{rev}-144") == checksum
    for n, cycles in SHAPES:
        seed = {name: (root / f"seed-144-{n}/store-1" / name).read_bytes() for name in FILES}
        for pair in range(1, 7):
            for i in range(1, cycles + 1):
                store = folder / f"{n}-{pair}-{side}/store-{i}"
                check(store, n, rev != OLD)
                cache = json.loads((store / "snapshot_cache.json").read_bytes())
                if isinstance(cache, dict):
                    cache = cache["readings"]
                history = json.loads((store / "history_48h.json").read_bytes())
                if rev != OLD:
                    for item in cache:
                        series = history[item["accountID"]]
                        fraction = item.get("observationFraction")
                        assert all("observationFraction" not in x for x in series[:-1])
                        assert fraction == series[-1].get("observationFraction")
                        if fraction is not None:
                            assert 0 < fraction < 1
                            fractions += 1
                mismatches = [(row["fetchedAt"], history[row["accountID"]][-1]["timestamp"]) for row in cache
                              if history[row["accountID"]][-1]["timestamp"] != row["fetchedAt"]]
                if mismatches:
                    assert rev == OLD
                    timestamp_failures.append((str(store.relative_to(folder)), len(mismatches), sorted(set(mismatches))))
                else:
                    verify(store, seed, 144, n, rev)
                    stores += 1
print(f"{stores} stores passed full validation, {len(timestamp_failures)} failed timestamp equality")
for location, rows, instants in timestamp_failures:
    for before, after in instants:
        print(f"FAIL {location} with {rows} mismatches. Snapshot {before}, history {after}.")
with (folder / "process.csv").open() as f:
    processes = list(csv.DictReader(f))
wall = sum(float(r["real_s"]) for r in processes)
cpu = sum(float(r["user_s"]) + float(r["sys_s"]) for r in processes)
print(f"Additional cost {len(processes)} processes, {wall:.2f} s wall, {cpu:.2f} s CPU")
print(f"Matching nonzero R11 fractions in {fractions} of 3456 account instances")
expected = {
    "interrupted": [("48-3-baseline/store-4", 48, [("2026-12-27T18:01:01Z", "2026-12-27T18:01:02Z")])],
    "original/144": [("12-5-baseline/store-2", 12, [("2026-12-27T18:03:56Z", "2026-12-27T18:03:57Z")]),
                     ("48-1-baseline/store-4", 48, [("2026-12-27T18:04:00Z", "2026-12-27T18:04:01Z")])]
}
assert timestamp_failures == expected[label]

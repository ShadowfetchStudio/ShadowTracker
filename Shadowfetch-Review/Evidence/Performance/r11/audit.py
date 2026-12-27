"""Reopen retained scratch data independently of the timed processes."""
import json
from pathlib import Path
import subprocess
import sys

from board import BASE, INITIAL, REPEATS, WORK, SHAPES, R10, sha, check, verify, FILES

assert __debug__
# Both original/144 attempts failed timestamp equality. interruption.py retains
# and evaluates them separately. Do not mix their timings with valid trials.
INITIAL = [row for row in INITIAL if row[2] != "original/144"]
root = Path(sys.argv[1]).resolve()
assert root.parent == WORK
for name in ["identity.log", "inputs.log"]:
    assert sha(root / name) == sha(BASE / name)
for line in (BASE / "identity.log").read_text().splitlines():
    if " executable " in line:
        revision, depth, _, digest = line.split()
        assert sha(root / f"{revision}-{depth}") == digest
seeds = {}
for depth in [24, 144]:
    for n, _ in SHAPES:
        folder = root / f"seed-{depth}-{n}/store-1"
        seed = {name: (folder / name).read_bytes() for name in FILES}
        for name, data in seed.items():
            assert f"{depth} {n} {name} {len(data)} {sha(folder/name)}" in (BASE / "inputs.log").read_text()
        seeds[depth, n] = seed
        verify(folder, seed, depth, n, None)
        check(folder, n, True)
print("Eight executable and sixteen input hashes match")
stores = profiles = 0
fractions = {"R10": 0, "R11": 0}
counts = dict(fractions)
for control, depth, label in INITIAL + REPEATS + [("4c8e2c8", 144, "followup/144")]:
    group = root / label
    for name in ["run.log", "stages.csv", "process.csv"]:
        assert sha(group / name) == sha(BASE / label / name)
    result = subprocess.check_output(["python3", "-B", BASE.parent / "final/check.py", group, str(depth)], text=True)
    assert result.strip() in (group / "run.log").read_text()
    for line in (group / "run.log").read_text().splitlines()[1:3]:
        side, revision, _ = line.split()
        tagged = side == "candidate" or control == R10
        scope = "R11" if side == "candidate" else "R10"
        for count, cycles in SHAPES:
            for pair in range(1, 7):
                for i in range(1, cycles + 1):
                    store = group / f"{count}-{pair}-{side}/store-{i}"
                    verify(store, seeds[depth, count], depth, count, revision)
                    check(store, count, tagged)
                    if tagged:
                        history = json.loads((store / "history_48h.json").read_bytes())
                        for row in json.loads((store / "snapshot_cache.json").read_bytes())["readings"]:
                            series = history[row["accountID"]]
                            assert all("observationFraction" not in s for s in series[:-1])
                            fraction = row.get("observationFraction")
                            assert fraction == series[-1].get("observationFraction")
                            if fraction is not None:
                                assert 0 < fraction < 1
                                fractions[scope] += 1
                            counts[scope] += 1
                    stores += 1
                    profiles += count
    print(label, result.strip(), flush=True)
assert (stores, profiles) == (5184, 124416)
print(f"Verified {stores} stores, {profiles} account instances and all expected tags")
for scope in counts:
    print(f"{scope} matched fractional timestamps in {fractions[scope]} of {counts[scope]} rows")

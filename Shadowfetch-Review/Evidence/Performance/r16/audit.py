"""Reopen retained scratch data independently of the timed processes."""
import json
import traceback
from pathlib import Path
import subprocess
import sys

from board import OLD, BASE, INITIAL, REPEATS, WORK, SHAPES, R14, R15, sha, check, verify, FILES

from report import followups

assert __debug__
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
print("Nine executable and sixteen input hashes match")
stores = profiles = 0
fractions = {"R14": 0, "R15": 0, "R16": 0}
counts = dict(fractions)
failures = []
trials = INITIAL + REPEATS + followups(BASE)
for control, depth, label in trials:
    previous_failures = len(failures)
    group = root / label
    log = (group / "run.log").read_text().splitlines()
    assert log[1].split()[1] == control
    assert log[2].split()[1] == (root / "identity.log").read_text().split()[0]
    for line in log[1:3]:
        _, revision, digest = line.split()
        assert sha(root / f"{revision}-{depth}") == digest
    assert min(int(row.split()[-1]) for row in log[3:5]) > 60
    for name in ["run.log", "stages.csv", "process.csv"]:
        assert sha(group / name) == sha(BASE / label / name)
    result = subprocess.check_output(["python3", "-B", BASE.parent / "final/check.py", group, str(depth)], text=True)
    assert result.strip() in (group / "run.log").read_text()
    for line in (group / "run.log").read_text().splitlines()[1:3]:
        side, revision, _ = line.split()
        tagged = side == "candidate" or control in (R14, R15)
        scope = "R16" if side == "candidate" else ("R14" if control == R14 else "R15")
        for count, cycles in SHAPES:
            for pair in range(1, 7):
                for i in range(1, cycles + 1):
                    store = group / f"{count}-{pair}-{side}/store-{i}"
                    try:
                        verify(store, seeds[depth, count], depth, count, revision)
                    except AssertionError as exc:
                        frame = traceback.extract_tb(exc.__traceback__)[-1]
                        if revision != OLD or Path(frame.filename).name != "tagged.py" or frame.lineno != 102:
                            raise
                        history = json.loads((store / "history_48h.json").read_bytes())
                        rows = json.loads((store / "snapshot_cache.json").read_bytes())
                        times = [(row["fetchedAt"], history[row["accountID"]][-1]["timestamp"]) for row in rows]
                        mismatches = [(a, b) for a, b in times if a != b]
                        assert mismatches
                        failures.append((str(store.relative_to(root)), len(mismatches), sorted(set(mismatches))))
                        print("FAIL", *failures[-1])
                    check(store, count, tagged)
                    if tagged:
                        history = json.loads((store / "history_48h.json").read_bytes())
                        for row in json.loads((store / "snapshot_cache.json").read_bytes())["readings"]:
                            series = history[row["accountID"]]
                            assert all("observationFraction" not in s for s in series[:-1])
                            assert all("windowUsage" not in s and "windowResets" not in s for s in series)
                            assert all(point["paceZone"] == "healthy" for point in series)
                            fraction = row.get("observationFraction")
                            assert fraction == series[-1].get("observationFraction")
                            if fraction is not None:
                                assert 0 < fraction < 1
                                fractions[scope] += 1
                            counts[scope] += 1
                    stores += 1
                    profiles += count
    flagged = "FAILED tagged.py" in (group / "run.log").read_text()
    assert (len(failures) > previous_failures) == flagged
    print(label, result.strip(), "Timestamp failures", len(failures) - previous_failures, flush=True)
assert (stores, profiles) == (len(trials) * 288, len(trials) * 6912)
assert counts["R16"] == profiles // 2
print(f"Audited {stores} stores and {profiles} account instances")
print(f"{stores-len(failures)} stores passed. {len(failures)} failed on {OLD} with "
      f"{sum(n for _, n, _ in failures)} timestamp mismatches")
print(f"All {stores//2} candidate stores passed")
print("All R14, R15 and R16 fixture samples have the expected healthy pace and omit single-window maps")
for scope in counts:
    print(f"{scope} matched fractional timestamps in {fractions[scope]} of {counts[scope]} rows")

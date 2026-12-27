"""Summarize raw timing files and verify each group's scope."""
from pathlib import Path
import sys
from board import BASE, INITIAL, REPEATS, R7, R10
from compare import read_trial, report, costs

assert __debug__
# Both original/144 attempts failed timestamp equality. interruption.py retains
# and evaluates them separately. Do not mix their timings with valid trials.
INITIAL = [row for row in INITIAL if row[2] != "original/144"]
root = Path(sys.argv[1]) if len(sys.argv) > 1 else BASE
revision = (root / "identity.log").read_text().split()[0]
data = {}
followup = [(R7, 144, "followup/144")]
for control, depth, label in INITIAL + REPEATS + followup:
    log = (root / label / "run.log").read_text().splitlines()
    assert log[1].split()[1] == control and log[2].split()[1] == revision
    assert "Validated identity markers" in log[-1]
    data[label] = read_trial(root, label)
    report(label, [data[label]])
for control in [R7, R10]:
    series = [data[label] for rev, depth, label in INITIAL + REPEATS if rev == control and depth == 24]
    assert len(series) == 7
    report(f"{control} all tagged trials", series)
    report(f"{control} last three", series[-3:])
report("R7 full-history pair and confirmation", [data["paired/144"], data["followup/144"]])
for group, name in [(INITIAL, "Initial"), (REPEATS, "Repeats"), (followup, "Full repeat"),
                    (INITIAL + REPEATS + followup, "All completed")]:
    rows = [r for _, _, label in group for r in data[label][1]]
    wall, cpu = costs(rows)
    print(f"{name} {len(rows)} processes, {wall:.2f} s wall, {cpu:.2f} s CPU")

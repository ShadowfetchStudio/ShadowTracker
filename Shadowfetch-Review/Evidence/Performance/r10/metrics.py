"""Recompute matched results for both previous builds under the existing tagged protocol."""
from pathlib import Path
import sys

from measure import INITIAL, ADDITIONAL, GROUPS, HERE, R7, R9
from compare import read_trial, report, costs

assert __debug__
root = Path(sys.argv[1]) if len(sys.argv) > 1 else HERE
candidate = (root / "identity.log").read_text().split()[0]
all_trials = INITIAL + ADDITIONAL
data = {}
for label in all_trials:
    log = (root / label / "run.log").read_text().splitlines()
    control = label.split("/")[1] if label in ADDITIONAL else dict((v, k) for k, v in GROUPS)[label.split("/")[0]]
    assert log[1].split()[1] == control and log[2].split()[1] == candidate
    assert "Verified final identity marker" in log[-1]
    data[label] = read_trial(root, label)
    report(label, [data[label]])
for control, name in [(R7, "paired"), (R9, "previous")]:
    keys = [f"{name}/24"] + [label for label in ADDITIONAL if control in label]
    report(f"{control} all tagged trials", [data[k] for k in keys])
    report(f"{control} last three", [data[k] for k in keys[-3:]])
for keys, name in [(INITIAL, "Initial"), (ADDITIONAL, "Repeats"), (all_trials, "All")]:
    rows = [r for k in keys for r in data[k][1]]
    wall, cpu = costs(rows)
    print(f"{name} {len(rows)} processes, {wall:.2f} s wall, {cpu:.2f} s CPU")

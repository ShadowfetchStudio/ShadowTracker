"""Recompute qualified comparisons and cost every failed attempt separately."""
import csv
from pathlib import Path
import sys
from board import BASE, INITIAL, REPEATS, OLD, R7, R14, R15, FULL, CONFIRM
from compare import read_trial, report, costs


def followups(root):
    return [(rev, depth, f"again-{rev}/{depth}") for rev, depth, _ in INITIAL
            if (root / f"again-{rev}/{depth}").exists()]


def summarize(root):
    revision = (root / "identity.log").read_text().split()[0]
    data = {}
    failures = []
    followup = followups(root)
    schedule = INITIAL + REPEATS + followup
    for control, depth, label in schedule:
        path = root / label / "run.log"
        if not path.exists() or not path.stat().st_size:
            raise RuntimeError(f"Comparison still missing or in progress at {label}")
        log = path.read_text().splitlines()
        assert log[1].split()[1] == control and log[2].split()[1] == revision
        if log[-1].startswith("FAILED tagged.py"):
            assert control == OLD
            print(label, "FAILED timestamp equality. Excluded from validated comparisons")
            with (root / label / "process.csv").open() as f:
                procs = list(csv.DictReader(f))
            assert len(procs) == 24
            failures.extend(procs)
            continue
        assert "Validated identity markers" in log[-1]
        data[label] = read_trial(root, label)
        report(label, [data[label]])
    assert set(CONFIRM).issubset(followup)
    for control in [R7, R15]:
        series = [data[label] for rev, depth, label in INITIAL + REPEATS if rev == control and depth == 24]
        assert len(series) == 7
        report(f"{control} all tagged trials", series)
        report(f"{control} last three", series[-3:])
    for control in FULL:
        full = [data[label] for rev, depth, label in schedule if rev == control and depth == 144]
        assert len(full) == 2
        report(f"{control} full history and repeat", full)
    for group, name in [(INITIAL, "Initial"), (REPEATS, "Repeats"), (followup, "Confirmation"),
                        (schedule, "All validated"), ([], "Failed"), (schedule, "All attempts")]:
        rows = [r for _, _, label in group if label in data for r in data[label][1]]
        if name in ["Failed", "All attempts"]:
            rows.extend(failures)
        wall, cpu = costs(rows)
        print(f"{name} {len(rows)} processes, {wall:.2f} s wall, {cpu:.2f} s CPU")


if __name__ == "__main__":
    assert __debug__
    summarize(Path(sys.argv[1]) if len(sys.argv) > 1 else BASE)

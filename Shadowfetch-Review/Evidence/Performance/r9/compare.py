"""Validate logs and recompute paired and pooled results from the retained raw CSVs."""
from pathlib import Path
from statistics import median
import csv
import sys


def read_trial(root, label):
    folder = root / label
    log = (folder / "run.log").read_text()
    depth = 24 if label.startswith(("repeat/", "confirm/")) else int(label.split("/")[1])
    assert f"Validated 288 stores with 6912 accounts, initial depth {depth}" in log
    assert "Validated matching inputs, identities, quota, tags and retained timestamps in 288 stores" in log
    ids = (root / "identity.log").read_text()
    for line in log.splitlines()[1:3]:
        _, sha, digest = line.split()
        assert f"{sha} {depth} executable {digest}" in ids
    for line in log.splitlines()[3:5]:
        assert int(line.rsplit(" ", 1)[-1]) > 60 and "cutoff margin" in line
    with (folder / "stages.csv").open() as f:
        s = list(csv.DictReader(f))
    with (folder / "process.csv").open() as f:
        p = list(csv.DictReader(f))
    assert len(s) == 288 and len(p) == 24
    for count, cycles in [("12", 16), ("48", 8)]:
        for i in range(1, 7):
            processes = sorted((r for r in p if r["accounts"] == count and int(r["pair"]) == i),
                               key=lambda r: int(r["order"]))
            order = ["baseline", "candidate"]
            assert [r["build"] for r in processes] == (order if i % 2 else order[::-1])
            for q in processes:
                stages = [r for r in s if all(q[k] == r[k] for k in ["accounts", "pair", "build"])]
                assert int(q["iterations"]) == cycles
                assert sorted(int(r["iteration"]) for r in stages) == list(range(1, cycles + 1))
                elapsed = sum(int(r[k]) for r in stages for k in ["construct_ns", "refresh_ns", "reopen_ns"])
                assert elapsed * 1e-9 < float(q["real_s"]) + 0.011
    return s, p


def costs(procs):
    return sum(float(r["real_s"]) for r in procs), sum(float(r["user_s"]) + float(r["sys_s"]) for r in procs)


def report(label, trials):
    print(label)
    for n in ["12", "48"]:
        for stage in ["construct", "refresh", "reopen"]:
            def values(data, side, pair=None):
                return [int(r[stage + "_ns"]) for group, _ in data for r in group
                        if r["accounts"] == n and r["build"] == side and (pair is None or int(r["pair"]) == pair)]
            old, new = [median(values(trials, side)) / 1e6 for side in ["baseline", "candidate"]]
            slower = sum(median(values([t], "candidate", i)) > median(values([t], "baseline", i))
                         for t in trials for i in range(1, 7))
            missed = sum(median(values([t], "candidate")) > median(values([t], "baseline")) * 1.10
                         for t in trials)
            verdict = f", {missed}/{len(trials)} medians over budget" if stage == "refresh" else ""
            print(f"  {n} accounts {stage} {old:.3f} to {new:.3f} ms, {(new/old-1)*100:+.2f}%, "
                  f"slower in {slower}/{6*len(trials)} pairs{verdict}")
        for side in ["baseline", "candidate"]:
            procs = [r for _, p in trials for r in p if r["accounts"] == n and r["build"] == side]
            wall, cpu = costs(procs)
            rss = median(int(r["max_rss_bytes"]) for r in procs) / 2**20
            print(f"  {n} accounts {side} wall {wall:.2f} s CPU {cpu:.2f} s peak RSS {rss:.3f} MiB")


if __name__ == "__main__":
    assert __debug__
    root = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent
    initial = [f"{folder}/{depth}" for folder in ["original", "paired", "previous"] for depth in (24, 144)]
    repeats = [f"repeat/{i}" for i in range(1, 7)]

    r7 = [f"confirm/4c8e2c8/{i}" for i in range(1, 4)]
    r8 = [f"confirm/306b2da/{i}" for i in range(1, 4)]
    all_trials = initial + repeats + r7 + r8
    data = {k: read_trial(root, k) for k in all_trials}
    for key, trial in data.items():
        report(key, [trial])
    report("R7 initial and six repeats", [data[k] for k in ["paired/24", *repeats]])
    report("R7 later confirmation", [data[k] for k in r7])
    report("R8 later confirmation", [data[k] for k in r8])
    report("R7 all tagged trials", [data[k] for k in ["paired/24", *repeats, *r7]])
    report("R8 all tagged trials", [data[k] for k in ["previous/24", *r8]])
    for keys, name in [(initial, "Initial"), (repeats, "Repeats"), (r7 + r8, "Confirmation"), (all_trials, "All")]:
        rows = [r for k in keys for r in data[k][1]]
        wall, cpu = costs(rows)
        print(f"{name} {len(rows)} processes, {wall:.2f} s wall, {cpu:.2f} s CPU")

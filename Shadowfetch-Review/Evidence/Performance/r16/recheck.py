"""Recompute matched results from persisted CSVs and receipts with Python's standard library."""
import csv
from pathlib import Path
from statistics import median

assert __debug__, "Run without -O"
BASE = Path(__file__).resolve().parent
MANIFEST = (BASE / "identity.log").read_text()
CANDIDATE = MANIFEST.splitlines()[0].split()[0]
SIDES = ("baseline", "candidate")
CONTROLS = ("3dea6f5", "4c8e2c8", "8cf78de", "86c73a2")
assert len(CANDIDATE) == 7 and CANDIDATE not in CONTROLS


def read(path):
    with path.open() as stream:
        return list(csv.DictReader(stream))


def verify_trial(folder):
    receipt = (folder / "run.log").read_text().splitlines()
    depth = 24 if folder.parent.parent.name == "repeat" else int(folder.name)
    assert depth in (24, 144)
    _, control, _ = receipt[1].split()
    assert control in CONTROLS
    for line, label, build in zip(receipt[1:3], SIDES, (control, CANDIDATE)):
        side, revision, sha = line.split()
        assert side == label and revision == build
        assert f"{revision} {depth} executable {sha}" in MANIFEST
    assert all(int(s.split()[-1]) > 60 and "margin seconds" in s for s in receipt[3:5])
    assert any(f"Validated 288 stores with 6912 accounts, initial depth {depth}" in s for s in receipt)
    failed = receipt[-1].startswith("FAILED tagged.py")
    if failed:
        assert control == CONTROLS[0]
    else:
        assert "Validated identity markers" in receipt[-1]
        assert "Validated matching inputs" in receipt[-2]
    processes = read(folder / "process.csv")
    stages = read(folder / "stages.csv")
    assert len(processes) == 24 and len(stages) == 288
    for accounts, iterations in [("12", 16), ("48", 8)]:
        for pair in range(1, 7):
            for order, side in enumerate(SIDES if pair % 2 else SIDES[::-1], 1):
                def matches(row):
                    return row["accounts"] == accounts and int(row["pair"]) == pair and row["build"] == side
                process, = filter(matches, processes)
                assert int(process["order"]) == order and int(process["iterations"]) == iterations
                assert int(process["max_rss_bytes"]) > 0
                group = list(filter(matches, stages))
                assert [int(r["iteration"]) for r in group] == list(range(1, iterations + 1))
                durations = [int(r[stage + "_ns"]) for r in group for stage in ("construct", "refresh", "reopen")]
                assert min(durations) > 0 and sum(durations) / 1e9 < float(process["real_s"]) + 0.011
    return control, depth, failed, processes, stages


def stage_medians(groups, key="refresh_ns", pair=None):
    return [median(int(r[key]) for group in groups for r in group if r["build"] == side
                   and (pair is None or int(r["pair"]) == pair)) / 1e6 for side in SIDES]


def process_stats(rows, side):
    p = [r for r in rows if r["build"] == side]
    return (sum(float(r["real_s"]) for r in p),
            sum(float(r["user_s"]) + float(r["sys_s"]) for r in p),
            median(int(r["max_rss_bytes"]) for r in p) / 2**20)


def summarize():
    candidates = {p.parent for p in BASE.rglob("stages.csv")}
    assert candidates == {p.parent for p in BASE.rglob("process.csv")} == {p.parent for p in BASE.rglob("run.log")}
    trials = {p: verify_trial(p) for p in sorted(candidates)}
    assert len(trials) >= 22
    failed = [str(p.relative_to(BASE)) for p, (_, _, flag, _, _) in trials.items() if flag]
    print(f"Checked {len(trials)} groups, {24 * len(trials)} processes, {288 * len(trials)} stage records")
    print("Failed trial exclusions", ", ".join(failed) or "none")
    for control in CONTROLS:
        for depth in (24, 144):
            if control == "86c73a2" and depth == 24:
                continue
            folders = [p for p, (rev, d, flag, _, _) in trials.items() if (rev, d, flag) == (control, depth, False)]
            if depth == 24 and control != CONTROLS[0]:
                assert len(folders) == 7
            if depth == 144 and control != CONTROLS[0]:
                assert len(folders) == 2
            if not folders:
                assert control == CONTROLS[0] and failed
                continue
            for n in ("12", "48"):
                groups = [[r for r in trials[p][4] if r["accounts"] == n] for p in folders]
                procs = [r for p in folders for r in trials[p][3] if r["accounts"] == n]
                a, b = stage_medians(groups)
                bad = [p for p, group in zip(folders, groups)
                       for before, after in [stage_medians([group])] if after > before * 1.10]
                slower = sum(after > before for group in groups for pair in range(1, 7)
                             for before, after in [stage_medians([group], pair=pair)])
                print(f"{control} {n}x{depth} refresh {a:.3f} to {b:.3f} ms {(b / a - 1) * 100:+.2f}%, "
                      f"{len(bad)}/{len(folders)} misses, {slower}/{6 * len(groups)} slower pairs")
                if bad:
                    print("  Misses", ", ".join(str(p.relative_to(BASE)) for p in bad))
                if len(groups) == 7:
                    changes = [(new / old - 1) * 100 for i in range(7)
                               for old, new in [stage_medians(groups[:i] + groups[i+1:])]]
                    print(f"  Single omissions {min(changes):+.2f}% to {max(changes):+.2f}%")
                for k in ("construct_ns", "reopen_ns"):
                    x, y = stage_medians(groups, k)
                    print(f"  {k[:-3]} {x:.3f} to {y:.3f} ms")
                for side in SIDES:
                    wall, cpu, rss = process_stats(procs, side)
                    print(f"  {side} wall {wall:.2f} s CPU {cpu:.2f} s median peak RSS {rss:.3f} MiB")
    all_processes = [p for trial in trials.values() for p in trial[3]]
    wall = sum(float(p["real_s"]) for p in all_processes)
    cpu = sum(float(p["user_s"]) + float(p["sys_s"]) for p in all_processes)
    print(f"All attempts {len(all_processes)} processes, {wall:.2f} s wall, {cpu:.2f} s CPU")


if __name__ == "__main__":
    summarize()

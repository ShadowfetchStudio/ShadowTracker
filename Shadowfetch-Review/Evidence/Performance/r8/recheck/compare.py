"""Verify matching executables, trial order and samples before pooling Round 7 pairs."""
from pathlib import Path
from statistics import median
import csv
import subprocess

base = Path(__file__).resolve().parent
for depth in [24, 144]:
    trials = sorted(base.glob(f"{depth}-*"))
    if not trials:
        continue
    main = base.parent / "paired" / ("full" if depth == 144 else "")
    original = (main / "run.log").read_text().splitlines()[1:3]
    all_stages = []
    for trial, folder in enumerate([main, *trials]):
        log = (folder / "run.log").read_text()
        assert f"Validated 288 stores with 6912 accounts, initial depth {depth}" in log
        assert log.splitlines()[1:3] == original
        assert "144 stores (3456 account instances)" in (folder / "source-check.log").read_text()
        with (folder / "stages.csv").open() as f:
            stages = list(csv.DictReader(f))
        with (folder / "process.csv").open() as f:
            processes = list(csv.DictReader(f))
        assert len(stages) == 288 and len(processes) == 24
        for accounts in ["12", "48"]:
            for pair in range(1, 7):
                ordered = sorted((r for r in processes if r["accounts"] == accounts and int(r["pair"]) == pair),
                                 key=lambda r: int(r["order"]))
                sides = ["baseline", "candidate"]
                assert [r["build"] for r in ordered] == (sides if pair % 2 else sides[::-1])
        label = f"Repeat {trial}" if trial else "Initial"
        print(f"{depth} samples, {label}")
        table = subprocess.check_output(["python3", "-B", base.parent.parent / "summary.py", folder], text=True)
        for line in table.splitlines():
            print(f"| {label} " + line.replace("baseline", "4c8e2c8").replace("candidate", "306b2da"))
        all_stages.append(stages)

    def compare(rows, label):
        print(f"{depth} samples, {label}")
        for count in ["12", "48"]:
            for column in ["construct_ns", "refresh_ns", "reopen_ns"]:
                def stage(side, trial=None, pair=None):
                    values = [int(r[column]) for i, data in enumerate(rows) for r in data
                              if r["accounts"] == count and r["build"] == side
                              and (trial is None or trial == i) and (pair is None or int(r["pair"]) == pair)]
                    return median(values) / 1e6
                old, new = stage("baseline"), stage("candidate")
                slower = sum(stage("candidate", t, p) > stage("baseline", t, p)
                             for t in range(len(rows)) for p in range(1, 7))
                print(f"  {count} accounts {column[:-3]} {old:.3f} to {new:.3f} ms, "
                      f"{(new/old - 1) * 100:+.2f}%, slower in {slower}/{len(rows) * 6} pairs")
    for i, trial in enumerate(all_stages):
        compare([trial], f"Repeat {i}" if i else "Initial")
    compare(all_stages[:4], "Initial and first three repeats")
    if len(all_stages) > 4:
        compare(all_stages[4:], "Later repeats only")
        compare(all_stages, "All trials")

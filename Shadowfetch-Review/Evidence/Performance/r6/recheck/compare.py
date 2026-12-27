"""Recompute all full-history recheck results and the pooled Round 5 comparison."""
from pathlib import Path
import csv
from statistics import median
import subprocess

d = Path(__file__).resolve().parent
main = d.parent / "paired/full"
inputs = [main, d / "1", d / "2", d / "3", d / "original"]
pool = {"12": {"baseline": [], "candidate": []}, "48": {"baseline": [], "candidate": []}}
rows = []
for i, folder in enumerate(inputs):
    if not folder.joinpath("stages.csv").exists() and i == 4:
        continue
    with (folder / "stages.csv").open() as file:
        stages = list(csv.DictReader(file))
    log = (folder / "run.log").read_text()
    assert "Validated 288 stores with 6912 accounts, initial depth 144" in log
    hashes = log.splitlines()[1:3]
    if i < 4:
        assert hashes == (main / "run.log").read_text().splitlines()[1:3]
    else:
        assert hashes[1] == (main / "run.log").read_text().splitlines()[2]
    label = "R5 main" if not i else ("Original repeat" if i == 4 else f"R5 repeat {i}")
    control = "9332820" if i < 4 else "3dea6f5"
    print(label)
    table = subprocess.check_output(["python3", "-B", d.parent.parent / "summary.py", folder], text=True)
    for line in table.splitlines():
        print(f"| {label} " + line.replace("baseline", control).replace("candidate", "efd775d"))
    for group in pool:
        values = {}
        for side in pool[group]:
            subset = [x for x in stages if x["accounts"] == group and x["build"] == side]
            values[side] = [int(x["refresh_ns"]) for x in subset]
            if i < 4:
                pool[group][side].extend(values[side])
        old, new = [median(x) / 1e6 for x in values.values()]
        print(f"{group} accounts {old:.3f} to {new:.3f} ms, {(new / old - 1) * 100:+.2f}%")
for group, values in pool.items():
    old, new = [median(x) / 1e6 for x in values.values()]
    print(f"R5 main plus three repeats, {group} accounts, {len(values['baseline'])} per build, "
          f"{old:.3f} to {new:.3f} ms, {(new / old - 1) * 100:+.2f}%")

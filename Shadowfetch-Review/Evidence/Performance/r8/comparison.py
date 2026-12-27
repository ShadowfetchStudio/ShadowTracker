"""Recompute medians and compare matched pairs for the saved offline runs."""
import csv
from pathlib import Path
from statistics import median

base = Path(__file__).resolve().parent
for control, folder in [("3dea6f5", base), ("4c8e2c8", base / "paired")]:
    for depth, directory in [(24, folder), (144, folder / "full")]:
        with (directory / "stages.csv").open() as file:
            timings = list(csv.DictReader(file))
        with (directory / "process.csv").open() as file:
            processes = list(csv.DictReader(file))
        assert len(processes) == 24 and len(timings) == 288
        for count, cycles in [("12", 16), ("48", 8)]:
            rows = [r for r in timings if r["accounts"] == count]
            procs = [r for r in processes if r["accounts"] == count]
            for pair in range(1, 7):
                order = sorted((r for r in procs if int(r["pair"]) == pair), key=lambda r: int(r["order"]))
                sides = ["baseline", "candidate"]
                assert [r["build"] for r in order] == (sides if pair % 2 else sides[::-1])
                for side in sides:
                    selected = [r for r in rows if int(r["pair"]) == pair and r["build"] == side]
                    assert sorted(int(r["iteration"]) for r in selected) == list(range(1, cycles + 1))
            print(f"{depth} samples, {count} accounts, {control} versus 306b2da")
            for column in ["construct_ns", "refresh_ns", "reopen_ns"]:
                def ms(side, pair=None):
                    return median(int(r[column]) for r in rows if r["build"] == side
                                  and (pair is None or int(r["pair"]) == pair)) / 1_000_000
                old, new = ms("baseline"), ms("candidate")
                slower = sum(ms("candidate", i) > ms("baseline", i) for i in range(1, 7))
                print(f"  {column[:-3]} {old:.3f} -> {new:.3f} ms ({new - old:+.3f} ms, "
                      f"{(new / old - 1) * 100:+.1f}%). Slower in {slower}/6 pairs.")

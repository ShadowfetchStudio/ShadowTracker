"""Reproduce both isolated comparisons and pool all observations without filtering."""
from contextlib import redirect_stdout
import csv
from io import StringIO
from statistics import median
from encoding import BASE, BUILDS, SHAPES, report

assert __debug__
records = []
for name in ["encoding", "encoding-repeat"]:
    path = BASE / f"{name}.csv"
    out = StringIO()
    with redirect_stdout(out):
        report(path)
    assert (BASE / f"{name}.log").read_text().endswith(out.getvalue())
    print(name)
    print(out.getvalue(), end="")
    with path.open() as f:
        records.append(list(csv.DictReader(f)))

print("Pooled")
for n, depth in SHAPES:
    groups = [[r for r in trial if int(r["accounts"]) == n and int(r["depth"]) == depth] for trial in records]
    def median_ns(rows, rev):
        return median(int(r["encode_ns"]) for r in rows if r["build"] == rev)
    durations = [median_ns(groups[0] + groups[1], build) for build in BUILDS]
    old, new = [ns / 1e6 for ns in durations]
    faster = 0
    for trial in groups:
        for i in range(1, 7):
            pair = [r for r in trial if int(r["pair"]) == i]
            a, b = [median_ns(pair, rev) for rev in BUILDS]
            faster += int(b < a)
    assert len({r["bytes"] for group in groups for r in group}) == 1
    print(f"| {n} | {depth} | {groups[0][0]['bytes']} | {old:.3f} | {new:.3f} | "
          f"{(new/old-1)*100:+.2f}% | {faster}/12 |")

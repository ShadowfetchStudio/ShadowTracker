"""Vary one trial at a time for context. Qualification still uses all seven."""
from statistics import median
from board import R7, R15, INITIAL, REPEATS, BASE
from compare import read_trial

assert __debug__
for control in [R7, R15]:
    labels = [label for rev, depth, label in INITIAL + REPEATS if rev == control and depth == 24]
    inputs = {label: read_trial(BASE, label) for label in labels}
    assert len(inputs) == 7
    for n in ("12", "48"):
        def delta(excluded):
            rows = [r for label, (stages, _) in inputs.items() if label != excluded
                    for r in stages if r["accounts"] == n]
            a, b = [median(int(r["refresh_ns"]) for r in rows if r["build"] == side)
                    for side in ("baseline", "candidate")]
            return (b / a - 1) * 100
        values = [delta(label) for label in labels]
        print(f"{control} {n} accounts, full sample {delta(None):+.2f}%, "
              f"single omissions {min(values):+.2f}% to {max(values):+.2f}%, "
              f"{sum(n > 10 for n in values)}/7 over 10%")
        for label, value in zip(labels, values):
            print(f"  Omit {label} alone {value:+.2f}%")

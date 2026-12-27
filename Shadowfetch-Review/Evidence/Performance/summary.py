"""Print medians and process totals from an output directory."""
import csv
from pathlib import Path
import statistics
import sys

root = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).parent
with (root / "stages.csv").open() as f:
    stages = list(csv.DictReader(f))
with (root / "process.csv").open() as f:
    processes = list(csv.DictReader(f))

for count, times in [("12", 16), ("48", 8)]:
    for build in ["baseline", "candidate"]:
        runs = [x for x in processes if (x["accounts"], x["build"]) == (count, build)]
        samples = [x for x in stages if (x["accounts"], x["build"]) == (count, build)]
        assert len(runs) == 6 and len(samples) == 6 * times
        assert sorted(int(r["order"]) for r in runs) == [1, 1, 1, 2, 2, 2]
        assert sorted((int(x["pair"]), int(x["iteration"])) for x in samples) == [
            (i, j) for i in range(1, 7) for j in range(1, times + 1)]
        def median_ms(name):
            return statistics.median(int(x[name]) for x in samples) / 1e6
        construct, refresh, reopen = map(median_ms, ["construct_ns", "refresh_ns", "reopen_ns"])
        wall = sum(float(r["real_s"]) for r in runs)
        cpu = sum(float(r["user_s"]) + float(r["sys_s"]) for r in runs)
        rss = statistics.median(int(r["max_rss_bytes"]) for r in runs) / 2**20
        print(f"| {count} | {build} | {len(samples)} | {construct:.3f} | {refresh:.3f} | {reopen:.3f} | "
              f"{wall:.2f} | {cpu:.2f} | {rss:.2f} |")

"""From the workspace root, run python3 -B projects/shadowtracker/Shadowfetch-Review/Evidence/Performance/run.py."""
from pathlib import Path
import csv
import hashlib
import os
import re
import subprocess
import tempfile

root = Path.cwd()
project = root / "projects/shadowtracker"
here = Path(__file__).resolve().parent
builds = {"baseline": root / "scratch/shadowtracker-1615/before/.build/debug",
          "candidate": project / ".build/debug"}
work = root / "scratch/shadowtracker-performance-1615"
work.mkdir(exist_ok=True)
run = Path(tempfile.mkdtemp(dir=work))
print(run, flush=True)
for d in ["tmp", "home", "cache"]:
    (run / d).mkdir()
env = dict(PATH=os.environ["PATH"], HOME=str(run / "home"), CFFIXED_USER_HOME=str(run / "home"),
           TMPDIR=str(run / "tmp"), CLANG_MODULE_CACHE_PATH=str(run / "cache"), LC_ALL="C")

def digest(side):
    return hashlib.sha256((builds[side] / "libShadowTrackerCore.a").read_bytes()).hexdigest()

for side, library in builds.items():
    before = digest(side)
    subprocess.run(["swiftc", "-parse-as-library", "-I", library, "-L", library,
                    "-lShadowTrackerCore", here / "Bench.swift", "-o", run / side], check=True, env=env)
    assert before == digest(side), "Library changed while compiling"
    print(side, before, flush=True)

with (run / "stages.csv").open("x") as stages, (run / "process.csv").open("x") as processes:
    stage = csv.writer(stages, lineterminator="\n")
    process = csv.writer(processes, lineterminator="\n")
    stage.writerow(["accounts", "pair", "build", "iteration", "construct_ns", "refresh_ns", "reopen_ns"])
    process.writerow(["accounts", "pair", "build", "order", "iterations", "real_s", "user_s", "sys_s", "max_rss_bytes"])
    for n, repeats in [(12, 16), (48, 8)]:
        for pair in range(1, 7):
            order = list(builds) if pair % 2 else list(reversed(builds))
            for slot, side in enumerate(order, 1):
                data = run / f"{n}-{pair}-{side}"
                data.mkdir()
                args = [data, str(n), str(repeats)]
                subprocess.run([run / side, "seed", *args], check=True, env=env)
                result = subprocess.run(["/usr/bin/time", "-lp", run / side, "measure", *args],
                                        env=env, capture_output=True, text=True, check=True)
                (data / "time.txt").write_text(result.stderr)
                lines = result.stdout.splitlines()
                assert len(lines) == repeats
                for i, line in enumerate(lines, 1):
                    values = [int(v) for v in line.split(",")]
                    assert len(values) == 4 and values[0] == i and min(values) > 0
                    stage.writerow([n, pair, side, *values])
                times = [re.search(rf"^{k}\s+([\d.]+)", result.stderr, re.M)[1] for k in ("real", "user", "sys")]
                rss = re.search(r"^\s*(\d+)\s+maximum resident set size", result.stderr, re.M)[1]
                process.writerow([n, pair, side, slot, repeats, *times, rss])

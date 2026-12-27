"""Run from the workspace root with python3 -B run.py smoke or a frozen short SHA."""
import csv
import hashlib
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import time

from tagged import cutoff_margin, iso, make_seed, populate, verify

HERE = Path(__file__).resolve().parent
PREV = HERE.parent
WORK = Path.cwd() / "scratch/shadowtracker-performance-1615"
REPO = Path.cwd() / "projects/shadowtracker"
OLD = "3dea6f5"
R7 = "4c8e2c8"
R8 = "306b2da"
SHAPES = [(12, 16), (48, 8)]


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def git(*args):
    return subprocess.check_output(["git", "-C", REPO, *args], text=True).strip()


def retained(revision, depth):
    """Cross-check previous executables against their hashes and both recorded CSVs."""
    key = R8 if revision == OLD else revision
    label = "r7" if key == R7 else "r8"
    suffix = "full" if depth == 144 else ""
    source = Path((WORK / f"{key}-{depth}.log").read_text().splitlines()[0])
    for name in ["process.csv", "stages.csv"]:
        assert sha(source / name) == sha(PREV / label / suffix / name)
    if revision == OLD:
        path = source / "baseline"
        independent = Path((WORK / f"{R7}-{depth}.log").read_text().splitlines()[0])
        assert sha(path) == sha(independent / "baseline")
        assert "baseline 62134ea666152e98d222f9b199db6eede2d97d8ef40fbedd7c61fe3cbfb5991e" in (
            PREV / label / suffix / "run.log").read_text()
    else:
        path = source / "candidate"
        assert f"candidate {revision} {sha(path)}" in (PREV / label / "paired" / suffix / "run.log").read_text()
    return path


def setup(root, revision):
    env = dict(PATH=os.environ["PATH"], LC_ALL="C")
    for key, folder in [("HOME", "home"), ("TMPDIR", "tmp"), ("CLANG_MODULE_CACHE_PATH", "cache")]:
        (root / folder).mkdir()
        env[key] = str(root / folder)
    env["CFFIXED_USER_HOME"] = env["HOME"]
    identities = []
    runners = {}
    revisions = [OLD, R7, R8]
    if revision != "smoke":
        assert re.fullmatch("[0-9a-f]{7,40}", revision)
        assert git("rev-parse", "HEAD").startswith(revision)
        assert not git("status", "--porcelain", "--", "Sources", "Package.swift")
        revisions.append(revision)
        library = REPO / ".build/debug"
        digest = sha(library / "libShadowTrackerCore.a")
        identities.append(f"{revision} archive {digest}")
    for commit in revisions:
        for suffix in ["", ":Sources/ShadowTrackerCore", ":Package.swift"]:
            identities.append(f"{commit} {suffix or 'revision'} " + git("rev-parse", commit + suffix))
        for depth in [24, 144]:
            target = root / f"{commit}-{depth}"
            if commit in (OLD, R7, R8):
                path = retained(commit, depth)
                shutil.copy2(path, target)
                assert sha(path) == sha(target)
            else:
                bench = PREV / ("final/full" if depth == 144 else "") / "Bench.swift"
                subprocess.run(["swiftc", "-parse-as-library", "-I", library, "-L", library,
                                "-lShadowTrackerCore", bench, "-o", target], env=env, check=True)
                assert digest == sha(library / "libShadowTrackerCore.a")
            runners[commit, depth] = target
            identities.append(f"{commit} {depth} executable {sha(target)}")
    (root / "identity.log").write_text("\n".join(identities) + "\n")
    return runners, env


def seeds(root, runners, env):
    bucket = int(time.time()) // 1200 * 1200
    fixtures = {}
    with (root / "inputs.log").open("x") as record:
        for depth in [24, 144]:
            for count, _ in SHAPES:
                directory = root / f"seed-{depth}-{count}"
                directory.mkdir()
                subprocess.run([runners[OLD, depth], "seed", directory, str(count), "1"], check=True, env=env)
                seed = make_seed(directory / "store-1", count, depth, bucket)
                for name, data in seed.items():
                    print(depth, count, name, len(data), hashlib.sha256(data).hexdigest(), file=record)
                print(depth, count, "initial cutoff margin seconds", cutoff_margin(seed), file=record)
                fixtures[depth, count] = seed
    return fixtures


def smoke(root, runners, env, fixtures):
    for (revision, depth), binary in runners.items():
        for count, _ in SHAPES:
            store = root / f"test-{revision}-{depth}-{count}"
            store.mkdir()
            seed = fixtures[depth, count]
            populate(store / "store-1", seed)
            subprocess.run([binary, "measure", store, str(count), "1"], check=True, env=env, capture_output=True)
            verify(store / "store-1", seed, depth, count, revision)
            print(f"{revision} {depth} samples × {count} accounts passed, "
                  f"{cutoff_margin(seed)} s cutoff margin", flush=True)


def trial(root, runners, env, fixtures, baseline, candidate, depth, label):
    folder = root / label
    folder.mkdir(parents=True)
    commits = {"baseline": baseline, "candidate": candidate}
    with (folder / "run.log").open("x") as log, (folder / "stages.csv").open("x") as ss, (
            folder / "process.csv").open("x") as pp:
        print(iso(time.time()), "started", file=log)
        for side, rev in commits.items():
            print(side, rev, sha(runners[rev, depth]), file=log)
        stages, processes = csv.writer(ss, lineterminator="\n"), csv.writer(pp, lineterminator="\n")
        stages.writerow(["accounts", "pair", "build", "iteration", "construct_ns", "refresh_ns", "reopen_ns"])
        processes.writerow(["accounts", "pair", "build", "order", "iterations", "real_s", "user_s", "sys_s",
                            "max_rss_bytes"])
        for count, cycles in SHAPES:
            seed = fixtures[depth, count]
            cutoff_margin(seed)
            for pair in range(1, 7):
                sides = list(commits)
                for slot, side in enumerate(sides if pair % 2 else sides[::-1], 1):
                    run = folder / f"{count}-{pair}-{side}"
                    run.mkdir()
                    for i in range(1, cycles + 1):
                        populate(run / f"store-{i}", seed)
                    binary = runners[commits[side], depth]
                    result = subprocess.run(["/usr/bin/time", "-lp", binary, "measure", run, str(count), str(cycles)],
                                            env=env, capture_output=True, text=True, check=True)
                    (run / "time.txt").write_text(result.stderr)
                    lines = result.stdout.splitlines()
                    assert len(lines) == cycles
                    for i, line in enumerate(lines, 1):
                        values = [int(v) for v in line.split(",")]
                        assert len(values) == 4 and values[0] == i and min(values) > 0
                        stages.writerow([count, pair, side, *values])
                    times = [re.search(rf"^{k}\s+([\d.]+)", result.stderr, re.M)[1] for k in ("real", "user", "sys")]
                    rss = re.search(r"^\s*(\d+)\s+maximum resident set size", result.stderr, re.M)[1]
                    processes.writerow([count, pair, side, slot, cycles, *times, rss])
            print(count, "accounts, cutoff margin seconds after process", cutoff_margin(seed), file=log)
        print(iso(time.time()), "timed run complete", file=log)
    with (folder / "run.log").open("a") as log:
        subprocess.run(["python3", "-B", PREV / "final/check.py", folder, str(depth)], stdout=log, check=True)
        for count, cycles in SHAPES:
            for pair in range(1, 7):
                for side, rev in commits.items():
                    for i in range(1, cycles + 1):
                        store = folder / f"{count}-{pair}-{side}" / f"store-{i}"
                        verify(store, fixtures[depth, count], depth, count, rev)
        print("Validated matching inputs, identities, quota, tags and retained timestamps in 288 stores", file=log)
    print(label, (folder / "run.log").read_text(), flush=True)
    subprocess.run(["python3", "-B", PREV / "summary.py", folder], check=True)


if __name__ == "__main__":
    assert __debug__, "Assertions required"
    revision = sys.argv[1]
    work = Path(tempfile.mkdtemp(dir=WORK))
    print(work, flush=True)
    programs, env = setup(work, revision)
    inputs = seeds(work, programs, env)
    if revision == "smoke":
        smoke(work, programs, env, inputs)
    else:
        for control, folder in [(OLD, "original"), (R7, "paired"), (R8, "previous")]:
            for depth in [24, 144]:
                trial(work, programs, env, inputs, control, revision, depth, f"{folder}/{depth}")
        for i in range(1, 7):
            trial(work, programs, env, inputs, R7, revision, 24, f"repeat/{i}")

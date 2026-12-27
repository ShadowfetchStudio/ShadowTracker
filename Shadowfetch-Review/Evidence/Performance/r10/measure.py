"""From workspace root run python3 -B measure.py verify or supply the frozen revision."""
import hashlib
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import time

HERE = Path(__file__).resolve().parent
R9_DIR = HERE.parent / "r9"
sys.path.insert(0, str(R9_DIR))
from run import WORK, REPO, OLD, R7, SHAPES, git, seeds, sha, trial
from tagged import FILES, cutoff_margin, populate, verify
from identity import check, mark

R9 = "7e5526a"
GROUPS = [(OLD, "original"), (R7, "paired"), (R9, "previous")]
INITIAL = [f"{label}/{depth}" for _, label in GROUPS for depth in (24, 144)]
ADDITIONAL = [f"repeat/{rev}/{i}" for i in range(1, 7) for rev in (R7, R9)]


def prior():
    source = Path((WORK / f"{R9}-tagged.log").read_text().splitlines()[0]).resolve()
    assert source.parent == WORK
    for manifest in ["identity.log", "inputs.log"]:
        assert sha(source / manifest) == sha(R9_DIR / manifest)
    log = (source / "identity.log").read_text()
    for rev, group in GROUPS:
        for depth in [24, 144]:
            executable = source / f"{rev}-{depth}"
            assert f"{rev} {depth} executable {sha(executable)}" in log
            for name in ["stages.csv", "process.csv", "run.log"]:
                relative = Path(group) / str(depth) / name
                assert sha(source / relative) == sha(R9_DIR / relative)
            assert sha(executable) in (source / group / str(depth) / "run.log").read_text()
    return source


def make_inputs(root, source, runners, env):
    # Preserve the exact R9 files while there is ample time until the first expiry.
    remaining = 1170 - int(time.time()) % 1200
    if remaining <= 180:
        raise RuntimeError("Insufficient full-history margin. Start in the next 20-minute bucket.")
    old = source / "seed-144-48/store-1/history_48h.json"
    if time.time() - old.stat().st_mtime > 1200 or int(time.time()) // 1200 != int(old.stat().st_mtime) // 1200:
        return seeds(root, runners, env)
    manifest = (source / "inputs.log").read_text()
    inputs = {}
    with (root / "inputs.log").open("x") as output:
        for depth in [24, 144]:
            for n, _ in SHAPES:
                label = f"seed-{depth}-{n}"
                original = source / label / "store-1"
                seed = {name: (original / name).read_bytes() for name in FILES}
                for name, data in seed.items():
                    row = f"{depth} {n} {name} {len(data)} {hashlib.sha256(data).hexdigest()}"
                    assert row in manifest
                    print(row, file=output)
                directory = root / label
                directory.mkdir()
                populate(directory / "store-1", seed)
                verify(directory / "store-1", seed, depth, n, None)
                print(depth, n, "initial cutoff margin seconds", cutoff_margin(seed), file=output)
                inputs[depth, n] = seed
    return inputs


def tagged_inputs(root, source, runners, env):
    inputs = make_inputs(root, source, runners, env)
    with (root / "inputs.log").open("w") as log:
        for (depth, count), seed in inputs.items():
            mark(seed)
            directory = root / f"seed-{depth}-{count}" / "store-1"
            (directory / "history_48h.json").write_bytes(seed["history_48h.json"])
            for file, data in seed.items():
                assert (directory / file).read_bytes() == data
                print(depth, count, file, len(data), sha(directory / file), file=log)
            verify(directory, seed, depth, count, None)
            check(directory, count, True)
            print(depth, count, "initial cutoff margin seconds", cutoff_margin(seed), file=log)
    return inputs


def measured(root, programs, env, inputs, control, revision, depth, label):
    trial(root, programs, env, inputs, control, revision, depth, label)
    directory = root / label
    for count, cycles in SHAPES:
        for side in ["baseline", "candidate"]:
            for pair in range(1, 7):
                for index in range(1, cycles + 1):
                    check(directory / f"{count}-{pair}-{side}/store-{index}", count, side == "candidate")
    with (directory / "run.log").open("a") as log:
        print("Verified final identity marker on R10 and its absence on prior builds in 288 stores", file=log)


def setup(root, source, revision):
    assert re.fullmatch("[0-9a-f]{7,40}", revision) and git("rev-parse", "HEAD").startswith(revision)
    assert not git("status", "--porcelain", "--", "Sources", "Package.swift")
    env = dict(PATH=os.environ["PATH"], LC_ALL="C")
    for name, sub in [("HOME", "home"), ("TMPDIR", "tmp"), ("CLANG_MODULE_CACHE_PATH", "cache")]:
        (root / sub).mkdir()
        env[name] = str(root / sub)
    env["CFFIXED_USER_HOME"] = env["HOME"]
    library = REPO / ".build/debug"
    digest = sha(library / "libShadowTrackerCore.a")
    records = [f"{revision} archive {digest}"]
    runners = {}
    for commit in [OLD, R7, R9, revision]:
        for suffix in ["", ":Sources/ShadowTrackerCore", ":Package.swift"]:
            records.append(f"{commit} {suffix or 'revision'} " + git("rev-parse", commit + suffix))
        for depth in [24, 144]:
            binary = root / f"{commit}-{depth}"
            if commit == revision:
                harness = HERE.parent / ("final/full" if depth == 144 else "") / "Bench.swift"
                subprocess.run(["swiftc", "-parse-as-library", "-I", library, "-L", library,
                                "-lShadowTrackerCore", harness, "-o", binary], check=True, env=env)
                assert sha(library / "libShadowTrackerCore.a") == digest
            else:
                shutil.copy2(source / binary.name, binary)
                assert sha(source / binary.name) == sha(binary)
            runners[commit, depth] = binary
            records.append(f"{commit} {depth} executable {sha(binary)}")
    (root / "identity.log").write_text("\n".join(records) + "\n")
    return runners, env


if __name__ == "__main__":
    assert __debug__
    revision = sys.argv[1]
    previous = prior()
    if revision == "verify":
        print("Six retained executables, eighteen prior result files and both manifests match")
        sys.exit(0)
    work = Path(tempfile.mkdtemp(dir=WORK))
    print(work, flush=True)
    runners, env = setup(work, previous, revision)
    inputs = tagged_inputs(work, previous, runners, env)
    for control, label in GROUPS:
        for depth in (24, 144):
            measured(work, runners, env, inputs, control, revision, depth, f"{label}/{depth}")
    for i in range(1, 7):
        for control in ((R9, R7) if i % 2 else (R7, R9)):
            measured(work, runners, env, inputs, control, revision, 24, f"repeat/{control}/{i}")

"""Preserve the old-control mismatch, then continue the remaining comparisons unchanged."""
from pathlib import Path
import os
import sys

from board import WORK, FILES, SHAPES, OLD, R7, R10, sha, verify, trial, check, INITIAL, REPEATS

assert __debug__
root = Path(sys.argv[1]).resolve()
assert root.parent == WORK
manifest = (root / "identity.log").read_text()
revision = manifest.split()[0]
programs = {}
env = dict(PATH=os.environ["PATH"], LC_ALL="C", HOME=str(root / "home"), CFFIXED_USER_HOME=str(root / "home"),
           TMPDIR=str(root / "tmp"), CLANG_MODULE_CACHE_PATH=str(root / "cache"))
seeds = {}
for depth in [24, 144]:
    for rev in [OLD, R7, R10, revision]:
        binary = root / f"{rev}-{depth}"
        assert f"{rev} {depth} executable {sha(binary)}" in manifest
        programs[rev, depth] = binary
    for count, _ in SHAPES:
        folder = root / f"seed-{depth}-{count}/store-1"
        inputs = {name: (folder / name).read_bytes() for name in FILES}
        for name, data in inputs.items():
            assert f"{depth} {count} {name} {len(data)} {sha(folder/name)}" in (root / "inputs.log").read_text()
        verify(folder, inputs, depth, count, None)
        check(folder, count, True)
        seeds[depth, count] = inputs
if sys.argv[2:] == ["--recheck"]:
    schedule = [(R7, 144, "followup/144")]
else:
    assert len(sys.argv) == 2 and not (root / "interrupted").exists()
    (root / "original/144").rename(root / "interrupted")
    schedule = INITIAL[2:] + REPEATS + [INITIAL[1]]
for control, depth, label in schedule:
    trial(root, programs, env, seeds, control, revision, depth, label)
    directory = root / label
    for n, cycles in SHAPES:
        for side in ["baseline", "candidate"]:
            tagged = side == "candidate" or control == R10
            for pair in range(1, 7):
                for i in range(1, cycles + 1):
                    check(directory / f"{n}-{pair}-{side}/store-{i}", n, tagged)
    with (directory / "run.log").open("a") as log:
        print("Validated identity markers against each build's storage format in 288 stores", file=log)

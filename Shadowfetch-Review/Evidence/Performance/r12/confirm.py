"""Repeat one specified shape without changing any previous comparison."""
from pathlib import Path
import os
import traceback
import sys

from board import WORK, FILES, SHAPES, OLD, R7, R11, sha, verify, trial, check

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
    for rev in [OLD, R7, R11, revision]:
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
control, raw_depth = sys.argv[2:]
depth = int(raw_depth)
assert control in (OLD, R7, R11) and depth in (24, 144)
section = f"again-{control}/{depth}"
directory = root / section
try:
    trial(root, programs, env, seeds, control, revision, depth, section)
except AssertionError as exc:
    frame = traceback.extract_tb(exc.__traceback__)[-1]
    if control != OLD or Path(frame.filename).name != "tagged.py" or frame.lineno != 102:
        raise
    with (directory / "run.log").open("a") as log:
        print("FAILED tagged.py line 102 timestamp equality. See independent audit", file=log)
    print(section, "FAILED timestamp equality", flush=True)
    sys.exit(1)
for n, cycles in SHAPES:
    for side in ["baseline", "candidate"]:
        tagged = side == "candidate" or control == R11
        for pair in range(1, 7):
            for i in range(1, cycles + 1):
                check(directory / f"{n}-{pair}-{side}/store-{i}", n, tagged)
with (directory / "run.log").open("a") as log:
    print("Validated identity markers against each build's storage format in 288 stores", file=log)

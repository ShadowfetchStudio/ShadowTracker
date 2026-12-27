"""Untimed compatibility check of all retained controls on identical marked fixtures."""
from pathlib import Path
import os
import subprocess
import tempfile

from measure import WORK, GROUPS, SHAPES, prior, tagged_inputs
from tagged import cutoff_margin, populate, verify
from identity import check

assert __debug__
source = prior()
work = Path(tempfile.mkdtemp(dir=WORK))
env = dict(PATH=os.environ["PATH"], LC_ALL="C")
for name, sub in [("HOME", "home"), ("TMPDIR", "tmp"), ("CLANG_MODULE_CACHE_PATH", "cache")]:
    (work / sub).mkdir()
    env[name] = str(work / sub)
env["CFFIXED_USER_HOME"] = env["HOME"]
binaries = {(rev, depth): source / f"{rev}-{depth}" for rev, _ in GROUPS for depth in (24, 144)}
inputs = tagged_inputs(work, source, binaries, env)
for (revision, depth), binary in binaries.items():
    for n, _ in SHAPES:
        seed = inputs[depth, n]
        test = work / f"test-{revision}-{depth}-{n}"
        test.mkdir()
        populate(test / "store-1", seed)
        subprocess.run([binary, "measure", test, str(n), "1"], check=True, env=env, capture_output=True)
        verify(test / "store-1", seed, depth, n, revision)
        check(test / "store-1", n, False)
        print(f"{revision} {n} accounts, {depth} samples, identity marker discarded, "
              f"quota and source checks passed, {cutoff_margin(seed)} s cutoff margin")

"""Verify the initial input bytes and binaries, then repeat short-history pairs in new stores."""
import hashlib
import os
from pathlib import Path
import sys

from run import WORK, R7, R8, SHAPES, sha, trial
from tagged import FILES, verify

assert __debug__
root = Path(sys.argv[1]).resolve()
assert root.parent == WORK
identity = (root / "identity.log").read_text()
revision = identity.split()[0]
manifest = (root / "inputs.log").read_text()
programs = {}
for rev in [R7, R8, revision]:
    target = root / f"{rev}-24"
    assert f"{rev} 24 executable {sha(target)}" in identity
    programs[rev, 24] = target
env = dict(PATH=os.environ["PATH"], LC_ALL="C", HOME=str(root / "home"), CFFIXED_USER_HOME=str(root / "home"),
           TMPDIR=str(root / "tmp"), CLANG_MODULE_CACHE_PATH=str(root / "cache"))
fixtures = {}
for n, _ in SHAPES:
    directory = root / f"seed-24-{n}" / "store-1"
    seed = {f: (directory / f).read_bytes() for f in FILES}
    for name, data in seed.items():
        assert f"24 {n} {name} {len(data)} {hashlib.sha256(data).hexdigest()}" in manifest
    verify(directory, seed, 24, n, None)
    fixtures[24, n] = seed
for i in range(1, 4):
    order = [R7, R8] if i % 2 == 1 else [R8, R7]
    for rev in order:
        trial(root, programs, env, fixtures, rev, revision, 24, f"confirm/{rev}/{i}")

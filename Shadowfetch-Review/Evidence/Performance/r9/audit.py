"""Read-only audit of the retained synthetic scratch stores corresponding to these results."""
from pathlib import Path
import hashlib
import json
import sys
import subprocess

from tagged import FILES, verify
from run import HERE, WORK, SHAPES, sha

assert __debug__
root = Path(sys.argv[1]).resolve()
assert root.parent == WORK
for file in ["identity.log", "inputs.log"]:
    assert sha(root / file) == sha(HERE / file)
for line in (HERE / "identity.log").read_text().splitlines():
    if " executable " in line:
        revision, depth, _, expected = line.split()
        assert sha(root / f"{revision}-{depth}") == expected
seeds = {}
for line in (HERE / "inputs.log").read_text().splitlines():
    values = line.split()
    if values[2] not in FILES:
        continue
    depth, count, name, size, digest = values
    payload = (root / f"seed-{depth}-{count}" / "store-1" / name).read_bytes()
    assert hashlib.sha256(payload).hexdigest() == digest and len(payload) == int(size)
    seeds.setdefault((int(depth), int(count)), {})[name] = payload
for (depth, count), seed in seeds.items():
    verify(root / f"seed-{depth}-{count}" / "store-1", seed, depth, count, None)
print("All eight executable and sixteen seed-file hashes match")
trials = stores = profiles = 0
for file in sorted(HERE.rglob("stages.csv")):
    label = file.parent.relative_to(HERE)
    trial = root / label
    for name in ["run.log", "process.csv", "stages.csv"]:
        assert sha(file.parent / name) == sha(trial / name)
    log = (trial / "run.log").read_text().splitlines()
    depth = int(next(x for x in log if "initial depth " in x).split()[-1])
    result = subprocess.check_output(["python3", "-B", HERE.parent / "final/check.py", trial, str(depth)], text=True)
    assert result.strip() in log
    for count, cycles in SHAPES:
        seed = seeds[depth, count]
        for line in log[1:3]:
            side, revision, _ = line.split()
            for pair in range(1, 7):
                for i in range(1, cycles + 1):
                    verify(trial / f"{count}-{pair}-{side}/store-{i}", seed, depth, count, revision)
                    stores += 1
                    profiles += count
    trials += 1
    print(f"{label} {result.strip()}", flush=True)
assert (trials, stores, profiles) == (18, 5184, 124416)
print(f"Verified {trials} runs, {stores} stores, {profiles} account instances, including all output tags")

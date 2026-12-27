"""Exercise candidate reads of disposable copies of R12 and R13 outputs."""
from pathlib import Path
import json
import os
import shutil
import subprocess
import sys
import tempfile

from board import BASE, WORK, sha, check, FILES
from tagged import fingerprint

assert __debug__
root = Path(sys.argv[1]).resolve()
assert root.parent == WORK
scratch = Path(tempfile.mkdtemp(dir=WORK))
env = dict(PATH=os.environ["PATH"], LC_ALL="C")
for key in ["HOME", "TMPDIR", "CLANG_MODULE_CACHE_PATH"]:
    (scratch / key).mkdir()
    env[key] = str(scratch / key)
env["CFFIXED_USER_HOME"] = env["HOME"]
binary = scratch / "observation"
library = WORK / "0f08842-lib"
digest = (root / "identity.log").read_text().splitlines()[0].split()[-1]
assert sha(library / "libShadowTrackerCore.a") == digest
subprocess.run(["swiftc", "-parse-as-library", "-I", library, "-L", library, "-lShadowTrackerCore",
                BASE.parent / "r11/Observation.swift", "-o", binary], env=env, check=True)
assert sha(library / "libShadowTrackerCore.a") == digest
print("Observation runner", sha(binary), flush=True)
prior = Path((WORK / "1f4a040-tagged.log").read_text().splitlines()[0]).resolve()
assert prior.parent == WORK
for depth in (24, 144):
    for side in ["baseline", "candidate"]:
        source = root / f"previous/{depth}/48-1-{side}/store-1"
        originals = {name: sha(source / name) for name in FILES}
        profiles = json.loads((source / "accounts.json").read_bytes())
        history = json.loads((source / "history_48h.json").read_bytes())
        first = profiles[0]["id"]
        assert len(profiles) == len(history) == 48
        assert all(p["accountIdentifier"] == f"fixture{i}@example.invalid"
                   and p["authSource"]["customDirectory"]["path"].startswith((str(prior) + "/seed-", str(root) + "/seed-"))
                   for i, p in enumerate(profiles))
        for offset in [-0.125, 0, 0.125]:
            folder = scratch / f"{depth}-{side}-{offset}"
            folder.mkdir()
            for name in FILES:
                shutil.copyfile(source / name, folder / name)
            print("c5bc2be" if side == "baseline" else "0f08842", end=" ", flush=True)
            subprocess.run([binary, folder, str(min(depth + 1, 144)), str(offset)], env=env, check=True)
            assert all(sha(source / name) == digest for name, digest in originals.items())
            assert sha(folder / "accounts.json") == originals["accounts.json"]
            check(folder, 48, True)
            saved = json.loads((folder / "history_48h.json").read_bytes())
            readings = json.loads((folder / "snapshot_cache.json").read_bytes())["readings"]
            rows = {row["accountID"]: row for row in readings}
            assert len(saved) == len(rows) == len(readings) == 48
            for profile in profiles:
                uid = profile["id"]
                last = saved[uid][-1]
                expected = 91 if uid == first and offset > 0 else 42
                assert rows[uid]["windows"][0]["usedPercent"] == last["primaryUsedPercent"] == expected
                assert rows[uid]["sourceFingerprint"] == last["seriesSource"] == fingerprint(profile["authSource"])
                assert rows[uid].get("observationFraction") == last.get("observationFraction")
                assert rows[uid]["fetchedAt"] == last["timestamp"]
                if uid != first or offset <= 0:
                    assert saved[uid] == history[uid]
print("12 scenarios passed with 576 account instances, precise chronology and expected ownership markers")

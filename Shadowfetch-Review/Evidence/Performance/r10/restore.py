"""Check mixed history restoration on copies of the 48-profile outputs only."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

from measure import HERE, WORK, REPO, sha
from tagged import FILES, fingerprint
from identity import check

assert __debug__
root = Path(sys.argv[1]).resolve()
assert root.parent == WORK
manifest = (root / "identity.log").read_text()
archive = root / "retained-lib"
if not archive.is_dir():
    archive = REPO / ".build/debug"
assert f"archive {sha(archive / 'libShadowTrackerCore.a')}" in manifest
scratch = Path(tempfile.mkdtemp(dir=WORK))
env = dict(PATH=os.environ["PATH"], LC_ALL="C")
for key in ["HOME", "TMPDIR", "CLANG_MODULE_CACHE_PATH"]:
    (scratch / key).mkdir()
    env[key] = str(scratch / key)
env["CFFIXED_USER_HOME"] = env["HOME"]
binary = scratch / "restore"
subprocess.run(["swiftc", "-parse-as-library", "-I", archive, "-L", archive, "-lShadowTrackerCore",
                HERE / "Restore.swift", "-o", binary], env=env, check=True)
assert f"archive {sha(archive / 'libShadowTrackerCore.a')}" in manifest
print("Restoration runner", sha(binary), flush=True)
for depth in (24, 144):
    base = root / f"previous/{depth}/48-1-candidate/store-1"
    profiles = json.loads((base / "accounts.json").read_bytes())
    assert len(profiles) == 48
    assert all(p["accountIdentifier"] == f"fixture{i}@example.invalid"
               and p["authSource"]["customDirectory"]["path"].startswith(str(WORK) + "/tmp")
               for i, p in enumerate(profiles))
    original = {name: sha(base / name) for name in FILES}
    first, second = [p["id"] for p in profiles[:2]]
    for scenario in ("Round7", "Round9", "wrongIdentity", "wrongFolder"):
        directory = scratch / f"{depth}-{scenario}"
        directory.mkdir()
        for file in FILES:
            shutil.copyfile(base / file, directory / file)
        history = json.loads((directory / "history_48h.json").read_bytes())
        if scenario.startswith("Round"):
            group = "paired" if scenario == "Round7" else "previous"
            prior = root / f"{group}/{depth}/48-1-baseline/store-1/history_48h.json"
            history[first] = json.loads(prior.read_bytes())[first]
            assert "seriesIdentity" not in history[first][-1]
            assert ("seriesSource" in history[first][-1]) == (scenario == "Round9")
        else:
            key = "seriesIdentity" if scenario == "wrongIdentity" else "seriesSource"
            assert history[first][-1][key] != history[second][-1][key]
            history[first][-1][key] = history[second][-1][key]
        for item in history[first]:
            item["primaryUsedPercent"] = 11
        (directory / "history_48h.json").write_bytes(json.dumps(history).encode())
        print(scenario, end=" ", flush=True)
        subprocess.run([binary, directory, str(min(depth + 1, 144))], env=env, check=True)
        assert all(sha(base / file) == value for file, value in original.items())
        assert sha(directory / "accounts.json") == original["accounts.json"]
        check(directory, 48, True)
        saved = json.loads((directory / "history_48h.json").read_bytes())
        cache = json.loads((directory / "snapshot_cache.json").read_bytes())["readings"]
        rows = {row["accountID"]: row for row in cache}
        assert len(saved) == len(rows) == len(cache) == 48
        assert [s["primaryUsedPercent"] for s in saved[first]] == [91]
        assert saved[first][-1]["observationFraction"] == 0.875
        for profile in profiles:
            uid = profile["id"]
            last = saved[uid][-1]
            assert rows[uid]["sourceFingerprint"] == last["seriesSource"] == fingerprint(profile["authSource"])
            assert rows[uid].get("observationFraction") == last.get("observationFraction")
            assert rows[uid]["fetchedAt"] == last["timestamp"]
            if uid != first:
                assert saved[uid] == history[uid]
print("All 8 recovery cases passed. Checked 384 profile instances and all output tags.")

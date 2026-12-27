"""Run against copies of synthetic timed outputs only. Pass the tagged scratch root."""
from pathlib import Path
import json
import os
import shutil
import subprocess
import sys
import tempfile

from run import WORK, HERE, REPO, OLD, R7, R8, sha
from tagged import FILES, fingerprint

root = Path(sys.argv[1]).resolve()
assert root.parent == WORK and (root / "inputs.log").is_file()
archive = REPO / ".build/debug"
log = (root / "identity.log").read_text()
assert f"archive {sha(archive / 'libShadowTrackerCore.a')}" in log
scratch = Path(tempfile.mkdtemp(dir=WORK))
env = dict(PATH=os.environ["PATH"], LC_ALL="C")
for key in ["HOME", "TMPDIR", "CLANG_MODULE_CACHE_PATH"]:
    (scratch / key).mkdir()
    env[key] = str(scratch / key)
env["CFFIXED_USER_HOME"] = env["HOME"]
binary = scratch / "restore"
subprocess.run(["swiftc", "-parse-as-library", "-I", archive, "-L", archive, "-lShadowTrackerCore",
                HERE / "Restore.swift", "-o", binary], env=env, check=True)
assert f"archive {sha(archive / 'libShadowTrackerCore.a')}" in log
print("Restoration runner", sha(binary), flush=True)
for depth in (24, 144):
    for revision, label, side in [(OLD, "original", "baseline"), (R7, "paired", "baseline"),
                                  (R8, "previous", "baseline"), ("candidate", "paired", "candidate")]:
        source = root / label / str(depth) / f"48-1-{side}" / "store-1"
        for scenario in (["legacy"] if revision in (OLD, R7) else ["redirect", "sibling"]):
            files = {name: sha(source / name) for name in FILES}
            folder = scratch / f"{revision}-{depth}-{scenario}"
            folder.mkdir()
            for name in FILES:
                shutil.copyfile(source / name, folder / name)
            profiles = json.loads((folder / "accounts.json").read_bytes())
            assert len(profiles) == 48
            assert all(p["accountIdentifier"] == f"fixture{i}@example.invalid"
                       and p["authSource"]["customDirectory"]["path"].startswith(str(root) + "/seed-")
                       for i, p in enumerate(profiles))
            print(revision, end=" ", flush=True)
            subprocess.run([binary, folder, scenario, str(min(depth + 1, 144))], check=True, env=env)
            assert all(sha(source / name) == value for name, value in files.items())
            updated = json.loads((folder / "accounts.json").read_bytes())
            readings = json.loads((folder / "snapshot_cache.json").read_bytes())["readings"]
            by_id = {r["accountID"]: r for r in readings}
            history = json.loads((folder / "history_48h.json").read_bytes())
            assert len(updated) == len(readings) == len(history) == 48
            assert updated[1:] == profiles[1:]
            for i, profile in enumerate(updated):
                uid = profile["id"]
                if scenario == "redirect" and i == 0:
                    assert profile["authSource"] == {"customDirectory": {"path": str(folder / "new")}}
                else:
                    assert profile == profiles[i]
                expected = 61 if i == 0 else 73 if i == 1 and scenario == "sibling" else 42
                assert by_id[uid]["windows"][0]["usedPercent"] == expected
                assert history[uid][-1]["primaryUsedPercent"] == expected
                tag = None if i and scenario == "legacy" else fingerprint(profile["authSource"])
                assert by_id[uid].get("sourceFingerprint") == history[uid][-1].get("seriesSource") == tag
print("12 scenarios passed. Readings and bindings verified on disk, original specimens unchanged.")

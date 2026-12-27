"""Check the exact local build, the changed core inputs and the frozen copy."""
import hashlib
from pathlib import Path
import subprocess

from board import BASE, PRIOR, REPO, WORK, FILES, SHAPES, retained, verify, check
import json
from run import git
from tagged import timestamp

assert __debug__
revision = "86c73a2"
def digest(b):
    return hashlib.sha256(b).hexdigest()

assert git("rev-parse", "HEAD").startswith(revision)
assert not git("status", "--porcelain", "--", "Sources", "Package.swift")
print("Frozen revision", git("rev-parse", "HEAD"))
print("Core tree", git("rev-parse", revision + ":Sources/ShadowTrackerCore"))
files = ["Sources/ShadowTrackerCore/" + name for name in
         ["Engine/UsageMonitorEngine.swift", "Models/UsageSnapshot.swift", "Storage/UsageHistoryStore.swift"]]
assert git("diff", "--name-only", "0f08842", revision, "--", "Sources/ShadowTrackerCore").splitlines() == files
for file in files:
    blob = git("hash-object", file)
    assert blob == git("rev-parse", revision + ":" + file)
    print("Changed core input", file, blob)
lib = REPO / ".build/debug/libShadowTrackerCore.a"
obj = REPO / ".build/debug/ShadowTrackerCore.o"
copy = WORK / "86c73a2-lib/libShadowTrackerCore.a"
assert lib.read_bytes() == copy.read_bytes()
assert digest(lib.read_bytes()) in (BASE / "identity.log").read_text().splitlines()[0]
assert lib.stat().st_mtime >= obj.stat().st_mtime > max((REPO / f).stat().st_mtime for f in files)
print("Engine, sample, store, object, archive mtime ns", *[f.stat().st_mtime_ns for f in [*(REPO / f for f in files), obj, lib]])
print("Live and preserved debug library SHA-256", digest(copy.read_bytes()))
payload = subprocess.check_output(["ar", "-p", copy, "ShadowTrackerCore.o"])
assert obj.read_bytes() == payload
print("Archive member matches debug object SHA-256", digest(payload))
assert all("windowUsage" in (REPO / f).read_text() for f in files)
assert b"windowUsage" in payload
assert b"windowUsage" not in (WORK / "0f08842-lib/libShadowTrackerCore.a").read_bytes()
print("windowUsage present in all three changed files and R14 object, absent in R13 archive")
source = retained()
root = Path((WORK / "86c73a2-tagged.log").read_text().splitlines()[0]).resolve()
assert root.parent == WORK
for depth in [24, 144]:
    for n, _ in SHAPES:
        stores = [r / f"seed-{depth}-{n}/store-1" for r in (source, root)]
        old, new = [{file: (store / file).read_bytes() for file in FILES} for store in stores]
        for store, seed in zip(stores, (old, new)):
            verify(store, seed, depth, n, None)
            check(store, n, True)
        assert old["settings.json"] == new["settings.json"]
        for file in FILES[1:]:
            left, right = [json.loads(obj[file]) for obj in (old, new)]
            if file == "accounts.json":
                for profile in left + right:
                    del profile["authSource"]
            elif file == "snapshot_cache.json":
                print("Cross-round snapshot array order identical", depth, n,
                      [r["accountID"] for r in left] == [r["accountID"] for r in right])
                for record in (left, right):
                    record.sort(key=lambda row: row["accountID"])
                for before, after in zip(left, right):
                    assert timestamp(after["fetchedAt"]) - timestamp(before["fetchedAt"]) == 1200
                    for a, b in zip(before["windows"], after["windows"]):
                        assert timestamp(b["resetsAt"]) - timestamp(a["resetsAt"]) == 1200
                for row in left + right:
                    del row["fetchedAt"], row["sourceFingerprint"]
                    for window in row["windows"]:
                        del window["resetsAt"]
            else:
                for key in left:
                    for before, after in zip(left[key], right[key]):
                        assert timestamp(after["timestamp"]) - timestamp(before["timestamp"]) == 1200
                for record in (left, right):
                    for series in record.values():
                        del series[-1]["seriesSource"]
                        for point in series:
                            del point["timestamp"]
            assert left == right, file
        print("Matched R13 shape, settings, identities and usage", depth, n)
print("Fresh 20-minute bucket, new timestamps, source paths and markers. One identical seed per shape across R14 trials")

"""Check the exact local build, the changed core inputs and the frozen copy."""
import hashlib
from pathlib import Path
import subprocess

from board import BASE, PRIOR, REPO, WORK, FILES, SHAPES, retained, verify, check
from run import git

assert __debug__
revision = "8cf78de"
def digest(b):
    return hashlib.sha256(b).hexdigest()

assert git("rev-parse", "HEAD").startswith(revision)
assert not git("status", "--porcelain", "--", "Sources", "Package.swift")
print("Frozen revision", git("rev-parse", "HEAD"))
print("Core tree", git("rev-parse", revision + ":Sources/ShadowTrackerCore"))
files = ["Sources/ShadowTrackerCore/" + name for name in
         ["Engine/UsageMonitorEngine.swift", "Models/UsageSnapshot.swift", "Storage/UsageHistoryStore.swift"]]
assert git("diff", "--name-only", "86c73a2", revision, "--", "Sources/ShadowTrackerCore").splitlines() == files
for file in files:
    blob = git("hash-object", file)
    assert blob == git("rev-parse", revision + ":" + file)
    print("Changed core input", file, blob)
lib = REPO / ".build/debug/libShadowTrackerCore.a"
obj = REPO / ".build/debug/ShadowTrackerCore.o"
copy = WORK / "8cf78de-lib/libShadowTrackerCore.a"
assert lib.read_bytes() == copy.read_bytes()
assert digest(lib.read_bytes()) in (BASE / "identity.log").read_text().splitlines()[0]
assert lib.stat().st_mtime >= obj.stat().st_mtime > max((REPO / f).stat().st_mtime for f in files)
print("Engine, sample, store, object, archive mtime ns", *[f.stat().st_mtime_ns for f in [*(REPO / f for f in files), obj, lib]])
print("Live and preserved debug library SHA-256", digest(copy.read_bytes()))
payload = subprocess.check_output(["ar", "-p", copy, "ShadowTrackerCore.o"])
assert obj.read_bytes() == payload
print("Archive member matches debug object SHA-256", digest(payload))
assert all("windowResets" in (REPO / f).read_text() for f in files)
assert b"windowResets" in payload
assert b"windowResets" not in (WORK / "86c73a2-lib/libShadowTrackerCore.a").read_bytes()
print("windowResets present in all three changed files and R15 object, absent in R14 archive")
source = retained()
root = Path((WORK / "8cf78de-tagged.log").read_text().splitlines()[0]).resolve()
assert root.parent == WORK
for depth in [24, 144]:
    for n, _ in SHAPES:
        stores = [r / f"seed-{depth}-{n}/store-1" for r in (source, root)]
        old, new = [{file: (store / file).read_bytes() for file in FILES} for store in stores]
        for store, seed in zip(stores, (old, new)):
            verify(store, seed, depth, n, None)
            check(store, n, True)
        assert old == new
        print("Matched all four R14 seed files byte-for-byte", depth, n)
assert [s for s in (BASE / "inputs.log").read_text().splitlines() if "margin" not in s] == [
    s for s in (PRIOR / "inputs.log").read_text().splitlines() if "margin" not in s]
print("All sixteen R14 and R15 input filenames, sizes, SHA-256 values and contents match")

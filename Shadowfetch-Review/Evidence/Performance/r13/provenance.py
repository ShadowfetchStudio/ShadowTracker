"""Check the exact local build, the changed core inputs and the frozen copy."""
import hashlib
from pathlib import Path
import subprocess

from board import BASE, PRIOR, REPO, WORK
from run import git

assert __debug__
revision = "0f08842"
def digest(b):
    return hashlib.sha256(b).hexdigest()

assert git("rev-parse", "HEAD").startswith(revision)
assert not git("status", "--porcelain", "--", "Sources", "Package.swift")
print("Frozen revision", git("rev-parse", "HEAD"))
print("Core tree", git("rev-parse", revision + ":Sources/ShadowTrackerCore"))
files = ["Sources/ShadowTrackerCore/Engine/UsageMonitorEngine.swift", "Sources/ShadowTrackerCore/Providers/ClaudeProbe.swift"]
assert git("diff", "--name-only", "c5bc2be", revision, "--", "Sources/ShadowTrackerCore").splitlines() == files
for file in files:
    blob = git("hash-object", file)
    assert blob == git("rev-parse", revision + ":" + file)
    print("Changed core input", file, blob)
lib = REPO / ".build/debug/libShadowTrackerCore.a"
obj = REPO / ".build/debug/ShadowTrackerCore.o"
copy = WORK / "0f08842-lib/libShadowTrackerCore.a"
assert lib.read_bytes() == copy.read_bytes()
assert digest(lib.read_bytes()) in (BASE / "identity.log").read_text().splitlines()[0]
assert lib.stat().st_mtime >= obj.stat().st_mtime > max((REPO / f).stat().st_mtime for f in files)
print("Engine, provider, object, archive mtime ns", *[f.stat().st_mtime_ns for f in [REPO / files[0], REPO / files[1], obj, lib]])
print("Live and preserved debug library SHA-256", digest(copy.read_bytes()))
payload = subprocess.check_output(["ar", "-p", copy, "ShadowTrackerCore.o"])
assert obj.read_bytes() == payload
print("Archive member matches debug object SHA-256", digest(payload))
for file, marker in zip(files, ["Usage readings disagree. Refresh to check again.", "Check the Claude Code helper and folder."]):
    assert marker.encode() in payload and marker in (REPO / file).read_text()
    assert marker.encode() not in (WORK / "c5bc2be-lib/libShadowTrackerCore.a").read_bytes()
    print("Present only in the newer of the two debug libraries", marker)
inputs = [r for r in (BASE / "inputs.log").read_text().splitlines() if "margin" not in r]
assert len(inputs) == 16
assert inputs == [r for r in (PRIOR / "inputs.log").read_text().splitlines() if "margin" not in r]
print("All sixteen tagged input hashes and byte counts equal R12")

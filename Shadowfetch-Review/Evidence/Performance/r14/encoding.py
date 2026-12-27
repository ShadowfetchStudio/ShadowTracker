"""Compare the same encoder call across the two preserved debug libraries."""
import csv
import json
import os
from pathlib import Path
from statistics import median
import subprocess
import sys
import tempfile
from board import BASE, WORK, R13, sha

R14 = "86c73a2"
BUILDS = [R13, R14]
SHAPES = [(12, 24), (48, 24), (12, 144), (48, 144)]
ITERATIONS = 12


def capture(root, output_file):
    assert output_file.parent == WORK
    assert root.parent == WORK
    scratch = Path(tempfile.mkdtemp(dir=WORK))
    env = dict(PATH=os.environ["PATH"], LC_ALL="C")
    for key in ["HOME", "TMPDIR", "CLANG_MODULE_CACHE_PATH"]:
        (scratch / key).mkdir()
        env[key] = str(scratch / key)
    env["CFFIXED_USER_HOME"] = env["HOME"]
    binaries = {}
    manifest = (BASE / "identity.log").read_text()
    input_manifest = (root / "inputs.log").read_text()
    archived = Path((WORK / f"{R14}-tagged.log").read_text().splitlines()[0]).resolve()
    if root == archived:
        assert input_manifest == (BASE / "inputs.log").read_text()
    for rev in BUILDS:
        library = WORK / f"{rev}-lib"
        digest = sha(library / "libShadowTrackerCore.a")
        assert f"{rev} archive {digest}" in manifest
        binary = scratch / rev
        subprocess.run(["swiftc", "-parse-as-library", "-I", library, "-L", library,
                        "-lShadowTrackerCore", BASE / "Encoding.swift", "-o", binary],
                       env=env, check=True)
        assert sha(library / "libShadowTrackerCore.a") == digest
        print(rev, "archive", digest, "executable", sha(binary), flush=True)
        binaries[rev] = binary
    with output_file.open("x") as out:
        writer = csv.writer(out, lineterminator="\n")
        writer.writerow(["accounts", "depth", "pair", "order", "build", "iteration", "encode_ns", "bytes"])
        for n, depth in SHAPES:
            file = root / f"seed-{depth}-{n}/store-1/history_48h.json"
            expected = json.loads(file.read_bytes())
            digest = sha(file)
            assert f"{depth} {n} history_48h.json {file.stat().st_size} {digest}" in input_manifest
            assert len(expected) == n and all(len(series) == depth for series in expected.values())
            for pair in range(1, 7):
                for order, rev in enumerate(BUILDS if pair % 2 else BUILDS[::-1], 1):
                    output = scratch / f"{n}-{depth}-{pair}-{rev}.json"
                    assert sha(file) == digest
                    result = subprocess.check_output([binaries[rev], file, output, str(ITERATIONS)], env=env, text=True)
                    times = [int(t) for t in result.splitlines()]
                    assert len(times) == ITERATIONS and min(times) > 0
                    assert json.loads(output.read_bytes()) == expected
                    for iteration, elapsed in enumerate(times, 1):
                        writer.writerow([n, depth, pair, order, rev, iteration, elapsed, output.stat().st_size])
            print(n, depth, "all twelve output documents matched every input field", flush=True)
    # Untimed forward and backward compatibility across all optional coding keys.
    original = json.loads((root / "seed-24-12/store-1/history_48h.json").read_bytes())
    older, newest = next(iter(original.values()))[-2:]
    older["recoveryOwner"] = {"provider": "codex", "identifier": "fixture0@example.invalid",
                              "selector": "synthetic", "sourceFingerprint": newest["seriesSource"]}
    newest["observationFraction"] = 0.125
    newest["windowUsage"] = {"session": 30, "week": 18.5}
    test = scratch / "optional.json"
    test.write_text(json.dumps(original))
    for rev in (R14, R13):
        output = scratch / f"optional-{rev}.json"
        subprocess.run([binaries[rev], test, output, "0"], env=env, check=True)
        if rev == R13:
            del newest["windowUsage"]
        assert json.loads(output.read_bytes()) == original
        test = output
        print(rev, "untimed optional field compatibility passed")


def report(output_file):
    with output_file.open() as f:
        rows = list(csv.DictReader(f))
    assert len(rows) == len(SHAPES) * 6 * 2 * ITERATIONS
    for n, depth in SHAPES:
        shape = [r for r in rows if int(r["accounts"]) == n and int(r["depth"]) == depth]
        assert len(set(r["bytes"] for r in shape)) == 1
        medians = []
        values = {rev: [] for rev in BUILDS}
        for pair in range(1, 7):
            current = []
            for rev in BUILDS:
                matched = [r for r in shape if int(r["pair"]) == pair and r["build"] == rev]
                assert [int(r["iteration"]) for r in matched] == list(range(1, ITERATIONS + 1))
                assert all(int(r["order"]) == (BUILDS if pair % 2 else BUILDS[::-1]).index(rev) + 1 for r in matched)
                samples = [int(r["encode_ns"]) for r in matched]
                assert min(samples) > 0
                current.append(median(samples))
                values[rev].extend(samples)
            medians.append(current)
        old, new = [median(values[rev]) / 1e6 for rev in BUILDS]
        print(f"| {n} | {depth} | {shape[0]['bytes']} | {old:.3f} | {new:.3f} | "
              f"{(new/old-1)*100:+.2f}% | {sum(b<a for a,b in medians)}/6 |")


if __name__ == "__main__":
    assert __debug__
    assert len(sys.argv) in (1, 3)
    path = BASE / "encoding.csv"
    if len(sys.argv) == 3:
        path = Path(sys.argv[2]).resolve()
        capture(Path(sys.argv[1]).resolve(), path)
    report(path)

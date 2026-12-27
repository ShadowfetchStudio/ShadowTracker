"""Fresh tagged R11 inputs with retained executables and the measured R9/R10 workflow."""
from pathlib import Path
import shutil
import sys
import tempfile
import time

BASE = Path(__file__).resolve().parent
PRIOR = BASE.parent / "r10"
sys.path.insert(0, str(PRIOR))
from measure import WORK, SHAPES, OLD, R7, R9, sha, setup, tagged_inputs, trial
from tagged import FILES, verify
from identity import check

R10 = "0579243"
CONTROLS = [(OLD, "original"), (R7, "paired"), (R10, "previous")]
INITIAL = [(rev, depth, f"{label}/{depth}") for rev, label in CONTROLS for depth in (24, 144)]
REPEATS = [(rev, 24, f"repeat/{rev}/{i}") for i in range(1, 7)
           for rev in ((R10, R7) if i % 2 else (R7, R10))]


def retained():
    root = Path((WORK / f"{R10}-tagged.log").read_text().splitlines()[0]).resolve()
    assert root.parent == WORK
    identities = (PRIOR / "identity.log").read_text()
    assert identities == (root / "identity.log").read_text()
    for rev, label in CONTROLS:
        for depth in [24, 144]:
            digest = sha(root / f"{rev}-{depth}")
            assert f"{rev} {depth} executable {digest}" in identities
            folder = Path(label) / str(depth)
            for name in ["run.log", "stages.csv", "process.csv"]:
                assert sha(root / folder / name) == sha(PRIOR / folder / name)
            assert digest in (root / folder / "run.log").read_text()
    return root


def run(revision):
    source = retained()
    if revision == "verify":
        print("Verified six retained executables and all eighteen source logs and timing files")
        return
    work = Path(tempfile.mkdtemp(dir=WORK))
    print(work, flush=True)
    # Use the existing build routine verbatim. The extra retained R9 executable
    # is unused. Record the timed controls only in the final identity manifest.
    programs, env = setup(work, source, revision)
    for depth in [24, 144]:
        target = work / f"{R10}-{depth}"
        shutil.copy2(source / target.name, target)
        assert sha(target) == sha(source / target.name)
        programs[R10, depth] = target
    manifest = work / "identity.log"
    lines = [x for x in manifest.read_text().splitlines() if not x.startswith(R9 + " ")]
    lines += [x for x in (source / "identity.log").read_text().splitlines() if x.startswith(R10 + " ")]
    manifest.write_text("\n".join(lines) + "\n")
    # The old fixture must have aged into a different 20-minute bucket so
    # tagged_inputs creates all four stores anew with full age margin.
    previous = source / "seed-144-48/store-1/history_48h.json"
    assert int(time.time()) // 1200 != int(previous.stat().st_mtime) // 1200
    seeds = tagged_inputs(work, source, programs, env)
    for seed in seeds.values():
        assert str(work).encode() in seed["accounts.json"].replace(b"\\/", b"/")
    for control, depth, section in INITIAL + REPEATS:
        trial(work, programs, env, seeds, control, revision, depth, section)
        directory = work / section
        for n, cycles in SHAPES:
            for side in ["baseline", "candidate"]:
                tagged = side == "candidate" or control == R10
                for pair in range(1, 7):
                    for i in range(1, cycles + 1):
                        check(directory / f"{n}-{pair}-{side}/store-{i}", n, tagged)
        with (directory / "run.log").open("a") as log:
            print("Validated identity markers against each build's storage format in 288 stores", file=log)


if __name__ == "__main__":
    assert __debug__
    run(sys.argv[1])

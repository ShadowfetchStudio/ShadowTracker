"""Validate process/stage alignment and independently read every resulting scratch store."""
import csv
import json
from pathlib import Path
import sys

folder = Path(sys.argv[1])
depth = int(sys.argv[2])
assert depth in (24, 144)
with (folder / "stages.csv").open() as f:
    stages = list(csv.DictReader(f))
with (folder / "process.csv").open() as f:
    processes = list(csv.DictReader(f))

cycles = 0
profiles = 0
for row in processes:
    expected = int(row["accounts"])
    stores = folder / f"{expected}-{row['pair']}-{row['build']}"
    group = [s for s in stages if all(s[k] == row[k] for k in ("accounts", "pair", "build"))]
    assert len(group) == int(row["iterations"])
    elapsed = sum(int(s[k]) for s in group for k in ("construct_ns", "refresh_ns", "reopen_ns"))
    assert elapsed * 1e-9 < float(row["real_s"]) + 0.011, "Stages exceed process wall time"
    for s in group:
        store = stores / f"store-{s['iteration']}"
        accounts = json.loads((store / "accounts.json").read_text())
        history = json.loads((store / "history_48h.json").read_text())
        cache = json.loads((store / "snapshot_cache.json").read_text())
        if isinstance(cache, dict):
            cache = cache["readings"]
        assert len(accounts) == len(history) == len(cache) == expected
        assert {a["id"] for a in accounts} == set(history) == {x["accountID"] for x in cache}
        assert all(len(series) == min(144, depth + 1) and series[-1]["primaryUsedPercent"] == 42
                   for series in history.values())
        assert all(x["windows"][0]["usedPercent"] == 42 and x["sourceLabel"] == "Fixture" for x in cache)
        cycles += 1
        profiles += len(accounts)
assert cycles == 288 and profiles == 6912
print(f"Validated {cycles} stores with {profiles} accounts, initial depth {depth}")

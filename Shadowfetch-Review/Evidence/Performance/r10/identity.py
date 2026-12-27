"""Add the account identity marker outside the timed workload and check post-refresh semantics."""
import base64
import hashlib
import json


def identity(profile):
    binding = profile["provider"].encode() + b"\x00" + profile["accountIdentifier"].lower().encode()
    return base64.b64encode(hashlib.sha256(binding).digest()).decode()


def mark(seed):
    profiles = json.loads(seed["accounts.json"])
    history = json.loads(seed["history_48h.json"])
    for profile in profiles:
        history[profile["id"]][-1]["seriesIdentity"] = identity(profile)
    seed["history_48h.json"] = json.dumps(history, sort_keys=True, separators=(",", ":")).replace("/", r"\/").encode()


def check(folder, count, tagged):
    profiles = json.loads((folder / "accounts.json").read_bytes())
    history = json.loads((folder / "history_48h.json").read_bytes())
    assert len(profiles) == len(history) == count
    for index, profile in enumerate(profiles):
        assert profile["provider"] == "codex"
        assert profile["accountIdentifier"] == f"fixture{index}@example.invalid"
        series = history[profile["id"]]
        assert all("seriesIdentity" not in s for s in series[:-1])
        if tagged:
            expected = hashlib.sha256(f"codex\0fixture{index}@example.invalid".encode()).digest()
            assert base64.b64decode(series[-1]["seriesIdentity"], validate=True) == expected
        else:
            assert "seriesIdentity" not in series[-1]

#!/bin/bash
# Run from the project root after swift test. Keep evidence inputs separate
# from every profile, launch and intermediate file created by this run.
set -euo pipefail
src="$(cd "$(dirname "$0")" && pwd)"
repo="$(cd "$src/../../.." && pwd)"
base="$repo/../../scratch/shadowtracker-1615"
mkdir -p "$base"
work="$(mktemp -d "$base/engine13.XXXXXXXX")"
mkdir -p "$work/tmp" "$work/scratch/shadowtracker-1615/cx-r12.replay/"{reset,repeat,billing}
cd "$repo"
test -s .build/debug/libShadowTrackerCore.a
shasum -a 256 .build/debug/libShadowTrackerCore.a Shadowfetch-Review/Evidence/V2/*.{swift,sh}
cp "$src/"*.swift "$work/"
ln -s "$repo" "$work/candidate"
ln -s "$repo/.build" "$work/build"
cd "$work"
export HOME="$work/tmp" TMPDIR="$work/tmp" CFFIXED_USER_HOME="$work/tmp"
bash "$src/replay.sh"
bash "$src/host.sh"
cat reset.log repeat.log hosted.log
test "$(grep -c '^PASS ' reset.log)" = 16
test "$(grep -c '^PASS ' repeat.log)" = 12
test "$(grep -c '^PASS ' hosted.log)" = 24
test "$(grep -c 'intentional interruption exit 27' billing.log)" = 2
test "$(grep -c ' read - error(message: "Usage readings disagree.' billing.log)" = 4
test "$(grep -c 'repair 14% ok ok' repair.log)" = 2
echo 'PASS 16 reset cases, 12 ordering cases, 24 offscreen checks and two interrupted-save journeys'

swiftc -parse-as-library -I build/debug -L build/debug -lShadowTrackerCore Edges.swift -o edges
./edges | tee edges.log
grep -q '^48 cases 240 observations 0 failed$' edges.log

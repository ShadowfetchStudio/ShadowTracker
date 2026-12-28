#!/bin/bash
set -eu
dir="Shadowfetch-Review/Evidence/Launch"
root="$(cd ../../scratch && pwd -P)"
work=$(mktemp -d "$root/shadowtracker-launch.XXXXXX")
mkdir "$work/home" "$work/tmp"
app="$(cd "${SHADOWTRACKER_DIST:-$PWD/dist}" && pwd -P)/ShadowTracker.app"
codesign --verify --strict "$app"
python3 -B "$dir/verify_bundle.py" "$app"
shasum -a 256 "$app/Contents/MacOS/ShadowTracker"
for tool in Preflight Smoke; do
    swiftc -I .build/debug -L .build/debug -lShadowTrackerCore "$dir/$tool.swift" -o "$work/$tool"
done
cd "$work"
export HOME="$PWD/home" CFFIXED_USER_HOME="$PWD/home" TMPDIR="$PWD/tmp"
./Preflight "$PWD/home" "$@"
./Smoke "$PWD" "$app" "$@"

#!/bin/bash
set -euo pipefail
src="$(cd "$(dirname "$0")" && pwd)"
cd "$src/../../.."
work="$PWD/../../scratch/shadowtracker-accessibility-1615"
mkdir -p "$work"
out="$(mktemp -d "$work/discovery.XXXXXX")"
export HOME="$out" CFFIXED_USER_HOME="$out" TMPDIR="$out"
inputs=(Sources/ShadowTracker/Views/LocalAccountsView.swift Shadowfetch-Review/Evidence/Discovery/Discovery.swift)
shasum -a 256 "${inputs[@]}" .build/debug/libShadowTrackerCore.a Shadowfetch-Review/Evidence/Discovery/run.sh
swiftc -parse-as-library -I .build/debug -L .build/debug -lShadowTrackerCore "${inputs[@]}" -o "$out/Check"
"$out/Check" "$out"

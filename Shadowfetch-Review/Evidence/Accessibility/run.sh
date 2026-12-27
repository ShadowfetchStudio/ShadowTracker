#!/bin/bash
# Run with bash after building ShadowTrackerCore for debug.
set -euo pipefail
src="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$src/../../.." && pwd)"
cd "$root"
work="$root/../../scratch/shadowtracker-accessibility-1615"
mkdir -p "$work"
dir="$(mktemp -d "$work/run.XXXXXX")"
export HOME="$dir" CFFIXED_USER_HOME="$dir" TMPDIR="$dir"
inputs=(Sources/ShadowTracker/Views/{AccountCardView,PopoverDashboardView,PaceBarView,SparklineView}.swift
        Sources/ShadowTracker/Utilities/ProviderTheme.swift)
sw_vers
swiftc --version
shasum -a 256 "${inputs[@]}" .build/debug/libShadowTrackerCore.a Shadowfetch-Review/Evidence/Accessibility/DashboardAX.swift
swiftc -parse-as-library -I .build/debug -L .build/debug -lShadowTrackerCore \
    "${inputs[@]}" "$src/DashboardAX.swift" -o "$dir/DashboardAX"
"$dir/DashboardAX" "$dir"

#!/bin/bash
set -eu
root="$PWD"
export HOME="$root/tmp" TMPDIR="$root/tmp" CFFIXED_USER_HOME="$root/tmp"
swiftc -parse-as-library -I build/debug -L build/debug -lShadowTrackerCore candidate/Sources/ShadowTracker/Views/{AccountCardView,PopoverDashboardView,PaceBarView,SparklineView}.swift candidate/Sources/ShadowTracker/Utilities/ProviderTheme.swift Host.swift Hosted.swift -o hosted
cd "$root/scratch/shadowtracker-1615/cx-r12.replay/billing"
"$root/hosted" > "$root/hosted.log"
for name in web cli; do "$root/Billing12" repair "$name"; done > "$root/repair.log"
tail -4 "$root/hosted.log"; cat "$root/repair.log"

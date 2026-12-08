#!/usr/bin/env bash
# Launch the 4 mata segment generations in parallel (the NVIDIA trial endpoint
# is congested, so parallel background jobs are far faster than serial).
# Usage: ./launch_segs.sh   (after the keyart validates)
set -u
cd "$(dirname "$0")/.."
mkdir -p flux-images/mata
: > flux-images/mata/launch.log
for seg in A B C D; do
  ( python3 flux-images/gen.py "seg_${seg}" "flux-images/mata/seg_${seg}.txt" 1024 576 6 3.0 >>flux-images/mata/launch.log 2>&1 ) &
done
wait
echo "[$(date +%T)] all segments done"
tail -n 20 flux-images/mata/launch.log
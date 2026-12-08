#!/usr/bin/env bash
# Resilient FLUX generation with retry+backoff (the NVIDIA trial endpoint is
# congested and returns 504/timeout; retry up to N times with growing backoff).
# Usage: retry_gen.py <outname> <promptfile> [w] [h] [steps] [cfg] [attempts]
set -u
cd "$(dirname "$0")/.."
NAME="${1:?outname}"; PROMPT="${2:?promptfile}"
W="${3:-1024}"; H="${4:-576}"; STEPS="${5:-6}"; CFG="${6:-3.0}"; ATTEMPTS="${7:-5}"
for i in $(seq 1 "$ATTEMPTS"); do
  echo "=== attempt $i/$ATTEMPTS  $(date +%T)  $NAME ($W x $H steps=$STEPS) ==="
  if python3 flux-images/gen.py "$NAME" "$PROMPT" "$W" "$H" "$STEPS" "$CFG"; then
    echo "=== SUCCESS attempt $i ==="; exit 0
  fi
  echo "--- attempt $i failed; backoff $(( i * 20 ))s ---"
  sleep $(( i * 20 ))
done
echo "=== all $ATTEMPTS attempts failed for $NAME ==="; exit 1
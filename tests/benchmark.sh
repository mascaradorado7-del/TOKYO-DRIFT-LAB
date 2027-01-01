#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
dest="${1:-dist/measure}"
mkdir -p "$dest"
if [ -n "${ORIGINAL:-}" ]; then
 HTML="$ORIGINAL" OUT="$dest/v32-" node tests/bench.cjs >"$dest/v32.log"
fi
for i in 0 1 2; do
 SETUP="level=$i;resize()" OUT="$dest/q$i-" node tests/bench.cjs >"$dest/q$i.log"
done
cat "$dest"/*.log

#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
dest="${1:-$(mktemp -d)}"
mkdir -p "$dest"
dest="$(realpath "$dest")"
echo "Logs $dest"
for file in tests/*_suite.gd; do
  name="$(basename "$file" .gd)"
  log="$dest/$name.log"
  if ! timeout 180 godot --headless --fixed-fps 120 --script "$file" >"$log" 2>&1 ||
     grep -Eq 'ERROR:|^FAIL |instances? (was|were) leaked' "$log" ||
     ! grep -Eq '^[1-9][0-9]* checks / 0 failures' "$log"; then
    tail -40 "$log"
    exit 1
  fi
  printf '%s ' "$name"
  grep ' checks / 0 failures' "$log"
done

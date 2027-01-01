#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
run_replay(){
 MODE="lite&coast" HTML="$1" VIEWS=tests/replay.js node tests/bench.cjs >"$temp/raw"
 grep -E '^(terrain|solids)' "$temp/raw" >"$temp/$2"
 test "$(wc -l <"$temp/$2")" -eq 2
}
run_replay "${ORIGINAL:?caminho absoluto para Aurora.html v3.3}" old
run_replay dist/Aurora.html new
diff -u "$temp/old" "$temp/new"
cat "$temp/new"
for version in "$ORIGINAL" dist/Aurora.html; do
 echo "$version"
 MODE="lite&coast" HTML="$version" VIEWS=tests/handling.js node tests/bench.cjs
done

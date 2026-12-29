#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
dest="${1:-$(mktemp -d)}"
mkdir -p "$dest"
dest="$(realpath "$dest")"
view=(--headless)
speed=(--assert-net)
if [[ "${2:-}" == render ]]; then
  view=(--audio-driver Dummy --resolution 1152x648)
  speed=()
fi
scene="tests/multiplayer_views.gd"
godot --headless -s "$scene" -- --authority >"$dest/server.log" 2>&1 &
server=$!
godot --headless -s "$scene" -- "${speed[@]}" >"$dest/driver.log" 2>&1 &
driver=$!
godot "${view[@]}" -s "$scene" -- --observer --shots="$dest" "${speed[@]}" >"$dest/observer.log" 2>&1 &
observer=$!
trap 'for p in "$server" "$driver" "$observer"; do kill -TERM "$p" 2>/dev/null || true; done' EXIT
wait "$observer" || { tail -15 "$dest/observer.log"; exit 1; }
wait "$driver" || { tail -15 "$dest/driver.log"; exit 1; }
wait "$server"
trap - EXIT
grep -E 'NET_|ERROR|FAIL|leaked' "$dest"/*.log
grep -q NET_EXIT_OK "$dest/driver.log"
grep -q NET_OBSERVER_OK "$dest/observer.log"
if grep -qE 'ERROR|FAIL|leaked' "$dest"/*.log; then exit 1; fi

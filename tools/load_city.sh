#!/usr/bin/env bash
# Each rung uses a different ephemeral server and an independent client process.
set -euo pipefail
cd "$(dirname "$0")/.."
dest="${1:-$(mktemp -d)}"
seconds="${2:-10}"
mkdir -p "$dest"
dest="$(realpath "$dest")"
runner=""
stop_city_server() {
  if [[ -n "$runner" ]]; then
    kill -TERM "$runner" 2>/dev/null || true
    wait "$runner" 2>/dev/null || true
    runner=""
  fi
}
trap stop_city_server EXIT
server_args=()
server_binary=godot
client_args=()
if [[ "${3:-}" == "--drivers" ]]; then
  if [[ -n "${TOKYO_DRIVER_SERVER:-}" ]]; then
    server_binary="$TOKYO_DRIVER_SERVER"
  else
    server_args=(tests/driver_city.tscn)
  fi
  client_args=(--drivers)
  shift 1
fi
rungs=("${@:3}")
if [[ ${#rungs[@]} == 0 ]]; then rungs=(2 5 10 20 40 70 100 2,70,0.12 2,70,0.12,70,0.12); fi
for item in "${rungs[@]}"; do
  IFS=, read -r peers lag loss down_lag down_loss <<< "$item"
  port=$((29000+peers))
  log="$dest/city-${peers}-${lag:-0}-${down_lag:-0}"
  echo "LOAD server one_way_ms=${down_lag:-0} simulated_loss=${down_loss:-0}"
  "$server_binary" --headless "${server_args[@]}" -- --server --peers="$peers" --ephemeral --port="$port" --server-lag="${down_lag:-0}" --server-loss="${down_loss:-0}" >"$log.server" 2>&1 &
  runner=$!
  godot --headless --script tests/load_city.gd -- "${client_args[@]}" --port="$port" --peers="$peers" --seconds="$seconds" --lag="${lag:-0}" --loss="${loss:-0}" 2>&1 | tee "$log.load"
  stop_city_server
  if grep -m 5 -E 'ERROR:|FAIL|leaked|above the MTU' "$log.server" "$log.load"; then exit 1; fi
done

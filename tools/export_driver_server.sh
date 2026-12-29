#!/usr/bin/env bash
# Build a QA-only entry point from the same code in release mode. Never package
# this as the player build. Test fixtures are absent in normal exports.
set -euo pipefail
cd "$(dirname "$0")/.."
output="$(realpath -m "${1:?Specify a destination outside of the project}")"
if [[ "$output" == "$PWD"/* ]]; then echo "Use a destination outside of the project" >&2; exit 1; fi
mkdir -p "$(dirname "$output")"
scratch="$(mktemp -d)"
trap 'rm -rf -- "$scratch"' EXIT
tar cf - --exclude=.git --exclude=.godot --exclude=docs --exclude=build --exclude=screenshots \
   --exclude='*keystore' --exclude=export_credentials.cfg . | tar xf - -C "$scratch"
cd "$scratch"
sed -i 's#res://tokyo.tscn#res://tests/driver_city.tscn#' project.godot
sed -i 's#exclude_filter="tests/\*,tools/#exclude_filter="tools/#g' export_presets.cfg
godot --headless --import
godot --headless --export-release Linux "$output"

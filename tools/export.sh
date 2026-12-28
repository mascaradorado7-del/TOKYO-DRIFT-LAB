#!/usr/bin/env bash
# Godot 4.7.2, official matching templates, configured Android SDK and debug keystore.
set -eu
cd "$(dirname "$0")/.."
dest="${1:-$PWD/../builds}"
mkdir -p "$dest"
dest="$(realpath "$dest")"
godot --headless --import
godot --headless --export-release Linux "$dest/TokyoDrift.x86_64"
godot --headless --export-release Windows "$dest/TokyoDrift.exe"
godot --headless --export-debug Android "$dest/TokyoDrift.apk"

# Per-architecture debugging packages for development devices with tight storage.
for platform in AndroidARM64 AndroidX64; do
  godot --headless --export-debug "$platform" "$dest/$platform.apk"
done

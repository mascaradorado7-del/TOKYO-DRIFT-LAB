#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
out="$PWD/assets"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
g++ -O3 -std=c++17 tools/synthesis.cpp -o "$tmp/generate"
cd "$tmp"
./generate
magick sky.ppm -sampling-factor 4:4:4 -quality 94 "$out/horizon.jpg"
magick surface.ppm -sampling-factor 4:4:4 -quality 86 "$out/surface.jpg"

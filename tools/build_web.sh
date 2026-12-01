#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ -z "${GODOT_BIN:-}" ]]; then
  if command -v godot >/dev/null 2>&1; then
    GODOT_BIN="$(command -v godot)"
  else
    GODOT_BIN="/Applications/Godot.app/Contents/MacOS/Godot"
  fi
fi
mkdir -p builds/web
touch builds/.gdignore
# This directory contains only generated release artifacts.
rm -f builds/web/*
"$GODOT_BIN" --headless --path . --editor --import --quit
"$GODOT_BIN" --headless --path . --export-release Web builds/web/index.html
python3 tools/split_web_packs.py
node tools/prepare_pwa.cjs
touch builds/web/.nojekyll
for file in index.html index.js index.wasm index.pck; do
  test -s "builds/web/$file"
done
printf 'Web build ready: builds/web/index.html\n'

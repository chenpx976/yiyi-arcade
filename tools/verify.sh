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
log_path="$(mktemp -t yiyi-verify.XXXXXX)"
trap 'rm -f "$log_path"' EXIT
run_checked() {
  if ! "$GODOT_BIN" "$@" >"$log_path" 2>&1; then
    cat "$log_path"
    return 1
  fi
  if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log_path"; then
    cat "$log_path"
    return 1
  fi
}
run_parse_checked() {
  if ! "$GODOT_BIN" --headless --path . --check-only --script "$1" >"$log_path" 2>&1; then
    cat "$log_path"
    return 1
  fi
  # Godot 4.7.2 can retain the ArcadeProgress static script at check-only exit.
  # This mode never runs a game. Keep parse errors fatal; runtime/suite checks
  # below still reject every ERROR, including resource lifecycle failures.
  if grep -E 'SCRIPT ERROR:|^ERROR:' "$log_path" | grep -qvE '^ERROR: 1 resources still in use at exit'; then
    cat "$log_path"
    return 1
  fi
}
run_checked --headless --path . --editor --import --quit
while IFS= read -r script; do
  run_parse_checked "res://$script"
done < <(find scripts tests tools -name '*.gd' -type f | sort)
run_checked --headless --path . --script res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://tests --continue
cat "$log_path"
run_checked --headless --path . --quit-after 120
printf 'All checks passed.\n'

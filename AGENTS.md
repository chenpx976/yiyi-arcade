# Project instructions

## Engine and dependencies
- Godot 4.7.2 stable, GDScript, Compatibility renderer.
- No package manager. gdUnit4 is vendored under `addons/gdUnit4`; see README for provenance.

## File-scoped commands
- Parse: `godot --headless --path . --check-only --script res://path/to/file.gd`.
- Suite: `godot --headless --path . --script res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://tests/test_arcade.gd --continue`.
- Full validation and binary discovery: `bash tools/verify.sh`.

## Conventions
- Keep UNO rules independent of rendering in `scripts/games/uno_rules.gd`.
- Save player data under `user://`; tests must use separate filenames.
- Remove physics bodies through deferred calls; preserve merge guards and round generation checks.
- Use `ArcadeUI` for shared UI styling. Bundle distributable fonts with their licenses.

## Commit attribution
- AI-authored commits must include a `Co-Authored-By` trailer identifying the agent.

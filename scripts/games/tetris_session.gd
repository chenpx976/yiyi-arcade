extends RefCounted
## Per-mode records and a validated, frozen round; follows the test profile path.
const FIELDS := ["cells", "piece", "origin", "bag", "kind", "next_kind", "upcoming", "held", "hold_used", "combo", "back_to_back", "lock_serial", "spawn_serial", "score", "lines"]
var path := ArcadeProgress.storage_path.get_basename() + "_tetris.cfg"
var config := ConfigFile.new()

func _init() -> void:
	if config.load(path) != OK or not valid_config(config):
		config.clear()
		if config.load(path + ".bak") != OK or not valid_config(config): config.clear()

func save() -> void:
	if config.save(path + ".tmp") != OK: return
	var previous := ConfigFile.new()
	if previous.load(path) == OK and valid_config(previous):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".bak"))
	DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"), ProjectSettings.globalize_path(path))

func snapshot(game: TetrisArcadeGame) -> Dictionary:
	if game.round_over or game.rules.ended: return {}
	var data := {"mode": game.mode, "elapsed": game.elapsed, "fall": game.fall_clock, "ground": game.ground_clock, "resets": game.lock_resets, "rng": game.rules.rng.state}
	for field in FIELDS: data[field] = game.rules.get(field)
	return data.duplicate(true)

func checkpoint(game: TetrisArcadeGame) -> void:
	if game.get_meta("session_entry_pending", false): return
	config.set_value("session", "round", snapshot(game))
	save()

func restore(game: TetrisArcadeGame) -> bool:
	var data: Variant = config.get_value("session", "round", {})
	if not data is Dictionary or not valid(data): return false
	for field in FIELDS: game.rules.set(field, data[field])
	game.rules.rng.state = data.rng
	game.mode = data.mode
	game.elapsed = data.elapsed
	game.fall_clock = data.fall
	game.ground_clock = data.ground
	game.lock_resets = data.resets
	game.last_lock = game.rules.lock_serial
	game.last_spawn = game.rules.spawn_serial
	game.running = false
	return true

func valid(data: Dictionary) -> bool:
	for field in FIELDS:
		if not data.has(field): return false
	for field in ["mode", "kind", "next_kind", "held", "combo", "lock_serial", "spawn_serial", "score", "lines", "resets", "rng"]:
		if not data.get(field) is int: return false
	if data.mode < 0 or data.mode > 2 or data.kind < 0 or data.kind > 6 or data.held < -1 or data.held > 6: return false
	if data.score < 0 or data.lines < 0 or data.resets < 0 or data.resets > 15: return false
	if not data.hold_used is bool or not data.back_to_back is bool: return false
	for field in ["elapsed", "fall", "ground"]:
		var value: Variant = data.get(field)
		if not (value is float or value is int) or not is_finite(float(value)) or value < 0 or value > 864000: return false
	if (data.mode == 1 and data.lines >= 40) or (data.mode == 2 and data.elapsed >= 120): return false
	if not data.cells is Array or data.cells.size() != 200: return false
	for cell in data.cells:
		if not cell is int or cell < 0 or cell > 7: return false
	for field in ["bag", "upcoming"]:
		if not data[field] is Array or data[field].size() > 7: return false
		for kind in data[field]:
			if not kind is int or kind < 0 or kind > 6: return false
	if data.upcoming.size() != 4 or data.next_kind != data.upcoming[0]: return false
	if not data.piece is Array or data.piece.size() != 4 or not data.origin is Vector2i: return false
	var seen := {}
	for point in data.piece:
		if not point is Vector2i or point.x < 0 or point.x > 3 or point.y < 0 or point.y > 3 or seen.has(point): return false
		seen[point] = true
		var at: Vector2i = data.origin + point
		if at.x < 0 or at.x >= 10 or at.y < 0 or at.y >= 20 or data.cells[at.y * 10 + at.x] != 0: return false
	return true

func record(game: TetrisArcadeGame) -> void:
	var section := "mode_%d" % game.mode
	config.set_value(section, "score", maxi(best_score(game.mode), game.rules.score))
	if game.mode == 1 and game.rules.won:
		var previous := best_time()
		config.set_value(section, "seconds", game.elapsed if previous <= 0 else minf(previous, game.elapsed))
	config.set_value("session", "round", {})
	save()

func best_score(mode: int) -> int:
	var value: Variant = config.get_value("mode_%d" % mode, "score", 0)
	return maxi(0, value) if value is int else 0

func best_time() -> float:
	var value: Variant = config.get_value("mode_1", "seconds", 0.0)
	return float(value) if (value is float or value is int) and is_finite(float(value)) and value > 0 else 0.0

func record_text(mode: int) -> String:
	if mode == 1: return LocaleText.text("最快 ") + TetrisArcadeGame.time_text(best_time()) if best_time() > 0 else LocaleText.text("完成 40 行，留下首个竞速纪录")
	return LocaleText.text("本模式最佳 %d 分") % best_score(mode)

func valid_config(source: ConfigFile) -> bool:
	var data: Variant = source.get_value("session", "round", {})
	return data is Dictionary and (data.is_empty() or valid(data))

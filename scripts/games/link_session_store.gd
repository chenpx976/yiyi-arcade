extends RefCounted
## Versioned, validated snapshots. An empty round is an intentional completion marker.
var path: String
var last_error := OK
var data: Dictionary = {}

func _init(custom_path := "") -> void:
	path = custom_path if not custom_path.is_empty() else ArcadeProgress.storage_path.get_basename() + "_link.cfg"
	for candidate in [path, path + ".bak"]:
		var config := ConfigFile.new()
		if config.load(candidate) != OK: continue
		var raw: Variant = config.get_value("link", "data", {})
		if valid(raw):
			data = raw
			break

static func valid(raw: Variant) -> bool:
	if not raw is Dictionary or raw.get("version") != 1: return false
	var round_data: Variant = raw.get("round")
	if not round_data is Dictionary: return false
	if round_data.is_empty(): return true
	for key in ["mode", "level", "score", "moves", "rescues", "helps", "best_combo", "pairs_total", "cleared"]:
		var n: Variant = round_data.get(key)
		if not n is int or n < 0 or n > 10000000: return false
	if round_data.mode > 2 or round_data.level < 1 or round_data.best_combo > 8: return false
	if round_data.pairs_total < 16 or round_data.pairs_total > 18: return false
	var seconds: Variant = round_data.get("elapsed")
	if not (seconds is float or seconds is int) or not is_finite(float(seconds)) or seconds < 0 or seconds > 864000: return false
	if not round_data.get("begun") is bool or not round_data.get("pending") is bool: return false
	var combo: Variant = round_data.get("combo", 0)
	var clock: Variant = round_data.get("combo_clock", 0.0)
	if not combo is int or combo < 0 or combo > 8: return false
	if not (clock is float or clock is int) or not is_finite(float(clock)) or clock < 0 or clock > 4: return false
	var ids: Variant = round_data.get("characters")
	if not ids is Array or ids.is_empty() or ids.size() > 12: return false
	var seen := {}
	for id in ids:
		if not id is int or id < 0 or id >= MonsterCatalog.NAMES.size() or seen.has(id): return false
		seen[id] = true
	var cells: Variant = round_data.get("cells")
	if not cells is Array or cells.size() != 36: return false
	var counts := {}
	for kind in cells:
		if not kind is int or kind < 0 or kind > ids.size(): return false
		counts[kind] = counts.get(kind, 0) + 1
	for kind in counts:
		if counts[kind] % 2: return false
	if (36 - cells.count(0)) / 2 + round_data.moves != round_data.pairs_total: return false
	return true

func write(round_data: Dictionary, records: Dictionary) -> void:
	var next := {"version": 1, "round": round_data, "records": records}
	if not valid(next):
		last_error = ERR_INVALID_DATA
		return
	var config := ConfigFile.new()
	config.set_value("link", "data", next)
	last_error = config.save(path + ".tmp")
	if last_error != OK: return
	# Back up only the last validated state, never a corrupt primary file.
	if not data.is_empty():
		var backup := ConfigFile.new()
		backup.set_value("link", "data", data)
		last_error = backup.save(path + ".bak")
		if last_error != OK: return
	last_error = DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"), ProjectSettings.globalize_path(path))
	if last_error == OK: data = next.duplicate(true)

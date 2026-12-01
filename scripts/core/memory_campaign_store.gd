class_name MemoryCampaignStore
extends RefCounted

var path: String
var config := ConfigFile.new()
var last_error := OK

func _init(custom_path: String = "") -> void:
	path = custom_path if not custom_path.is_empty() else ArcadeProgress.storage_path.get_basename() + "_memory_campaign.cfg"
	load_data()

func load_data() -> void:
	config.clear()
	var error := config.load(path)
	if error != OK and FileAccess.file_exists(path + ".bak"):
		config.clear()
		config.load(path + ".bak")

func stars_for(id: int) -> int:
	var value: Variant = config.get_value("stars", str(id), 0)
	return clampi(value, 0, 3) if value is int else 0

func preview_difficulty() -> int:
	var value: Variant = config.get_value("settings", "preview_difficulty", 2)
	return clampi(value, 0, 2) if value is int else 2

func set_preview_difficulty(value: int) -> void:
	config.set_value("settings", "preview_difficulty", clampi(value, 0, 2))
	save()

func unlocked_level() -> int:
	for id in range(1, 101):
		if stars_for(id) == 0:
			return id
	return 100

func chapter_unlocked(chapter: int) -> bool:
	return chapter >= 0 and chapter < 10 and chapter * 10 + 1 <= unlocked_level()

func total_stars() -> int:
	var total := 0
	for id in range(1, 101): total += stars_for(id)
	return total

func chapter_stars(chapter: int) -> int:
	var total := 0
	for id in range(chapter * 10 + 1, chapter * 10 + 11): total += stars_for(id)
	return total

func record(id: int, stars: int, moves: int, elapsed: float, score: int) -> void:
	if id < 1 or id > unlocked_level() or id > 100 or stars < 1:
		return
	config.set_value("stars", str(id), maxi(stars_for(id), clampi(stars, 1, 3)))
	var section := "level_%d" % id
	var best_moves: int = _number(section, "moves")
	var best_time: float = _number(section, "seconds")
	var best_score: int = _number(section, "score")
	config.set_value(section, "moves", moves if best_moves == 0 else mini(moves, best_moves))
	config.set_value(section, "seconds", elapsed if best_time == 0 else minf(elapsed, best_time))
	config.set_value(section, "score", maxi(score, best_score))
	clear_round(false)
	save()

func save_round(snapshot: Dictionary) -> void:
	config.set_value("journey", "round", snapshot)
	save()

func saved_round() -> Dictionary:
	var raw: Variant = config.get_value("journey", "round", {})
	if not raw is Dictionary: return {}
	var id: Variant = raw.get("level", 0)
	if not id is int or id < 1 or id > unlocked_level(): return {}
	var spec := MemoryLevels.level(id)
	var deck: Variant = raw.get("deck", [])
	if not deck is Array or deck.size() != spec.pairs * 2: return {}
	# Validate card contents, not positions: both old fixed and new shuffled rounds
	# contain exactly two of each selected role.
	var counts := {}
	for kind in deck:
		if not kind is int or kind < 0 or kind >= MonsterCatalog.NAMES.size(): return {}
		counts[kind] = counts.get(kind, 0) + 1
	if counts.size() != spec.pairs: return {}
	for amount in counts.values():
		if amount != 2: return {}
	var matched: Variant = raw.get("matched", [])
	if not matched is Array or matched.size() % 2 != 0 or matched.size() >= deck.size(): return {}
	var seen := {}
	for i in range(0, matched.size(), 2):
		for index in [matched[i], matched[i + 1]]:
			if not index is int or index < 0 or index >= deck.size() or seen.has(index): return {}
			seen[index] = true
		if deck[matched[i]] != deck[matched[i + 1]]: return {}
	for key in ["moves", "score", "combo", "best_combo"]:
		var value: Variant = raw.get(key, 0)
		if not value is int or value < 0 or value > 1000000: return {}
	if not raw.get("preview_done", false) is bool: return {}
	if not raw.get("has_flipped", false) is bool: return {}
	if raw.get("moves", 0) < matched.size() / 2: return {}
	var elapsed: Variant = raw.get("elapsed", 0.0)
	if not (elapsed is float or elapsed is int) or not is_finite(float(elapsed)) or elapsed < 0 or elapsed > 864000: return {}
	if spec.move_limit > 0 and raw.get("moves", 0) >= spec.move_limit: return {}
	if spec.time_limit > 0 and elapsed >= spec.time_limit: return {}
	# Resume only a completed pair decision; half-open cards are turned down.
	return raw

func clear_round(write: bool = true) -> void:
	config.set_value("journey", "round", {})
	if write: save()

func save() -> void:
	var temp := path + ".tmp"
	last_error = config.save(temp)
	if last_error != OK: return
	var absolute := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		last_error = DirAccess.copy_absolute(absolute, absolute + ".bak")
		if last_error != OK: return
	last_error = DirAccess.rename_absolute(ProjectSettings.globalize_path(temp), absolute)

func _number(section: String, key: String) -> float:
	var value: Variant = config.get_value(section, key, 0)
	return float(value) if (value is int or value is float) and is_finite(float(value)) and value >= 0 else 0.0

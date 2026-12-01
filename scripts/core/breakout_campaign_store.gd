extends RefCounted

var path: String
var config := ConfigFile.new()
var last_error := OK

func _init() -> void:
	path = ArcadeProgress.storage_path.get_basename() + "_breakout.cfg"
	for source in [path, path + ".bak"]:
		var loaded := ConfigFile.new()
		if loaded.load(source) != OK: continue
		var raw: Variant = loaded.get_value("journey", "round", {})
		if not raw is Dictionary: continue
		if not raw.is_empty() and not preload("res://scripts/rules/classic_breakout_rules.gd").new().restore(raw): continue
		config = loaded
		break

func saved_round() -> Dictionary:
	return config.get_value("journey", "round", {})

func stars(level: int) -> int:
	var value: Variant = config.get_value("stars", str(level), 0)
	return clampi(value, 0, 3) if value is int else 0

func best(level: int) -> int:
	var value: Variant = config.get_value("scores", str(level), 0)
	return clampi(value, 0, 100000) if value is int else 0

func record(level: int, rating: int, score: int) -> void:
	config.set_value("stars", str(level), maxi(stars(level), rating))
	config.set_value("scores", str(level), maxi(best(level), score))
	config.set_value("journey", "round", {})
	save()

func save_round(data: Dictionary) -> void:
	config.set_value("journey", "round", data)
	save()

func save() -> void:
	last_error = config.save(path + ".tmp")
	if last_error != OK: return
	var absolute := ProjectSettings.globalize_path(path)
	# Rotate only a validated previous file; do not replace a good backup with corruption.
	var previous := ConfigFile.new()
	if previous.load(path) == OK:
		var raw: Variant = previous.get_value("journey", "round", {})
		if raw is Dictionary and (raw.is_empty() or preload("res://scripts/rules/classic_breakout_rules.gd").new().restore(raw)):
			last_error = DirAccess.copy_absolute(absolute, absolute + ".bak")
			if last_error != OK: return
	last_error = DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"), absolute)

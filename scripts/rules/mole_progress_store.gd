extends RefCounted

var path := ArcadeProgress.storage_path.get_basename() + "_mole.cfg"
var data: Dictionary = {"version": 1, "stars": [0, 0, 0], "best_combo": 0, "session": {}}

func _init() -> void:
	for source in [path, path + ".bak"]:
		var config := ConfigFile.new()
		if config.load(source) != OK: continue
		var value: Variant = config.get_value("mole", "data", {})
		if valid(value):
			data = value
			break

static func valid(value: Variant) -> bool:
	if not value is Dictionary or value.get("version") != 1: return false
	var stars: Variant = value.get("stars")
	if not stars is Array or stars.size() != 3: return false
	for star in stars:
		if not star is int or star < 0 or star > 3: return false
	if not value.get("best_combo") is int or value.best_combo < 0: return false
	var session: Variant = value.get("session")
	return session is Dictionary and (session.is_empty() or preload("res://scripts/rules/classic_mole_rules.gd").valid_snapshot(session))

func save() -> void:
	var config := ConfigFile.new()
	config.set_value("mole", "data", data)
	if config.save(path + ".tmp") != OK: return
	# Only a validated previous primary may replace the recovery copy.
	var previous := ConfigFile.new()
	if previous.load(path) == OK and valid(previous.get_value("mole", "data", {})):
		DirAccess.copy_absolute(path, path + ".bak")
	DirAccess.rename_absolute(path + ".tmp", path)

func record(rules: RefCounted) -> void:
	data.stars[rules.wave - 1] = maxi(data.stars[rules.wave - 1], rules.wave_stars())
	data.best_combo = maxi(data.best_combo, rules.best_combo)

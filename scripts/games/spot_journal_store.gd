extends RefCounted
## Keeps legacy scene fields; album is additive. Reject malformed snapshots as a unit.
var path := ""
var last_error := OK
var recovered := false
var stars: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]

func valid(data: ConfigFile) -> bool:
	var level: Variant = data.get_value("scene", "level", null)
	if not level is int or level < 1 or level > ClassicSpotRules.CHAPTERS.size(): return false
	var found: Variant = data.get_value("scene", "found", [])
	if not found is Array: return false
	var seen := []
	for index in found:
		if not index is int or index not in ClassicSpotRules.CHAPTERS[level - 1] or index in seen: return false
		seen.append(index)
	for key in ["misses", "hints"]:
		var value: Variant = data.get_value("scene", key, 0)
		if not value is int or value < 0 or value > 1000000: return false
	var elapsed: Variant = data.get_value("scene", "elapsed", 0.0)
	if not (elapsed is float or elapsed is int) or not is_finite(float(elapsed)) or elapsed < 0: return false
	var awards: Variant = data.get_value("album", "stars", [0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	if not awards is Array or awards.size() not in [6, ClassicSpotRules.CHAPTERS.size()]: return false
	for rank in awards:
		if not rank is int or rank < 0 or rank > 3: return false
	return true

func load_data() -> ConfigFile:
	for candidate in [path, path + ".bak"]:
		var data := ConfigFile.new()
		if data.load(candidate) == OK and valid(data):
			recovered = candidate.ends_with(".bak")
			stars.assign(data.get_value("album", "stars", [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]))
			while stars.size() < ClassicSpotRules.CHAPTERS.size(): stars.append(0)
			return data
	return ConfigFile.new()

func record(level: int, rank: int) -> void:
	stars[level - 1] = maxi(stars[level - 1], rank)

func total() -> int:
	var result := 0
	for rank in stars: result += rank
	return result

func save(data: ConfigFile) -> void:
	data.set_value("album", "stars", stars)
	data.set_value("album", "version", 1)
	if not valid(data):
		last_error = ERR_INVALID_DATA
		return
	last_error = data.save(path + ".tmp")
	if last_error != OK: return
	var absolute := ProjectSettings.globalize_path(path)
	var previous := ConfigFile.new()
	# Never replace the healthy backup with the corrupt primary we recovered from.
	if previous.load(path) == OK and valid(previous):
		last_error = DirAccess.copy_absolute(absolute, absolute + ".bak")
		if last_error != OK: return
	last_error = DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"), absolute)

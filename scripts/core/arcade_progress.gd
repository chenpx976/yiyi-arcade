class_name ArcadeProgress
extends RefCounted

static var storage_path := "user://arcade_progress.cfg"
var config := ConfigFile.new()
var last_error := OK

func _init() -> void:
	config.load(storage_path)

func value(game: String, key: String) -> int:
	var saved: Variant = config.get_value(game, key, 0)
	return maxi(0, int(saved)) if saved is int or saved is float else 0

func record(game: String, score: int, won: bool, seconds: int = 0, moves: int = 0) -> void:
	# Reload so another game's results are not overwritten by an older instance.
	config.load(storage_path)
	config.set_value(game, "played", value(game, "played") + 1)
	config.set_value(game, "best_score", maxi(value(game, "best_score"), score))
	if won:
		config.set_value(game, "wins", value(game, "wins") + 1)
		for field in [["best_seconds", seconds], ["best_moves", moves]]:
			var previous := value(game, field[0])
			if field[1] > 0 and (previous == 0 or field[1] < previous):
				config.set_value(game, field[0], field[1])
	var temporary := storage_path + ".tmp"
	last_error = config.save(temporary)
	if last_error == OK:
		last_error = DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary), ProjectSettings.globalize_path(storage_path))

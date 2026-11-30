class_name LibraryStore
extends RefCounted

const IDS := ["memory", "watermelon", "uno", "gomoku", "ludo", "2048", "reversi", "tap_match", "snake", "jigsaw", "dice", "tetris", "bubble", "mole", "breakout", "sokoban", "link", "spot", "mines"]
var favorites: Array[String] = []
var file_path := "user://library.cfg"
var last_error := OK

func load_data() -> void:
	favorites.clear()
	var config := ConfigFile.new()
	if config.load(file_path) != OK:
		return
	var saved: Variant = config.get_value("library", "favorites", [])
	if saved is Array:
		for id in saved:
			if id is String and id in IDS and id not in favorites:
				favorites.append(id)

func toggle(id: String) -> void:
	if id not in IDS:
		return
	if id in favorites:
		favorites.erase(id)
	else:
		favorites.append(id)
	var config := ConfigFile.new()
	config.set_value("library", "favorites", favorites)
	last_error = config.save(file_path)

func ordered_ids() -> Array[String]:
	var result: Array[String] = []
	for id in IDS:
		if id in favorites:
			result.append(id)
	for id in IDS:
		if id not in favorites:
			result.append(id)
	return result

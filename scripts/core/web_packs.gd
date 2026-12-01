extends Node

const REQUIRED_PACKS := ["common", "memory", "watermelon", "uno", "gomoku", "ludo", "2048", "reversi", "tap_match", "snake", "jigsaw", "dice", "tetris", "bubble", "mole", "breakout", "sokoban", "link", "spot", "mines"]

# Mount every installed game before the main scene (and its preloads) is parsed.
# This is a startup step, never an on-demand game download.
func _init() -> void:
	if not OS.has_feature("web"):
		return
	var manifest: Variant = JSON.parse_string(FileAccess.get_file_as_string("/packs.json"))
	if not manifest is Dictionary or manifest.get("schema") != 1:
		_fail("游戏资源清单无效，请重新打开游廊。")
		return
	var packs: Variant = manifest.get("packs", [])
	if not packs is Array or packs.size() < REQUIRED_PACKS.size():
		_fail("游戏资源包不完整，请重新打开游廊。")
		return
	var ids := {}
	var paths := {}
	for pack in packs:
		if not pack is Dictionary:
			_fail("游戏资源清单无效，请重新打开游廊。")
			return
		var id: String = str(pack.get("id", ""))
		var path: String = str(pack.get("path", ""))
		if id.is_empty() or ids.has(id) or paths.has(path) or not path.ends_with(".pck") or path.get_file() != path:
			_fail("游戏资源清单无效，请重新打开游廊。")
			return
		ids[id] = true
		paths[path] = true
	for id in REQUIRED_PACKS:
		if not ids.has(id):
			_fail("游戏资源包不完整，请重新打开游廊。")
			return
	for pack in packs:
		if pack.get("id") == "common":
			continue
		if not ProjectSettings.load_resource_pack("/" + str(pack.get("path", "")), false):
			_fail("游戏资源包无法打开：" + str(pack.get("id", "")))
			return
	JavaScriptBridge.eval("window.YiyiPacksMounted = true")

func _fail(message: String) -> void:
	push_error(message)
	JavaScriptBridge.eval("window.YiyiPackError = " + JSON.stringify(message))
	call_deferred("_quit_failed")

func _quit_failed() -> void:
	get_tree().quit(1)

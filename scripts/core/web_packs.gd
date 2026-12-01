extends Node

# Mount every installed game before the main scene (and its preloads) is parsed.
# This is a startup step, never an on-demand game download.
func _init() -> void:
	if not OS.has_feature("web"):
		return
	var manifest: Variant = JSON.parse_string(FileAccess.get_file_as_string("/packs.json"))
	if not manifest is Dictionary or manifest.get("schema") != 1:
		_fail("游戏资源清单无效，请重新打开游廊。")
		return
	var packs: Array = manifest.get("packs", [])
	if packs.size() != 20:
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

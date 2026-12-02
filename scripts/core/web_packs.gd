extends Node

var manifest: Dictionary = {}
var mounted := {"common": true}
var elapsed := 0.0

func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not OS.has_feature("web"): return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("/packs.json"))
	if not parsed is Dictionary or parsed.get("schema") != 2:
		_fail("游戏资源清单无效，请重新打开游廊。")
		return
	manifest = parsed
	var paths := {}
	var ids := {}
	for pack in manifest.get("packs", []):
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
	for id in manifest.get("boot", []):
		if not ids.has(id):
			_fail("游戏资源包不完整，请重新打开游廊。")
			return
	JavaScriptBridge.eval("window.YiyiPacks.mounted('common')")
	_mount_downloaded()
	for id in manifest.boot:
		if not mounted.has(id):
			_fail("游戏资源包无法打开：" + str(id))
			return
	JavaScriptBridge.eval("window.YiyiPacksMounted = true")

func _process(delta: float) -> void:
	if not OS.has_feature("web"): return
	elapsed += delta
	if elapsed >= 0.2:
		elapsed = 0.0
		_mount_downloaded()

func _mount_downloaded() -> void:
	for pack in manifest.get("packs", []):
		if mounted.has(pack.id): continue
		var path: String = "/" + str(pack.path)
		if not FileAccess.file_exists(path) or not bool(JavaScriptBridge.eval("window.YiyiPacks.downloaded(" + JSON.stringify(pack.id) + ")")): continue
		if ProjectSettings.load_resource_pack(path, false):
			mounted[pack.id] = true
			JavaScriptBridge.eval("window.YiyiPacks.mounted(" + JSON.stringify(pack.id) + ")")
		else:
			JavaScriptBridge.eval("window.YiyiPacks.mountFailed(" + JSON.stringify(pack.id) + ")")

func available(id: String) -> bool:
	if not OS.has_feature("web"): return true
	if not manifest.get("games", {}).has(id): return false
	for dependency in manifest.games[id]:
		if not mounted.has(dependency): return false
	return true

func request(id: String) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.YiyiPacks.request(" + JSON.stringify(id) + ")")

func progress(id: String) -> Dictionary:
	var value: Variant = JSON.parse_string(str(JavaScriptBridge.eval("JSON.stringify(window.YiyiPacks.state(" + JSON.stringify(id) + "))")))
	return value if value is Dictionary else {}

func _fail(message: String) -> void:
	push_error(message)
	JavaScriptBridge.eval("window.YiyiPackError = " + JSON.stringify(message))
	call_deferred("_quit_failed")

func _quit_failed() -> void:
	get_tree().quit(1)

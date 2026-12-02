extends Node

signal changed(locale: String)

const CATALOG = preload("res://localization/en.po")
const DEFAULT_PATH := "user://language.cfg"
var storage_path := DEFAULT_PATH
var locale := "zh"

func _init() -> void:
	TranslationServer.add_translation(CATALOG)
	load_preference()

func load_preference() -> void:
	var saved := "zh"
	if OS.has_feature("web") and storage_path == DEFAULT_PATH:
		saved = str(JavaScriptBridge.eval("window.YiyiLocale ? window.YiyiLocale.get() : 'zh'"))
	else:
		var config := ConfigFile.new()
		if config.load(storage_path) == OK:
			saved = str(config.get_value("display", "language", "zh"))
	set_locale(saved, false)

func set_locale(value: String, persist: bool = true) -> void:
	locale = "en" if value == "en" else "zh"
	TranslationServer.set_locale(locale)
	if persist:
		if OS.has_feature("web") and storage_path == DEFAULT_PATH:
			JavaScriptBridge.eval("window.YiyiLocale && window.YiyiLocale.set(" + JSON.stringify(locale) + ")")
		else:
			var config := ConfigFile.new()
			config.set_value("display", "language", locale)
			var error := config.save(storage_path)
			if error != OK:
				push_warning("Unable to save language preference: %s" % error)
	changed.emit(locale)

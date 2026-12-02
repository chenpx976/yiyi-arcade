extends SceneTree

var viewport: SubViewport
var app: Control
var failures: Array[String] = []
var output := "/private/tmp/yiyi-localization"
var chinese := RegEx.new()

func _init() -> void:
	call_deferred("run")

func settle() -> void:
	for i in range(12): await process_frame

func inspect(node: Node, context: String) -> void:
	if node is Control and node.is_visible_in_tree():
		var text := ""
		if node is Label or node is Button: text = node.text
		if chinese.search(text) and text != "中文":
			failures.append(context + ": " + text)
	for child in node.get_children(): inspect(child, context)

func capture(file: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await process_frame
	RenderingServer.force_draw()
	viewport.get_texture().get_image().save_png(output.path_join(file + ".png"))

func run() -> void:
	chinese.compile("[一-鿿]")
	var small := "--small" in OS.get_cmdline_user_args()
	if small: output += "-small"
	DirAccess.make_dir_recursive_absolute(output)
	ArcadeProgress.storage_path = "user://test_localization_capture.cfg"
	ChessGame.settings_path = "user://test_localization_capture_chess.cfg"
	SpotArcadeGame.save_path = "user://test_localization_capture_spot.cfg"
	var language := root.get_node("Language")
	language.storage_path = "user://test_localization_capture_language.cfg"
	viewport = SubViewport.new()
	viewport.size = Vector2i(320, 568) if small else Vector2i(440, 780)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	app = preload("res://scenes/main.tscn").instantiate()
	app.store.file_path = "user://test_localization_capture_library.cfg"
	viewport.add_child(app)
	await settle()
	for locale in (["en"] if small else ["zh", "en"]):
		language.set_locale(locale, false)
		app.show_home()
		await settle()
		if locale == "en": inspect(app, locale + " home")
		await capture(locale + "-home")
		app.show_settings()
		await settle()
		if locale == "en": inspect(app, locale + " settings")
		await capture(locale + "-settings")
		for id in app.GAMES:
			var only := ""
			for argument in OS.get_cmdline_user_args():
				if argument.begins_with("--game="): only = argument.trim_prefix("--game=")
			if not only.is_empty() and id != only: continue
			app.enter_game(id)
			await settle()
			if locale == "en": inspect(app, locale + " " + id + " entry")
			await capture(locale + "-" + id + "-entry")
			app.screen.primary.pressed.emit()
			await settle()
			if locale == "en": inspect(app, locale + " " + id + " play")
			await capture(locale + "-" + id + "-play")
			if small:
				app.screen.pause_game()
				await settle()
				for button in app.screen.find_children("*", "Button", true, false):
					if button.toggle_mode and button.text == LocaleText.text("玩法说明  +"):
						button.button_pressed = true
				await settle()
				inspect(app, locale + " " + id + " rules")
				await capture(locale + "-" + id + "-rules")
			app.show_home()
			paused = false
			await settle()
	language.set_locale("zh", false)
	viewport.queue_free()
	await process_frame
	for failure in failures: push_error(failure)
	print("LOCALIZATION_CAPTURE ", "PASS" if failures.is_empty() else "FAIL", " ", failures.size())
	quit(0 if failures.is_empty() else 1)

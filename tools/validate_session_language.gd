extends SceneTree

const Entry = preload("res://scripts/ui/game_entry.gd")
var viewport: SubViewport
var app: Control
var failures: Array[String] = []
var output := "/private/tmp/yiyi-session-language"

func _init() -> void:
	call_deferred("run")

func settle() -> void:
	for frame in range(10): await process_frame

func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)

func tap(button: Control) -> void:
	var parent := button.get_parent()
	while parent:
		if parent is ScrollContainer:
			parent.ensure_control_visible(button)
			await settle()
		parent = parent.get_parent()
	var point := button.get_global_rect().get_center()
	check(Rect2(Vector2.ZERO, viewport.size).has_point(point), "Offscreen touch " + button.name)
	for pressed in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = point
		event.pressed = pressed
		viewport.push_input(event, true)
	await settle()

func capture(label: String) -> void:
	await process_frame
	RenderingServer.force_draw()
	viewport.get_texture().get_image().save_png(output.path_join(label + ".png"))

func run() -> void:
	DirAccess.make_dir_recursive_absolute(output)
	ArcadeProgress.storage_path = "user://test_session_language.cfg"
	ChessGame.settings_path = "user://test_session_language_chess.cfg"
	SpotArcadeGame.save_path = "user://test_session_language_spot.cfg"
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("test_session_language"): DirAccess.remove_absolute("user://" + file)
	var language := root.get_node("Language")
	language.storage_path = "user://test_session_language_locale.cfg"
	language.set_locale("en", false)
	viewport = SubViewport.new()
	viewport.size = Vector2i(440, 956)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	app = preload("res://scenes/main.tscn").instantiate()
	app.store.file_path = "user://test_session_language_library.cfg"
	viewport.add_child(app)
	await settle()
	for id in app.GAMES:
		if not OS.get_cmdline_user_args().is_empty() and id not in OS.get_cmdline_user_args(): continue
		print("SESSION_BEGIN ", id)
		app.enter_game(id)
		await settle()
		var game: Control = app.screen.game
		var entry: GamePreparation = app.screen
		check(not Entry.has_saved_round(game, id), id + " fresh launch offers resume")
		for dimensions in [Vector2i(320,568),Vector2i(440,780),Vector2i(440,956),Vector2i(834,1194)]:
			print("SESSION_SIZE ", id, " ", dimensions)
			viewport.size = dimensions
			await settle()
			var back: Control = entry.find_child("PreparationBack", true, false)
			check(entry.get_global_rect().encloses(back.get_global_rect()), id + " back outside card")
			check(back.size.x >= 44 and back.size.y >= 44, id + " small back target")
			check(entry.content.size.x <= viewport.size.x, id + " wide entry")
			check(entry.primary.size.y >= 44, id + " small primary target")
			await capture("en-" + id + "-" + str(dimensions.x) + "x" + str(dimensions.y))
		viewport.size = Vector2i(440,956)
		await settle()
		await tap(entry.find_child("StartGame", true, false))
		check(not paused, id + " Start touch did not close entry")
		if id == "memory":
			while game.locked: await create_timer(0.1).timeout
		await tap(game.get_node("NavigationSurface/NavigationBar/MoreActions"))
		check(paused, id + " More touch did not pause")
		GameSessions.save(game)
		var expected := GameSessions.capture(game, id)
		app.show_home()
		await settle()
		# Change language while the same round is saved, then reconstruct its UI.
		language.set_locale("zh", false)
		app.enter_game(id)
		await settle()
		game = app.screen.game
		check(Entry.has_saved_round(game, id), id + " missing saved round")
		if not expected.is_empty():
			var restored := GameSessions.capture(game, id)
			check(var_to_str(expected) == var_to_str(restored), id + " language switch changed saved round")
		entry = app.screen
		for dimensions in [Vector2i(320,568),Vector2i(440,780),Vector2i(440,956),Vector2i(834,1194)]:
			viewport.size = dimensions
			await settle()
			await capture("zh-" + id + "-" + str(dimensions.x) + "x" + str(dimensions.y))
		await tap(entry.find_child("ContinueGame", true, false))
		check(not paused, id + " Continue touch did not resume")
		app.show_home()
		await settle()
		language.set_locale("en", false)
		app.enter_game(id)
		await settle()
		if id in ["uno", "memory", "ludo"]: await capture(id + "-resume-en")
		entry = app.screen
		for dimensions in [Vector2i(320,568),Vector2i(440,780),Vector2i(440,956),Vector2i(834,1194)]:
			viewport.size = dimensions
			await settle()
			await capture("en-resume-" + id + "-" + str(dimensions.x) + "x" + str(dimensions.y))
		await tap(entry.find_child("PreparationBack", true, false))
		check(app.screen is ScrollContainer, id + " preparation Back touch missed")
		print("SESSION_LANGUAGE ", id)
	app.show_settings()
	await settle()
	await tap(app.screen.find_child("Language_zh", true, false))
	check(language.locale == "zh", "Chinese setting touch missed")
	await tap(app.screen.find_child("Language_en", true, false))
	check(language.locale == "en", "English setting touch missed")
	await capture("settings-en")
	language.set_locale("zh", false)
	paused = false
	viewport.queue_free()
	await process_frame
	print("SESSION_LANGUAGE_RESULT ", "PASS" if failures.is_empty() else failures)
	quit(0 if failures.is_empty() else 1)

extends SceneTree
var failures: Array[String] = []
func _init() -> void:
	call_deferred("run")
func settle() -> void:
	for _i in range(10): await process_frame
func save(viewport: SubViewport, name: String) -> void:
	await RenderingServer.frame_post_draw
	viewport.get_texture().get_image().save_png("/tmp/yiyi-tetris-" + name + ".png")
func press(button: Button, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.pressed = down
	event.position = button.get_global_rect().get_center()
	button.get_viewport().push_input(event, true)
func run() -> void:
	ArcadeProgress.storage_path = "user://capture_tetris_redesign.cfg"
	var viewport := SubViewport.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.size = Vector2i(440, 956)
	root.add_child(viewport)
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	app.store.file_path = "user://capture_tetris_redesign_library.cfg"
	viewport.add_child(app)
	for dimensions in [Vector2i(440, 956), Vector2i(440, 780), Vector2i(320, 568), Vector2i(320, 472), Vector2i(834, 1194)]:
		viewport.size = dimensions
		await settle()
		for suffix in ["", ".bak", ".tmp"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://capture_tetris_redesign_tetris.cfg" + suffix))
		app.open_game("tetris")
		await settle()
		var game: TetrisArcadeGame = app.screen
		if dimensions == Vector2i(440, 956):
			var cover := TetrisArcadeCover.new()
			cover.size = Vector2(440, 440)
			viewport.add_child(cover)
			await settle()
			await save(viewport, "cover")
			cover.queue_free()
			await settle()
		if game.controls.get_global_rect().end.y > dimensions.y: failures.append("dock overflow " + str(dimensions))
		for button in game.controls.get_children():
			if button.size.x < 44 or button.size.y < 44: failures.append("button too small")
		await save(viewport, "%dx%d-ready" % [dimensions.x, dimensions.y])
		press(game.start_button, true)
		press(game.start_button, false)
		var right: Button = game.controls.get_child(2)
		press(right, true)
		await create_timer(0.5).timeout
		press(right, false)
		if game.rules.origin.x < 6: failures.append("long press did not repeat")
		game._hold()
		if game.rules.held < 0: failures.append("hold did not work")
		# A reproducible four-line finish, exercised through the actual drop button.
		game.rules.cells.fill(0)
		for y in range(16, 20):
			for x in range(10):
				if x != 4: game.rules.cells[y * 10 + x] = (x + y) % 7 + 1
		game.rules.kind = 0
		game.rules.piece.assign([Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(1, 3)])
		game.rules.origin = Vector2i(3, 4)
		game._refresh()
		await save(viewport, "%dx%d-play" % [dimensions.x, dimensions.y])
		var drop: Button = game.controls.get_child(7)
		press(drop, true)
		press(drop, false)
		if dimensions == Vector2i(440, 956):
			game.set_process(false)
			for frame in range(36):
				await save(viewport, "animation-%02d" % frame)
				game._process(1.0 / 30.0)
			game.set_process(true)
		await create_timer(0.12).timeout
		await save(viewport, "%dx%d-clear" % [dimensions.x, dimensions.y])
		await create_timer(0.5).timeout
		if game.rules.lines != 4: failures.append("four line clear failed")
		await save(viewport, "%dx%d-after" % [dimensions.x, dimensions.y])
		game._mode_menu()
		await settle()
		await save(viewport, "%dx%d-modes" % [dimensions.x, dimensions.y])
		for child in game.get_children():
			if child is GameMenu: child.close()
		await settle()
		game.mode = 2
		game.elapsed = 119.95
		await create_timer(0.2).timeout
		await settle()
		if not game.round_over: failures.append("timed finish failed")
		await save(viewport, "%dx%d-result" % [dimensions.x, dimensions.y])
		for child in game.get_children():
			if child is GameMenu: child.close()
		await settle()
	var current: TetrisArcadeGame = app.screen
	current.new_round()
	current._start()
	current._hold()
	current._direction(Vector2i.RIGHT)
	current.elapsed = 42.5
	current.set_process(false)
	var saved: Dictionary = current.session.snapshot(current)
	press(current.get_node("NavigationSurface/NavigationBar/NavigateBack"), true)
	press(current.get_node("NavigationSurface/NavigationBar/NavigateBack"), false)
	await settle()
	app.open_game("tetris")
	await settle()
	current = app.screen
	if not current.resumed or current.running or current.session.snapshot(current) != saved: failures.append("return/resume changed round")
	await save(viewport, "resumed")
	press(current.start_button, true)
	press(current.start_button, false)
	if not current.running: failures.append("resume tap did not start")
	current.new_round()
	current.rules.cells.fill(0)
	for y in range(2, 20):
		for x in range(9): current.rules.cells[y * 10 + x] = (x + y) % 7 + 1
	current.rules.kind = 1
	current.rules.piece.assign(ClassicTetrisRules.SHAPES[1])
	current.rules.origin = Vector2i(3, 0)
	current._refresh()
	await save(viewport, "dense")
	press(current.controls.get_child(7), true)
	press(current.controls.get_child(7), false)
	await create_timer(0.6).timeout
	await settle()
	if not current.round_over: failures.append("top-out did not finish")
	await save(viewport, "topout")
	print("TETRIS RENDER/INPUT: ", "PASS" if failures.is_empty() else failures)
	viewport.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArcadeProgress.storage_path))
	quit(0 if failures.is_empty() else 1)

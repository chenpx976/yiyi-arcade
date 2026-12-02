class_name TestRotationPlaythrough
extends GdUnitTestSuite

func before() -> void:
	ArcadeProgress.storage_path = "user://test_rotation_playthrough.cfg"

func before_test() -> void:
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("test_rotation_playthrough_session_"):
			DirAccess.remove_absolute("user://" + file)

func after() -> void:
	get_tree().paused = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArcadeProgress.storage_path))
	ArcadeProgress.storage_path = "user://arcade_progress.cfg"

func make_app(dimensions: Vector2i = Vector2i(390, 844)) -> Control:
	var viewport := auto_free(SubViewport.new()) as SubViewport
	viewport.size = dimensions
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.world_2d = World2D.new()
	add_child(viewport)
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	viewport.add_child(app)
	for _i in range(6):
		await get_tree().process_frame
	return app

func touch(point: Vector2, pressed: bool, index: int = 0) -> InputEventScreenTouch:
	var event := InputEventScreenTouch.new()
	event.position = point
	event.pressed = pressed
	event.index = index
	return event

func gesture(board: BoardCanvas, from: Vector2, to: Vector2) -> void:
	var viewport := board.get_viewport()
	var start := board.global_position + from * board.size
	var finish := board.global_position + to * board.size
	viewport.push_input(touch(start, true), true)
	if start != finish:
		var event := InputEventScreenDrag.new()
		event.position = finish
		event.relative = finish - start
		event.index = 0
		viewport.push_input(event, true)
	viewport.push_input(touch(finish, false), true)


const SIZES := [Vector2i(390, 844), Vector2i(844, 390), Vector2i(834, 1194), Vector2i(1194, 834), Vector2i(390, 844)]

func settle() -> void:
	for _frame in range(8):
		await get_tree().process_frame

func click_button(button: Button) -> void:
	var point := button.get_global_rect().get_center()
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.pressed = pressed
		button.get_viewport().push_input(event, true)

func rotate(app: Control, dimensions: Vector2i) -> void:
	app.get_viewport().size = dimensions
	await settle()
	# Include Apple-style safe areas in both orientations.
	var landscape := dimensions.x > dimensions.y
	var inset := Vector2i(47, 0) if landscape and dimensions.y < 500 else Vector2i(0, 24)
	var end := Vector2i(47, 21) if landscape and dimensions.y < 500 else Vector2i(0, 34)
	app.apply_safe_area(Rect2i(inset, dimensions - inset - end), dimensions)
	await settle()
	var game: ArcadeGame = app.screen
	var bounds := Rect2(Vector2(inset), Vector2(dimensions - inset - end))
	assert_bool(bounds.encloses(game.board.get_global_rect())).is_true()
	for child in game.controls.get_children():
		if child is Button and child.visible:
			assert_bool(bounds.encloses(child.get_global_rect())).is_true()
			assert_float(child.size.y).is_greater_equal(44.0)
			assert_float(child.size.x).is_greater_equal(44.0)

func test_both_chess_games_play_and_undo_after_every_rotation() -> void:
	var app := await make_app()
	for id in ["gomoku", "reversi"]:
		app.open_game(id)
		await settle()
		var game: ChessGame = app.screen
		game.confirm_moves = true
		game.ai_enabled = false
		game.muted = true
		for dimensions in SIZES:
			await rotate(app, dimensions)
			var index: int = game.rules.legal_moves(game.rules.turn)[0] if game.reversi else 112
			var point: Vector2 = game.board.point_at(index) / game.board.size
			gesture(game.board, point, point)
			assert_int(game.selected).is_equal(index)
			click_button(game.confirm_button)
			assert_int(game.rules.history.size()).is_equal(1)
			await snapshot(app, id, dimensions)
			click_button(game.undo_button)
			assert_int(game.rules.history.size()).is_equal(0)

func test_ludo_selection_and_launch_after_every_rotation() -> void:
	var app := await make_app()
	app.open_game("ludo")
	await settle()
	var game: LudoGame = app.screen
	game.muted = true
	for dimensions in SIZES:
		game.new_round()
		await rotate(app, dimensions)
		# Reproducible six while exercising the real roll button and animation.
		var probe := RandomNumberGenerator.new()
		for value in range(1, 200):
			probe.seed = value
			if probe.randi_range(1, 6) == 6:
				game.rules.rng.seed = value
				break
		click_button(game.roll_button)
		await get_tree().create_timer(0.7).timeout
		assert_int(game.rules.die).is_equal(6)
		var point: Vector2 = game.board.position_for(0, 0, -1) / game.board.size
		gesture(game.board, point, point)
		assert_int(game.board.selected).is_equal(0)
		gesture(game.board, point, point)
		assert_int(game.rules.planes[0][0]).is_equal(0)
		await get_tree().create_timer(0.45).timeout
		assert_bool(game.busy).is_false()
		await snapshot(app, "ludo", dimensions)

func test_merge_swipe_and_undo_after_every_rotation() -> void:
	var app := await make_app()
	app.open_game("2048")
	await settle()
	var game: Merge2048Game = app.screen
	game.muted = true
	for dimensions in SIZES:
		game.new_round()
		await rotate(app, dimensions)
		game.rules.cells.assign([2, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
		gesture(game.board, Vector2(0.8, 0.5), Vector2(0.2, 0.5))
		assert_int(game.rules.score).is_equal(4)
		await get_tree().create_timer(0.3).timeout
		await snapshot(app, "2048", dimensions)
		click_button(game.undo_button)
		assert_int(game.rules.score).is_equal(0)

func test_tap_match_selection_and_undo_after_every_rotation() -> void:
	var app := await make_app()
	app.open_game("tap_match")
	await settle()
	var game: TapMatchGame = app.screen
	game.muted = true
	for dimensions in SIZES:
		game.new_round()
		await rotate(app, dimensions)
		var point: Vector2 = game.rules.tiles[game.rules.solution[0]].rect.get_center()
		gesture(game.board, point, point)
		assert_int(game.rules.tray.size()).is_equal(1)
		await get_tree().create_timer(0.25).timeout
		await snapshot(app, "tap_match", dimensions)
		click_button(game.undo_button)
		assert_int(game.rules.tray.size()).is_equal(0)

func test_snake_direction_pad_after_every_rotation() -> void:
	var app := await make_app()
	app.open_game("snake")
	await settle()
	var game: SnakeGame = app.screen
	game.muted = true
	for dimensions in SIZES:
		game.new_round()
		await rotate(app, dimensions)
		click_button(game.controls.get_child(1))
		assert_bool(game.running).is_true()
		assert_array(game.rules.queued).is_equal([Vector2i.UP])
		game._process(0.1)
		game._process(0.1)
		assert_vector(game.rules.direction).is_equal(Vector2i.UP)
		await snapshot(app, "snake", dimensions)

func test_jigsaw_drag_after_every_rotation() -> void:
	var app := await make_app()
	app.open_game("jigsaw")
	await settle()
	var game: JigsawGame = app.screen
	game.muted = true
	# A single cycle requires eight swaps, keeping this round alive for all sizes.
	game.rules.order.assign([1, 2, 3, 4, 5, 6, 7, 8, 0])
	for dimensions in SIZES:
		await rotate(app, dimensions)
		var board := game.board as JigsawBoard
		var piece := board.rules.remaining()[0]
		var origin := board.cell_rect(board.rules.order.find(board.rules.remaining()[0])).get_center() / board.size
		var target := board.target_rect()
		var unit := target.size.x / game.dimension
		var destination := (target.position + (Vector2(piece % game.dimension, piece / game.dimension) + Vector2.ONE * 0.5) * unit) / board.size
		gesture(board, origin, destination)
		assert_bool(piece in game.rules.placed).is_true()
		await snapshot(app, "jigsaw", dimensions)

func test_small_finger_jitter_is_a_tap_not_a_drag() -> void:
	var app := await make_app()
	app.open_game("jigsaw")
	await settle()
	var game: JigsawGame = app.screen
	var point: Vector2 = game.board.cell_rect(game.board.rules.order.find(game.board.rules.remaining()[0])).get_center() / game.board.size
	var piece: int = game.board.rules.remaining()[0]
	gesture(game.board, point, point + Vector2(2, 2) / game.board.size)
	assert_int(game.selected).is_equal(piece)
	assert_bool(game.status_label.text.contains("还不在这里")).is_false()

func test_resize_during_drag_cancels_even_when_board_size_is_unchanged() -> void:
	var app := await make_app()
	app.open_game("jigsaw")
	await settle()
	var game: JigsawGame = app.screen
	var board := game.board as JigsawBoard
	var viewport := app.get_viewport()
	var start := board.global_position + board.cell_rect(board.rules.order.find(board.rules.remaining()[0])).get_center()
	viewport.push_input(touch(start, true), true)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = start - Vector2(0, 40)
	drag.relative = Vector2(0, -40)
	viewport.push_input(drag, true)
	assert_bool(board.dragging).is_true()
	viewport.size = Vector2i(390, 900)
	await settle()
	assert_bool(board.dragging).is_false()
	assert_int(board.touch_id).is_equal(-1)
	viewport.push_input(touch(drag.position, false), true)
	assert_int(game.rules.placed.size()).is_equal(0)

func snapshot(app: Control, id: String, dimensions: Vector2i) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await get_tree().create_timer(0.32).timeout
	await get_tree().process_frame
	RenderingServer.force_draw()
	app.get_viewport().get_texture().get_image().save_png("/tmp/yiyi-playthrough-%s-%dx%d.png" % [id, dimensions.x, dimensions.y])

func test_resize_cancels_pending_swipe_without_starting_or_moving_game() -> void:
	var app := await make_app()
	for id in ["2048", "snake"]:
		app.get_viewport().size = Vector2i(390, 844)
		app.open_game(id)
		await settle()
		var game: ArcadeGame = app.screen
		if id == "2048":
			game.rules.cells.assign([2, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
		var start := game.board.get_global_rect().get_center()
		app.get_viewport().push_input(touch(start, true), true)
		app.get_viewport().size = Vector2i(390, 900)
		await settle()
		app.get_viewport().push_input(touch(start - Vector2(100, 0), false), true)
		if id == "2048":
			assert_int(game.rules.score).is_equal(0)
		else:
			assert_bool(game.running).is_false()

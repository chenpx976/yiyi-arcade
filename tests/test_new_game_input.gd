class_name TestNewGameInput
extends GdUnitTestSuite

func before() -> void:
	ChessGame.settings_path = "user://test_chess_input_%d.cfg" % OS.get_process_id()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ChessGame.settings_path))
	ArcadeProgress.storage_path = "user://test_new_input.cfg"

func after() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ChessGame.settings_path))
	ChessGame.settings_path = "user://chess_settings.cfg"
	get_tree().paused = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArcadeProgress.storage_path))
	ArcadeProgress.storage_path = "user://arcade_progress.cfg"

func before_test() -> void:
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("test_new_input_session_"):
			DirAccess.remove_absolute("user://" + file)

func make_app(dimensions: Vector2i = Vector2i(390, 844)) -> Control:
	var viewport := auto_free(SubViewport.new()) as SubViewport
	viewport.size = dimensions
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

func test_2048_native_swipe_moves_once_and_does_not_scroll_page() -> void:
	var app := await make_app()
	app.open_game("2048")
	await get_tree().create_timer(0.1).timeout
	var game: Merge2048Game = app.screen
	game.muted = true
	game.rules.cells = [2, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	gesture(game.board, Vector2(0.8, 0.5), Vector2(0.2, 0.5))
	assert_int(game.rules.score).is_equal(4)
	assert_int(game.rules.cells[0]).is_equal(4)
	assert_int(game.get_node("PageScroll").scroll_vertical).is_equal(0)
	gesture(game.board, Vector2(0.8, 0.5), Vector2(0.2, 0.5))
	assert_int(game.rules.score).is_equal(4)

func test_jigsaw_native_drag_snaps_correct_piece() -> void:
	var app := await make_app()
	app.open_game("jigsaw")
	await get_tree().create_timer(0.1).timeout
	var game: JigsawGame = app.screen
	game.muted = true
	var board := game.board as JigsawBoard
	var piece := board.rules.remaining()[0]
	var origin := board.cell_rect(board.rules.order.find(board.rules.remaining()[0])).get_center() / board.size
	var target := board.target_rect()
	var cell := target.size.x / game.dimension
	var destination := (target.position + (Vector2(piece % game.dimension, piece / game.dimension) + Vector2.ONE * 0.5) * cell) / board.size
	gesture(board, origin, destination)
	assert_bool(piece in game.rules.placed).is_true()
	assert_int(game.rules.moves).is_equal(1)
	assert_bool(board.dragging).is_false()

func test_chess_requires_confirm_and_resize_preserves_selected_position() -> void:
	var app := await make_app()
	app.open_game("gomoku")
	await get_tree().create_timer(0.1).timeout
	var game: ChessGame = app.screen
	game.confirm_moves = true
	game.muted = true
	game.ai_enabled = false
	gesture(game.board, Vector2(0.5, 0.5), Vector2(0.5, 0.5))
	assert_int(game.selected).is_equal(112)
	assert_int(game.rules.history.size()).is_equal(0)
	app.get_viewport().size = Vector2i(1194, 834)
	await get_tree().create_timer(0.1).timeout
	game._confirm()
	assert_int(game.rules.cells[112]).is_equal(1)
	assert_int(game.rules.history.size()).is_equal(1)

func test_tap_match_tap_adds_one_tile_and_blocks_covered_tile() -> void:
	var app := await make_app()
	app.open_game("tap_match")
	await get_tree().create_timer(0.1).timeout
	var game: TapMatchGame = app.screen
	game.muted = true
	var index := game.rules.solution[0]
	var point: Vector2 = game.rules.tiles[index].rect.get_center()
	gesture(game.board, point, point)
	assert_int(game.rules.tray.size()).is_equal(1)
	assert_bool(game.rules.tiles[index].removed).is_true()
	assert_bool(game.rules.select(0)).is_false()

func test_new_games_resize_preserves_round_and_pause_stops_snake() -> void:
	var app := await make_app()
	for id in ["ludo", "2048", "tap_match", "snake", "jigsaw", "reversi"]:
		app.open_game(id)
		await get_tree().create_timer(0.05).timeout
		var game: ArcadeGame = app.screen
		game.muted = true
		var serial := game.round_serial
		app.get_viewport().size = Vector2i(834, 1194)
		await get_tree().create_timer(0.05).timeout
		app.get_viewport().size = Vector2i(507, 834)
		await get_tree().create_timer(0.05).timeout
		assert_int(game.round_serial).is_equal(serial)
	app.open_game("snake")
	await get_tree().create_timer(0.1).timeout
	var snake: SnakeGame = app.screen
	snake._start()
	snake.pause_game()
	var previous := snake.rules.body.duplicate()
	await get_tree().create_timer(0.25).timeout
	assert_array(snake.rules.body).is_equal(previous)
	var menu := snake.get_child(snake.get_child_count() - 1) as GameMenu
	menu.close()

func test_ludo_moving_locks_controls_and_restart_invalidates_animation() -> void:
	var app := await make_app()
	app.open_game("ludo")
	await get_tree().create_timer(0.1).timeout
	var game: LudoGame = app.screen
	game.muted = true
	game.rules.roll(6)
	game._choose(0)
	assert_bool(game.busy).is_true()
	assert_bool(game.roll_button.disabled).is_true()
	game.new_round()
	await get_tree().create_timer(0.5).timeout
	assert_bool(game.busy).is_false()
	assert_int(game.rules.planes[0][0]).is_equal(-1)

func test_canceled_jigsaw_drag_does_not_snap_or_leave_floating_piece() -> void:
	var app := await make_app()
	app.open_game("jigsaw")
	await get_tree().create_timer(0.1).timeout
	var game: JigsawGame = app.screen
	var board := game.board as JigsawBoard
	var start := board.global_position + board.cell_rect(board.rules.order.find(board.rules.remaining()[0])).get_center()
	var viewport := app.get_viewport()
	viewport.push_input(touch(start, true), true)
	var drag := InputEventScreenDrag.new()
	drag.position = start - Vector2(0, 80)
	drag.relative = Vector2(0, -80)
	drag.index = 0
	viewport.push_input(drag, true)
	assert_bool(board.dragging).is_true()
	var cancel := touch(drag.position, false)
	cancel.canceled = true
	viewport.push_input(cancel, true)
	assert_bool(board.dragging).is_false()
	assert_int(game.rules.placed.size()).is_equal(0)
	assert_int(board.touch_id).is_equal(-1)

func test_chess_confirmation_retargets_and_second_tap_commits_once() -> void:
	var app := await make_app()
	for id in ["gomoku", "reversi"]:
		app.open_game(id)
		await get_tree().create_timer(0.1).timeout
		var game: ChessGame = app.screen
		game.muted = true
		game.ai_enabled = false
		game.confirm_moves = true
		var first := 19 if game.reversi else 112
		var second := 26 if game.reversi else 113
		var point: Vector2 = game.board.point_at(first) / game.board.size
		gesture(game.board, point, point)
		assert_int(game.rules.history.size()).is_equal(0)
		point = game.board.point_at(second) / game.board.size
		gesture(game.board, point, point)
		assert_int(game.selected).is_equal(second)
		assert_int(game.rules.history.size()).is_equal(0)
		gesture(game.board, point, point)
		assert_int(game.rules.history.size()).is_equal(1)
		assert_int(game.rules.cells[second]).is_equal(1)
		assert_int(game.selected).is_equal(-1)
		game._undo()
		assert_int(game.rules.history.size()).is_equal(0)

func test_chess_direct_tap_drag_hint_and_turn_guard() -> void:
	var app := await make_app()
	app.open_game("gomoku")
	await get_tree().create_timer(0.1).timeout
	var game: ChessGame = app.screen
	game.muted = true
	game.confirm_moves = false
	gesture(game.board, Vector2(0.3, 0.5), Vector2(0.5, 0.5))
	assert_int(game.rules.history.size()).is_equal(0)
	game._hint()
	assert_int(game.rules.history.size()).is_equal(0)
	assert_int(game.selected).is_greater_equal(0)
	var point: Vector2 = game.board.point_at(game.selected) / game.board.size
	gesture(game.board, point, point)
	assert_int(game.rules.history.size()).is_equal(1)
	gesture(game.board, Vector2(0.1, 0.1), Vector2(0.1, 0.1))
	assert_int(game.rules.history.size()).is_equal(1)

func test_chess_mode_persists_per_game_without_restarting_or_committing() -> void:
	var app := await make_app()
	app.open_game("gomoku")
	await get_tree().create_timer(0.1).timeout
	var game: ChessGame = app.screen
	game.muted = true
	game.ai_enabled = false
	game._play(112)
	game._select(game.board.point_at(113) / game.board.size)
	var serial := game.round_serial
	game._set_placement_mode(true)
	assert_int(game.selected).is_equal(-1)
	assert_int(game.rules.history.size()).is_equal(1)
	assert_int(game.round_serial).is_equal(serial)
	app.open_game("reversi")
	await get_tree().create_timer(0.1).timeout
	game = app.screen
	game._set_placement_mode(false)
	app.open_game("gomoku")
	await get_tree().create_timer(0.1).timeout
	game = app.screen
	assert_bool(game.confirm_moves).is_true()
	app.open_game("reversi")
	await get_tree().create_timer(0.1).timeout
	game = app.screen
	assert_bool(game.confirm_moves).is_false()

func test_chess_grid_hit_testing_matches_stones_and_keeps_edges_inside_board() -> void:
	var board := auto_free(ChessBoard.new()) as ChessBoard
	for is_reversi in [false, true]:
		board.reversi = is_reversi
		for edge in [220, 374, 720]:
			board.size = Vector2.ONE * edge
			var n := 8 if is_reversi else 15
			var radius := board.grid_rect().size.x / (n if is_reversi else n - 1) * 0.43
			for index in range(n * n):
				var point := board.point_at(index)
				assert_int(board.cell_at(point / board.size)).is_equal(index)
				assert_bool(Rect2(Vector2.ONE * radius, board.size - Vector2.ONE * radius * 2).has_point(point)).is_true()
			assert_int(board.cell_at(Vector2.ZERO)).is_equal(-1)
			assert_int(board.cell_at(Vector2.ONE)).is_equal(-1)

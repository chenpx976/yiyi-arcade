class_name TestPhoneExperience
extends GdUnitTestSuite

func before_test() -> void:
	ArcadeProgress.storage_path = "user://test_phone_experience.cfg"

func after_test() -> void:
	get_tree().paused = false
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_phone_experience_memory_campaign.cfg" + suffix))
	ArcadeProgress.storage_path = "user://arcade_progress.cfg"

func _app(dimensions: Vector2i = Vector2i(440, 956)) -> Control:
	var viewport := auto_free(SubViewport.new()) as SubViewport
	viewport.size = dimensions
	viewport.world_2d = World2D.new()
	add_child(viewport)
	var app: Control = load("res://scenes/main.tscn").instantiate()
	viewport.add_child(app)
	await _settle()
	app.apply_safe_area(Rect2i(0, 62, dimensions.x, dimensions.y - 96), dimensions)
	await _settle()
	return app

func _settle() -> void:
	for frame in range(10): await get_tree().process_frame

func test_all_eleven_games_fit_phone_safe_area_and_short_browser_viewport() -> void:
	for dimensions in [Vector2i(440, 956), Vector2i(440, 780)]:
		var app := await _app(dimensions)
		for id in LibraryStore.IDS:
			app.open_game(id)
			await _settle()
			var game: Control = app.screen
			var scroll: ScrollContainer = game.get_node("PageScroll")
			assert_float(scroll.get_child(0).get_combined_minimum_size().x).is_less_equal(float(dimensions.x))
			assert_float(game.global_position.y).is_equal(62.0)
			assert_float(game.global_position.y + game.size.y).is_less_equal(dimensions.y - 34.0)
			if game is ArcadeGame:
				assert_float(game.controls.get_global_rect().end.y).is_less_equal(dimensions.y - 34.0)
				assert_float(game.board.size.x).is_greater_equal(300)

func _swipe(surface: Control, viewport: Viewport) -> void:
	# Begin in the expanded play area above the square board.
	var origin := surface.global_position + Vector2(surface.size.x * 0.65, 12)
	for pressed in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.index = 4
		touch.position = origin if pressed else origin - Vector2(100, 0)
		touch.pressed = pressed
		viewport.push_input(touch, true)

func test_swiping_playfield_margin_controls_2048_and_snake() -> void:
	var app := await _app()
	app.open_game("2048")
	await _settle()
	var merge: Merge2048Game = app.screen
	merge.rules.cells = [0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	merge._refresh()
	assert_bool(merge.end_button.visible).is_false()
	_swipe(merge.center, app.get_viewport())
	assert_int(merge.rules.cells[0]).is_equal(2)
	assert_bool(merge.rules.previous.is_empty()).is_false()
	app.open_game("snake")
	await _settle()
	var snake: SnakeGame = app.screen
	_swipe(snake.center, app.get_viewport())
	assert_bool(snake.running).is_true()
	assert_float(snake.start_button.size.y).is_greater_equal(56)

func test_chess_preview_and_jigsaw_selection_are_explicit_without_auto_commit() -> void:
	var app := await _app()
	app.open_game("gomoku")
	await _settle()
	var chess: ChessGame = app.screen
	chess.board.dragged.emit(Vector2(0.5, 0.5))
	assert_int(chess.selected).is_equal(112)
	assert_bool(chess.rules.history.is_empty()).is_true()
	assert_str(chess.confirm_button.text).contains("H8")
	app.open_game("reversi")
	await _settle()
	chess = app.screen
	chess._select(chess.board.point_at(chess.rules.legal_moves(1)[0]) / chess.board.size)
	assert_str(chess.confirm_button.text).contains("翻转 1")
	app.open_game("jigsaw")
	await _settle()
	var jigsaw: JigsawGame = app.screen
	assert_bool(jigsaw.hint_button.disabled).is_false()
	jigsaw._tap(jigsaw.board.cell_rect(jigsaw.rules.order.find(jigsaw.rules.remaining()[0])).get_center() / jigsaw.board.size)
	assert_int(jigsaw.selected).is_greater_equal(0)
	assert_str(jigsaw.status_label.text).contains("交换位置")
	assert_str(jigsaw.score_label.text).contains("0/9 片归位")
	jigsaw._preview()
	assert_bool(jigsaw.hint_button.disabled).is_true()
	jigsaw._preview()
	assert_bool(jigsaw.hint_button.disabled).is_false()

func test_fruit_preview_ludo_primary_action_and_blank_tile_taps() -> void:
	var app := await _app()
	app.open_game("watermelon")
	await _settle()
	var fruit: WatermelonGame = app.screen
	assert_int(fruit.next_preview.level).is_equal(fruit.board.next)
	fruit.restart()
	assert_int(fruit.next_preview.level).is_equal(fruit.board.next)
	app.open_game("ludo")
	await _settle()
	var ludo: LudoGame = app.screen
	assert_float(ludo.roll_button.size.x).is_greater_equal(420)
	assert_int(ludo.piece_buttons.size()).is_equal(4)
	app.open_game("tap_match")
	await _settle()
	var match_game: TapMatchGame = app.screen
	var status := match_game.status_label.text
	match_game._tap(Vector2.ZERO)
	assert_str(match_game.status_label.text).is_equal(status)
	assert_str(match_game.score_label.text).contains("剩 30 张")

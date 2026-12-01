class_name TestGameDepth
extends GdUnitTestSuite

func before() -> void:
	ArcadeProgress.storage_path = "user://test_game_depth.cfg"

func after() -> void:
	get_tree().paused = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArcadeProgress.storage_path))
	ArcadeProgress.storage_path = "user://arcade_progress.cfg"

func game_screen(id: String) -> ArcadeGame:
	var viewport := auto_free(SubViewport.new()) as SubViewport
	viewport.size = Vector2i(390, 844)
	add_child(viewport)
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	viewport.add_child(app)
	await get_tree().process_frame
	app.open_game(id)
	await get_tree().create_timer(0.08).timeout
	var game: ArcadeGame = app.screen
	game.muted = true
	return game

func test_challenge_search_preserves_board_and_blocks_immediate_win() -> void:
	var rules := GomokuRules.new()
	rules.start()
	for index in [112, 113, 97, 114, 82, 115, 67]:
		rules.play(index)
	var cells := rules.cells.duplicate()
	var history := rules.history.duplicate()
	var turn := rules.turn
	var choice := rules.best_move(3)
	assert_bool(choice in [52, 127]).is_true()
	assert_array(rules.cells).is_equal(cells)
	assert_array(rules.history).is_equal(history)
	assert_int(rules.turn).is_equal(turn)
	# Also exercise the bounded search without a forced winning/blocking move.
	rules.start()
	rules.play(112)
	cells = rules.cells.duplicate()
	rules.best_move(3)
	assert_array(rules.cells).is_equal(cells)
	assert_array(rules.history).is_equal([112])

func test_all_four_tap_levels_have_a_complete_generated_solution() -> void:
	for level in range(1, 5):
		for _sample in range(6):
			var rules := TapMatchRules.new()
			rules.start(level)
			assert_int(rules.tiles.size()).is_equal([30, 54, 54, 90][level - 1])
			for index in rules.solution.duplicate():
				assert_bool(rules.select(index)).is_true()
			assert_bool(rules.won).is_true()
			assert_int(rules.tray.size()).is_equal(0)

func test_snake_wraps_but_still_collides_with_body() -> void:
	var rules := SnakeRules.new()
	rules.start()
	rules.wrap_edges = true
	rules.body = [Vector2i(17, 8), Vector2i(16, 8), Vector2i(15, 8)]
	rules.food = Vector2i(4, 4)
	rules.step()
	assert_bool(rules.ended).is_false()
	assert_vector(rules.body[0]).is_equal(Vector2i(0, 8))
	rules.body = [Vector2i(17, 8), Vector2i(0, 8), Vector2i(0, 9), Vector2i(17, 9)]
	rules.step()
	assert_bool(rules.ended).is_true()

func test_2048_buffers_swipes_and_undo_restores_ended_board() -> void:
	var game := await game_screen("2048") as Merge2048Game
	game.set_process(false)
	game.rules.cells = [2, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	game._move(Vector2i.LEFT)
	# Undo restores the state before the queued move, which may itself merge.
	var score := game.rules.score
	var before_queued_move := game.rules.cells.duplicate()
	var expected := Merge2048Rules.new()
	expected.cells.assign(game.rules.cells)
	expected.score = game.rules.score
	expected.rng.state = game.rules.rng.state
	expected.move(Vector2i.DOWN)
	game._move(Vector2i.DOWN)
	assert_int(game.pending_moves.size()).is_equal(1)
	game.board.progress = 1
	game._process(0)
	assert_int(game.pending_moves.size()).is_equal(0)
	assert_array(game.rules.cells).is_equal(expected.cells)
	game.rules.ended = true
	game.board.progress = 1
	game._refresh()
	assert_bool(game.end_button.disabled).is_false()
	game._undo()
	assert_bool(game.rules.ended).is_false()
	assert_int(game.rules.score).is_equal(score)
	assert_array(game.rules.cells).is_equal(before_queued_move)

func test_reversi_previews_captures_without_committing() -> void:
	var game := await game_screen("reversi") as ChessGame
	game._select(game.board.point_at(19) / game.board.size)
	assert_array(game.board.preview_flips).is_equal([27])
	assert_int(game.rules.cells[27]).is_equal(2)
	assert_int(game.rules.cells[19]).is_equal(0)
	game._confirm()
	assert_int(game.rules.cells[27]).is_equal(1)

func test_ludo_board_selection_previews_then_confirms() -> void:
	var game := await game_screen("ludo") as LudoGame
	game.rules.roll(6)
	game._refresh()
	var point: Vector2 = game.board.position_for(0, 0, -1) / game.board.size
	game.board.tapped.emit(point)
	assert_int(game.board.selected).is_equal(0)
	assert_int(game.rules.planes[0][0]).is_equal(-1)
	game.board.tapped.emit(point)
	assert_int(game.rules.planes[0][0]).is_equal(0)
	assert_bool(game.busy).is_true()
	await get_tree().create_timer(0.45).timeout
	assert_bool(game.busy).is_false()

func test_jigsaw_reference_is_free_and_hint_places_a_piece() -> void:
	var game := await game_screen("jigsaw") as JigsawGame
	game._preview()
	assert_bool(game.board.preview).is_true()
	game._process(30)
	assert_bool(game.board.preview).is_true()
	assert_int(game.assists).is_equal(0)
	game._preview()
	game._hint()
	assert_int(game.rules.placed.size()).is_greater_equal(1)
	assert_int(game.assists).is_equal(1)
	game.dimension = 5
	game.new_round()
	assert_int(game.rules.remaining().size()).is_equal(25)
	assert_int(game.assists).is_equal(0)

func test_tap_loss_can_be_undone_before_final_score() -> void:
	var game := await game_screen("tap_match") as TapMatchGame
	var index := game.rules.solution[0]
	game.rules.select(index)
	game.rules.ended = true
	game.rules.won = false
	game._offer_rescue()
	var menu := game.get_child(game.get_child_count() - 1) as GameMenu
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	var rescue := col.get_child(2) as Button
	rescue.pressed.emit()
	assert_bool(game.rules.ended).is_false()
	assert_bool(game.round_over).is_false()
	assert_bool(get_tree().paused).is_false()
	assert_int(game.rules.undos).is_equal(2)
	assert_int(game.profile.value("tap_match", "played")).is_equal(0)

func test_tap_hint_avoids_immediate_overflow_and_preserves_tiles() -> void:
	var game := await game_screen("tap_match") as TapMatchGame
	game.rules.tray.assign([0, 1, 2, 3, 4, 5])
	var previous := game.rules.tiles.duplicate(true)
	game._hint()
	assert_int(game.board.hint).is_equal(-1)
	assert_array(game.rules.tiles).is_equal(previous)
	game.rules.tray.assign([0, 0, 1, 2, 3, 4])
	game._hint()
	assert_array(game.rules.tiles).is_equal(previous)

func test_snake_first_swipe_starts_and_direction_buttons_form_cross() -> void:
	var game := await game_screen("snake") as SnakeGame
	game.board.swiped.emit(Vector2i.UP)
	assert_bool(game.running).is_true()
	assert_array(game.rules.queued).is_equal([Vector2i.UP])
	assert_int(game.controls.columns).is_equal(3)
	assert_str(game.start_button.text).is_equal("暂停")

func test_play_board_and_controls_fill_available_screen() -> void:
	var game := await game_screen("gomoku")
	var app := game.get_parent().get_parent()
	# The main scene owns the safe-area wrapper and current game screen.
	while not app.has_method("open_game"):
		app = app.get_parent()
	for dimensions in [Vector2i(390, 844), Vector2i(844, 390), Vector2i(834, 1194), Vector2i(1194, 834)]:
		app.get_viewport().size = dimensions
		for id in ["gomoku", "reversi", "ludo", "2048", "tap_match", "snake", "jigsaw"]:
			app.open_game(id)
			for _frame in range(8):
				await get_tree().process_frame
			game = app.screen
			var board_rect := game.board.get_global_rect()
			var dock_rect := game.controls.get_global_rect()
			assert_float(dock_rect.end.y).is_less_equal(float(dimensions.y) + 1)
			assert_bool(game.get_node("PageScroll").get_v_scroll_bar().visible).is_false()
			if dimensions.y >= dimensions.x:
				assert_float(game.side.get_global_rect().position.y - board_rect.end.y).is_between(0.0, 12.0)
				assert_float(board_rect.get_center().y).is_equal_approx(game.center.get_global_rect().get_center().y, 1.0)
				assert_float(board_rect.end.y).is_less_equal(dock_rect.position.y)
			else:
				assert_bool(game.body.vertical).is_false()
				assert_float(board_rect.size.y).is_greater(float(dimensions.y) * 0.75)

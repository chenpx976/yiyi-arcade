class_name TestClassics
extends GdUnitTestSuite

func before_test() -> void:
	ArcadeProgress.storage_path = "user://test_classics_progress.cfg"

func after_test() -> void:
	get_tree().paused = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArcadeProgress.storage_path))
	ArcadeProgress.storage_path = "user://arcade_progress.cfg"

func test_tetris_seven_bag_rotation_and_line_clear() -> void:
	var r := ClassicTetrisRules.new()
	r.rng.seed = 321
	r.start()
	var seen: Array[int] = []
	for _i in range(7):
		seen.append(r.kind)
		r._spawn()
	seen.sort()
	assert_array(seen).is_equal([0, 1, 2, 3, 4, 5, 6])
	r.kind = 0
	r.piece.assign(ClassicTetrisRules.SHAPES[0])
	r.origin = Vector2i(3, 0)
	for x in range(10):
		if x not in [3, 4, 5, 6]: r.cells[190 + x] = 2
	r.drop()
	assert_int(r.lines).is_equal(1)
	assert_int(r.cells.count(0)).is_equal(200)
	assert_int(r.score).is_greater_equal(100)
	for _i in range(10): r.move(Vector2i.LEFT)
	r.rotate()
	assert_bool(r.fits(r.piece, r.origin)).is_true()

func test_tetris_top_out_blocks_mutation() -> void:
	var r := ClassicTetrisRules.new()
	r.start()
	r.cells.fill(1)
	r._spawn()
	assert_bool(r.ended).is_true()
	var previous := r.cells.duplicate()
	r.drop()
	r.step()
	assert_array(r.cells).is_equal(previous)

func test_mines_first_click_neighborhood_safe_and_all_safe_cells_win() -> void:
	for level in [1, 4, 8]:
		for trial in range(12):
			var r := ClassicMinesRules.new()
			r.rng.seed = trial
			r.start(level)
			var first := trial % (r.width * r.height)
			r.reveal(first)
			assert_int(r.mines.size()).is_equal(r.mine_count)
			assert_int(r.count(first)).is_equal(0)
			assert_bool(first in r.mines).is_false()
			for i in range(r.width * r.height):
				if i not in r.mines: r.reveal(i)
			assert_bool(r.won).is_true()

func test_mines_flags_prevent_reveal_and_mine_ends_round() -> void:
	var r := ClassicMinesRules.new()
	r.start()
	r.flag(0)
	assert_bool(r.reveal(0)).is_false()
	assert_bool(r.started).is_false()
	r.flag(0)
	# A known board avoids the legitimate case where the opening flood wins.
	r.started = true
	r.mines.assign([6, 8, 22])
	r.reveal(0)
	assert_bool(r.reveal(r.mines[0])).is_true()
	assert_bool(r.ended).is_true()
	assert_bool(r.won).is_false()
	assert_bool(r.flag(24)).is_false()

func test_link_two_turn_paths_and_complete_randomized_boards() -> void:
	for level in [1, 4, 8]:
		for trial in range(5):
			var r := ClassicLinkRules.new()
			r.rng.seed = trial
			r.start(level)
			var count := r.cells.size() / 2
			for _pair in range(count):
				if r.hint().is_empty(): r.shuffle_remaining()
				var pair := r.hint()
				assert_int(pair.size()).is_equal(2)
				if pair.size() != 2: break
				var route := r.connection(pair[0], pair[1])
				var turns := 0
				for i in range(1, route.size() - 1):
					if route[i] - route[i - 1] != route[i + 1] - route[i]: turns += 1
				assert_int(turns).is_less_equal(2)
				r.select(pair[0])
				assert_bool(r.select(pair[1])).is_true()
			assert_bool(r.won).is_true()

func test_link_blocked_pair_rejected_and_shuffle_conserves_pairs() -> void:
	var r := ClassicLinkRules.new()
	r.start()
	r.cells.fill(2)
	r.cells[5] = 1
	r.cells[10] = 1
	assert_array(r.connection(5, 10)).is_empty()
	var previous := r.cells.duplicate()
	previous.sort()
	r.shuffle_remaining()
	var current := r.cells.duplicate()
	current.sort()
	assert_array(current).is_equal(previous)
	assert_array(r.hint()).is_not_empty()

func test_all_eight_sokoban_levels_solve_with_legal_pushes_and_undo() -> void:
	for level in range(1, 9):
		var r := ClassicSokobanRules.new()
		r.start(level)
		assert_int(r.boxes.size()).is_equal(r.goals.size())
		for _step in range(80):
			if r.won: break
			var direction := r.hint()
			assert_vector(direction).is_not_equal(Vector2i.ZERO)
			if direction == Vector2i.ZERO: break
			var previous := r.boxes.duplicate()
			var player := r.player
			assert_bool(r.move(direction)).is_true()
			assert_bool(r.undo()).is_true()
			assert_array(r.boxes).is_equal(previous)
			assert_int(r.player).is_equal(player)
			r.move(direction)
		assert_bool(r.won).is_true()

func test_sokoban_cannot_push_two_boxes_or_through_wall() -> void:
	var r := ClassicSokobanRules.new()
	r.start(2)
	r.player = 19
	r.boxes.assign([20, 21])
	assert_bool(r.move(Vector2i.RIGHT)).is_false()
	r.player = 7
	assert_bool(r.move(Vector2i.UP)).is_false()
	assert_int(r.moves).is_equal(0)

func test_bubble_matching_drops_unanchored_and_single_shot_is_locked() -> void:
	var r := ClassicBubbleRules.new()
	r.start()
	r.cells.fill(0)
	r.cells[0] = 1
	r.cells[1] = 1
	r.cells[8] = 2
	r.current = 1
	r.place(2)
	assert_bool(r.won).is_true()
	assert_int(r.score).is_equal(50)
	r.start()
	assert_bool(r.shoot(Vector2(0, 300))).is_true()
	assert_bool(r.shoot(Vector2(200, 0))).is_false()
	for _i in range(300):
		r.step(0.016)
		if not r.flying: break
	assert_bool(r.flying).is_false()
	assert_bool(r.ended).is_false()

func test_bubble_five_misses_advance_ceiling_and_preserve_grid_parity() -> void:
	var r := ClassicBubbleRules.new()
	r.start()
	r.cells.fill(0)
	r.cells[0] = 1
	r.current = 2
	r.misses = 4
	r.place(8)
	assert_int(r.cells[16]).is_equal(1)
	assert_int(r.cells[24]).is_equal(2)
	assert_int(r.misses).is_equal(0)

func test_breakout_collision_paddle_and_life_loss() -> void:
	var r := ClassicBreakoutRules.new()
	r.start()
	r.bricks.assign([Rect2(150, 100, 60, 20)])
	r.colors.assign([0])
	r.hp.assign([1])
	r.kinds.assign([1])
	r.ball = Vector2(180, 145)
	r.velocity = Vector2(0, -300)
	r.flying = true
	r.step(0.1)
	assert_bool(r.won).is_true()
	assert_int(r.score).is_equal(25)
	r.start()
	r.launch()
	r.ball = Vector2(200, 420)
	r.velocity = Vector2(0, 260)
	r.step(0.04)
	assert_float(r.velocity.y).is_less(0)
	for _i in range(3):
		r.launch()
		r.ball = Vector2(10, 475)
		r.velocity = Vector2(0, 300)
		r.step(0.05)
	assert_int(r.lives).is_equal(0)
	assert_bool(r.ended).is_true()
	assert_bool(r.won).is_false()

func test_mole_no_double_hits_and_expiry_ends_round() -> void:
	var r := ClassicMoleRules.new()
	r.start()
	r.step(5)
	assert_float(r.remaining).is_equal(18.0)
	r.running = true
	r.step(0.3)
	r.step(0.15)
	# The opening now gives 0.65 seconds to read the board, then a rise window.
	assert_int(r.active.count(0.0)).is_equal(9)
	r.step(0.25)
	r.step(0.2)
	var index := -1
	for i in range(9):
		if r.active[i] > 0: index = i
	assert_bool(r.hit(index)).is_true()
	assert_bool(r.hit(index)).is_false()
	assert_int(r.hits).is_equal(1)
	r.step(30)
	assert_bool(r.ended).is_true()
	assert_bool(r.hit(index)).is_false()

func test_spot_exact_differences_unique_hits_and_new_round_reset() -> void:
	var r := ClassicSpotRules.new()
	for level in range(1, 9):
		r.start(level)
		for i in range(12):
			assert_bool(r.base[i] != r.changed[i]).is_equal(i in r.differences)
		for i in r.differences:
			assert_bool(r.select(i)).is_true()
			assert_bool(r.select(i)).is_false()
		assert_bool(r.won).is_true()
		r.start(level)
		assert_array(r.found).is_empty()

func _game(id: String, dimensions: Vector2i = Vector2i(440, 780)) -> ArcadeGame:
	var viewport := auto_free(SubViewport.new()) as SubViewport
	viewport.size = dimensions
	add_child(viewport)
	var game: ArcadeGame = MinesArcadeGame.new() if id == "mines" else ClassicGame.new()
	game.game_id = id
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport.add_child(game)
	for _i in range(8): await get_tree().process_frame
	return game

func _touch(game: ClassicGame, index: int, canceled: bool = false) -> void:
	var at: Vector2 = game.board.global_position + game.board.point_at(index) * game.board.size
	for pressed in [true, false]:
		var event := InputEventScreenTouch.new()
		event.index = 0
		event.position = at
		event.pressed = pressed
		event.canceled = canceled and not pressed
		game.get_viewport().push_input(event, true)

func test_touch_cancel_and_real_tap_complete_spot_without_double_count() -> void:
	var game := await _game("spot")
	var index: int = game.rules.differences[0]
	_touch(game, index, true)
	assert_array(game.rules.found).is_empty()
	_touch(game, index)
	_touch(game, index)
	assert_int(game.rules.found.size()).is_equal(1)

func test_resize_and_pause_preserve_classic_rounds() -> void:
	var game := await _game("tetris")
	game._start()
	game._direction(Vector2i.LEFT)
	var previous: Vector2i = game.rules.origin
	game.get_viewport().size = Vector2i(320, 568)
	game.pause_game()
	await get_tree().create_timer(0.2, true).timeout
	assert_vector(game.rules.origin).is_equal(previous)
	assert_bool(get_tree().paused).is_true()
	for child in game.get_children():
		if child is GameMenu: child.close()
	await get_tree().process_frame
	assert_bool(game.running).is_true()

func test_all_classic_controls_fit_small_phone_and_have_touch_targets() -> void:
	for id in ClassicGame.CATALOG:
		var game := await _game(id, Vector2i(320, 568))
		assert_float(game.controls.get_global_rect().end.y).is_less_equal(568.0)
		assert_float(game.board.size.x).is_greater_equal(220)
		for control in game.controls.get_children():
			if control is Button and control.visible:
				assert_float(control.size.y).is_greater_equal(44)
				assert_float(control.size.x).is_greater_equal(44)

func test_bubble_drag_cancel_second_finger_and_emulated_mouse_do_not_fire() -> void:
	var game := await _game("bubble")
	var at := game.board.global_position + game.board.size * Vector2(0.5, 0.6)
	var touch := InputEventScreenTouch.new()
	touch.position = at
	touch.index = 0
	touch.pressed = true
	game.get_viewport().push_input(touch, true)
	touch = touch.duplicate()
	touch.index = 1
	game.get_viewport().push_input(touch, true)
	touch = touch.duplicate()
	touch.pressed = false
	game.get_viewport().push_input(touch, true)
	assert_bool(game.rules.flying).is_false()
	touch = touch.duplicate()
	touch.index = 0
	touch.canceled = true
	game.get_viewport().push_input(touch, true)
	assert_bool(game.rules.flying).is_false()
	for pressed in [true, false]:
		var mouse := InputEventMouseButton.new()
		mouse.device = -1
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.position = at
		mouse.pressed = pressed
		game.get_viewport().push_input(mouse, true)
	assert_bool(game.rules.flying).is_false()

func test_restart_cancels_deferred_result_and_resets_timed_game() -> void:
	var game := await _game("mole")
	game._start()
	game.rules.remaining = 0.01
	game._process(0.1)
	assert_bool(game.round_over).is_true()
	game.new_round()
	await get_tree().process_frame
	assert_bool(game.round_over).is_false()
	assert_bool(game.rules.running).is_false()
	assert_float(game.rules.remaining).is_equal(18.0)
	assert_bool(get_tree().paused).is_false()
	for child in game.get_children(): assert_bool(child is GameMenu).is_false()

func test_short_safe_area_grid_targets_and_resize_preserve_state() -> void:
	for id in ["sokoban", "link", "mines", "spot"]:
		var game := await _game(id, Vector2i(320, 472))
		if id == "mines": game.mode = 2
		else: game.level = 8
		game.new_round()
		for _i in range(8): await get_tree().process_frame
		assert_float(game.controls.get_global_rect().end.y).is_less_equal(472.0)
		assert_float(game.controls.get_global_rect().end.x).is_less_equal(320.0)
		for button in game.controls.get_children():
			if button.visible:
				assert_float(button.size.x).is_greater_equal(44)
				assert_float(button.size.y).is_greater_equal(44)
		if id in ["sokoban", "link", "mines"]:
			var first: Vector2 = game.board.point_at(0) * game.board.size
			var second: Vector2 = game.board.point_at(1) * game.board.size
			assert_float(second.x - first.x).is_greater_equal(44)
		var serial := game.round_serial
		game.get_viewport().size = Vector2i(440, 780)
		for _i in range(12): await get_tree().process_frame
		assert_int(game.round_serial).is_equal(serial)
		assert_float(game.board.size.x).is_greater_equal(400)

func test_breakout_small_drag_responds_without_launching() -> void:
	var game := await _game("breakout")
	var at := game.board.global_position + game.board.size * Vector2(0.5, 0.8)
	var touch := InputEventScreenTouch.new()
	touch.position = at
	touch.pressed = true
	game.get_viewport().push_input(touch, true)
	var drag := InputEventScreenDrag.new()
	drag.position = at + Vector2(6, 0)
	game.get_viewport().push_input(drag, true)
	assert_float(game.rules.paddle).is_greater(200)
	touch.position = drag.position
	touch.pressed = false
	game.get_viewport().push_input(touch, true)
	assert_bool(game.rules.flying).is_false()

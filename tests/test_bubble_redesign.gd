extends GdUnitTestSuite
const Rules = preload("res://scripts/rules/classic_bubble_rules.gd")

func test_preview_and_flight_agree_for_all_angles_and_levels() -> void:
	for level in range(1, 9):
		for degrees in range(-75, 76, 5):
			var r := Rules.new()
			r.campaign = true
			r.start(level)
			var target := r.LAUNCH + Vector2(sin(deg_to_rad(degrees)), -cos(deg_to_rad(degrees))) * 400
			var trace := r.trace(target)
			assert_bool(r.shoot(target)).is_true()
			assert_bool(r.shoot(target)).is_false()
			r.step(10)
			assert_bool(r.flying).is_false()
			assert_int(r.last_slot).is_equal(trace.slot)
			assert_int(r.shots_used).is_equal(1)

func test_three_color_match_separates_pop_and_drop() -> void:
	var r := Rules.new()
	r.start()
	r.cells.fill(0)
	r.cells[0] = 1
	r.cells[1] = 1
	r.cells[8] = 2
	r.current = 1
	r.targets.assign([8])
	r.place(2)
	assert_bool(r.won).is_true()
	assert_int(r.last_pop.size()).is_equal(3)
	assert_int(r.last_drop.size()).is_equal(1)
	assert_int(r.rescued).is_equal(1)
	assert_int(r.score).is_equal(50)

func test_layout_targets_connected_and_colors_stay_classic() -> void:
	for level in range(1, 9):
		var r := Rules.new()
		r.start(level)
		var anchored: Array[int] = []
		for i in range(8):
			if r.cells[i] > 0: anchored.append_array(r.connected(i, 0))
		for i in range(r.cells.size()):
			assert_int(r.cells[i]).is_between(0, 3)
			if r.cells[i] > 0: assert_bool(i in anchored).is_true()
		for i in r.targets: assert_int(r.cells[i]).is_greater(0)

func test_finite_ammo_retry_is_deterministic_and_cancels_flight() -> void:
	var r := Rules.new()
	r.campaign = true
	r.start(8)
	var initial := r.cells.duplicate()
	var color := r.current
	r.shots_left = 1
	r.shoot(Vector2(30, 300))
	r.step(10)
	assert_bool(r.ended).is_true()
	r.start(8)
	assert_bool(r.flying).is_false()
	assert_bool(r.ended).is_false()
	assert_array(r.cells).is_equal(initial)
	assert_int(r.current).is_equal(color)

func test_large_delta_and_fine_steps_have_identical_outcome() -> void:
	for degrees in [-74, -35, 0, 35, 74]:
		var a := Rules.new()
		var b := Rules.new()
		a.start(4)
		b.start(4)
		var target := a.LAUNCH + Vector2(sin(deg_to_rad(degrees)), -cos(deg_to_rad(degrees))) * 400
		a.shoot(target)
		b.shoot(target)
		a.step(8)
		for i in range(1000): b.step(0.008)
		assert_array(a.cells).is_equal(b.cells)
		assert_int(a.score).is_equal(b.score)

func test_ui_cancel_emulated_mouse_pause_and_restart() -> void:
	ArcadeProgress.storage_path = "user://test_bubble_redesign.cfg"
	var viewport := auto_free(SubViewport.new()) as SubViewport
	viewport.size = Vector2i(320, 568)
	add_child(viewport)
	var game := preload("res://scripts/games/bubble_arcade_game.gd").new()
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport.add_child(game)
	for i in range(12): await get_tree().process_frame
	var at: Vector2 = game.board.global_position + game.board.size * Vector2(0.5, 0.5)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.device = -1
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.pressed = down
		viewport.push_input(event, true)
	assert_int(game.rules.shots_used).is_equal(0)
	game._fire(Vector2(170, 150))
	assert_str(game.phase).is_equal("flight")
	game.pause_game()
	var ball: Vector2 = game.rules.ball
	await get_tree().create_timer(0.05, true).timeout
	assert_vector(game.rules.ball).is_equal(ball)
	for child in game.get_children():
		if child is GameMenu: child.close()
	game.new_round()
	assert_str(game.phase).is_equal("aim")
	assert_bool(game.rules.flying).is_false()
	assert_int(game.rules.shots_used).is_equal(0)
	assert_float(game.swap_button.size.y).is_greater_equal(44)
	get_tree().paused = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArcadeProgress.storage_path))
	ArcadeProgress.storage_path = "user://arcade_progress.cfg"

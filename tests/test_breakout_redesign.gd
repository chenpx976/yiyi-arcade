extends GdUnitTestSuite
const Rules = preload("res://scripts/rules/classic_breakout_rules.gd")

func test_layouts_and_steel_exclusion() -> void:
	var signatures: Array[String] = []
	for level in range(1, 9):
		var r := Rules.new()
		r.start(level)
		assert_int(r.remaining()).is_greater(15)
		assert_int(r.remaining()).is_equal(r.kinds.size() - r.kinds.count(4))
		assert_bool(str(r.bricks) in signatures).is_false()
		signatures.append(str(r.bricks))

func test_armor_resolves_once_and_does_not_trap_ball() -> void:
	var r := Rules.new()
	r.start()
	r.bricks.assign([Rect2(170, 150, 60, 23)])
	r.kinds.assign([2]); r.hp.assign([2]); r.colors.assign([0])
	r.ball = Vector2(200, 190); r.velocity = Vector2(0, -300); r.flying = true
	r.step(0.1)
	assert_int(r.hp[0]).is_equal(1)
	assert_float(r.velocity.y).is_greater(0)
	r.step(0.1)
	assert_int(r.hp[0]).is_equal(1)

func test_paddle_edge_angle_and_center_return() -> void:
	for offset in [-38.0, 0.0, 38.0]:
		var r := Rules.new()
		r.start(); r.flying = true
		r.ball = Vector2(200 + offset, 418); r.velocity = Vector2(0, 300)
		r.step(0.04)
		assert_float(r.velocity.y).is_less(-100)
		if offset != 0: assert_int(signi(int(r.velocity.x))).is_equal(signi(int(offset)))
		else: assert_float(absf(r.velocity.x)).is_less(r.speed * 0.15)

func test_explosion_damage_and_steel_survives() -> void:
	var r := Rules.new()
	r.start()
	r.bricks.assign([Rect2(100, 100, 40, 20), Rect2(145, 100, 40, 20), Rect2(100, 125, 40, 20)])
	r.kinds.assign([3, 2, 4]); r.hp.assign([1, 2, 1]); r.colors.assign([0, 0, 0])
	r._hit(0)
	assert_int(r.bricks.size()).is_equal(2)
	assert_int(r.hp[0]).is_equal(1)
	assert_int(r.kinds[1]).is_equal(4)
	assert_int(r.remaining()).is_equal(1)

func test_power_lifetime_loss_and_restart() -> void:
	var r := Rules.new()
	r.start(); r.apply_power(0); r.apply_power(1); r.apply_power(2)
	assert_float(r.half_width()).is_equal(62.0)
	assert_float(r.current_speed()).is_less(r.speed)
	r.flying = true; r.ball = Vector2(200, 451); r.velocity = Vector2(0, 300)
	r.step(0.01)
	assert_bool(r.shield).is_false()
	assert_float(r.velocity.y).is_less(0)
	r.ball = Vector2(200, 481); r.velocity = Vector2(0, 300)
	r.step(0.01)
	assert_int(r.lives).is_equal(2)
	assert_bool(r.flying).is_false()
	r.start()
	assert_array(r.drops).is_empty()
	assert_array(r.events).is_empty()
	assert_float(r.wide_time).is_equal(0.0)

func test_long_simulation_finite_bounded_speed_and_no_wall_escape() -> void:
	var r := Rules.new()
	r.start(8); r.launch()
	for i in range(16000):
		r.aim(r.ball.x + sin(i * 0.015) * 25)
		r.step(1.0 / 120)
		if not r.flying and not r.ended: r.launch()
		if r.ended: break
		assert_bool(r.ball.is_finite()).is_true()
		assert_float(r.ball.x).is_between(7, 393)
		assert_float(r.velocity.length()).is_less_equal(410.01)
	assert_int(r.destroyed).is_greater(10)

func test_clear_ignores_remaining_steel_and_loss_ends_after_three() -> void:
	var r := Rules.new()
	r.start()
	r.bricks.assign([Rect2(170, 150, 60, 23), Rect2(10, 50, 40, 20)])
	r.kinds.assign([1, 4]); r.hp.assign([1, 1]); r.colors.assign([0, 0])
	r.ball = Vector2(200, 190); r.velocity = Vector2(0, -300); r.flying = true
	r.step(0.1)
	assert_bool(r.won).is_true()
	assert_int(r.bricks.size()).is_equal(1)
	r.start()
	for i in range(3):
		r.launch(); r.ball = Vector2(200, 481); r.velocity = Vector2(0, 300)
		r.step(0.01)
		assert_int(r.lives).is_equal(2 - i)
	assert_bool(r.ended).is_true()
	assert_bool(r.won).is_false()

func test_collect_drop_and_expire_power() -> void:
	var r := Rules.new()
	r.start()
	r.drops.append({"pos": Vector2(200, 418), "kind": 0})
	r.step(0.1)
	assert_array(r.drops).is_empty()
	assert_float(r.wide_time).is_equal(14.0)
	for i in range(141): r.step(0.1)
	assert_float(r.half_width()).is_equal(43.0)

func test_touch_cancel_and_simulated_mouse_do_not_launch() -> void:
	ArcadeProgress.storage_path = "user://test_breakout_redesign.cfg"
	var viewport := auto_free(SubViewport.new()) as SubViewport
	viewport.size = Vector2i(320, 568)
	add_child(viewport)
	var game := preload("res://scripts/games/breakout_arcade_game.gd").new()
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport.add_child(game)
	for i in range(12): await get_tree().process_frame
	game.set_physics_process(false)
	var at := game.board.get_global_rect().get_center()
	var touch := InputEventScreenTouch.new()
	touch.pressed = true; touch.position = at
	viewport.push_input(touch, true)
	touch = InputEventScreenTouch.new()
	touch.pressed = false; touch.canceled = true; touch.position = at
	viewport.push_input(touch, true)
	assert_bool(game.rules.flying).is_false()
	var mouse := InputEventMouseButton.new()
	mouse.device = -1; mouse.button_index = MOUSE_BUTTON_LEFT; mouse.pressed = true
	game.board._gui_input(mouse)
	mouse.pressed = false
	game.board._gui_input(mouse)
	assert_bool(game.rules.flying).is_false()
	assert_int(game.board.touch_id).is_equal(-1)
	ArcadeProgress.storage_path = "user://arcade_progress.cfg"

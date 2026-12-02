class_name TestDice
extends GdUnitTestSuite

var original_progress_path := ""

func before() -> void:
	original_progress_path = ArcadeProgress.storage_path
	ArcadeProgress.storage_path = "user://test_dice_progress.cfg"

func before_test() -> void:
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("test_dice_progress"):
			DirAccess.remove_absolute("user://" + file)

func after() -> void:
	ArcadeProgress.storage_path = original_progress_path

func arm(detector: ShakeDetector) -> void:
	for _i in range(100):
		detector.sample(Vector3(0, 9.81, 0), Vector3.ZERO, 0.01)

func test_rotation_and_single_impulse_do_not_roll() -> void:
	var detector := ShakeDetector.new()
	detector.reset()
	arm(detector)
	for i in range(120):
		var angle := i * PI / 120
		assert_bool(detector.sample(Vector3(sin(angle), cos(angle), 0) * 9.81, Vector3(0, 1.0, 0), 0.01)).is_false()
	assert_bool(detector.sample(Vector3(0, 22, 0), Vector3.ZERO, 0.02)).is_false()
	for _i in range(80):
		assert_bool(detector.sample(Vector3(0, 9.81, 0), Vector3.ZERO, 0.01)).is_false()

func test_gyro_back_and_forth_triggers_once_until_rest() -> void:
	var detector := ShakeDetector.new()
	detector.reset()
	arm(detector)
	assert_bool(detector.sample(Vector3.ZERO, Vector3(5, 0, 0), 0.05)).is_false()
	assert_bool(detector.sample(Vector3.ZERO, Vector3(-5, 0, 0), 0.05)).is_true()
	for i in range(100):
		assert_bool(detector.sample(Vector3.ZERO, Vector3(5 if i % 2 == 0 else -5, 0, 0), 0.02)).is_false()
	arm(detector)
	assert_bool(detector.sample(Vector3.ZERO, Vector3(5, 0, 0), 0.05)).is_false()
	assert_bool(detector.sample(Vector3.ZERO, Vector3(-5, 0, 0), 0.05)).is_true()

func test_accelerometer_only_shake_and_no_sensor_fallback() -> void:
	var detector := ShakeDetector.new()
	detector.reset()
	arm(detector)
	assert_bool(detector.sample(Vector3(0, 22, 0), Vector3.ZERO, 0.05)).is_false()
	assert_bool(detector.sample(Vector3(0, 9.81, 0), Vector3.ZERO, 0.05)).is_false()
	assert_bool(detector.sample(Vector3(0, 22, 0), Vector3.ZERO, 0.05)).is_true()
	for _i in range(200):
		assert_bool(detector.sample(Vector3.ZERO, Vector3.ZERO, 0.01)).is_false()

func make_game() -> DiceGame:
	var viewport := auto_free(SubViewport.new()) as SubViewport
	viewport.size = Vector2i(390, 844)
	add_child(viewport)
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	app.store.file_path = "user://test_dice_library.cfg"
	viewport.add_child(app)
	app.open_game("dice")
	await get_tree().process_frame
	var game: DiceGame = app.screen
	game.muted = true
	return game


func wait_until_settled(game: DiceGame) -> void:
	for _frame in range(1250):
		await get_tree().physics_frame
		if not game.rolling:
			break
	assert_bool(game.rolling).is_false()

func test_real_physics_settles_and_scores_only_the_upward_face() -> void:
	var game := await make_game()
	for count in [1, 2, 3]:
		game.count = count
		game.new_round()
		await get_tree().physics_frame
		game.board.physics.rng.seed = 1
		game.roll()
		for die in game.board.physics.bodies:
			assert_float(die.angular_velocity.length()).is_greater_equal(23.9)
		game.roll()
		assert_bool(game.rolling).is_true()
		game._process(100) # Wall-clock processing cannot manufacture a result.
		assert_int(game.history.size()).is_equal(0)
		await wait_until_settled(game)
		assert_bool(game.has_result).is_true()
		assert_float(game.board.physics.age).is_less(6.0)
		assert_int(game.history.size()).is_equal(1)
		assert_int(game.board.physics.floor_hits).is_greater(0)
		for i in range(count):
			var body: RigidBody3D = game.board.physics.bodies[i]
			assert_int(game.values[i]).is_equal(DicePhysics.upward_face(body.basis))
			assert_float(body.position.y).is_between(DicePhysics.EDGE * 0.5 - 0.03, DicePhysics.EDGE * 0.5 + 0.03)
			assert_float(body.linear_velocity.length()).is_less(0.05)
			assert_float(body.angular_velocity.length()).is_less(0.08)
		if count == 3:
			assert_int(game.board.physics.dice_hits).is_greater(0)

func test_wall_collision_and_floor_bounce_are_real() -> void:
	var game := await make_game()
	game.board.physics.rng.seed = 2
	game.roll()
	var body: RigidBody3D = game.board.physics.bodies[0]
	body.position = Vector3(1.8, 1.1, 0)
	body.linear_velocity = Vector3(4, -0.2, 0)
	body.angular_velocity = Vector3(3, 1, 4)
	var fell := false
	var bounced := false
	for _frame in range(600):
		await get_tree().physics_frame
		fell = fell or body.linear_velocity.y < -0.5
		bounced = bounced or (fell and body.linear_velocity.y > 0.3)
		if not game.rolling:
			break
	assert_int(game.board.physics.wall_hits).is_greater(0)
	assert_bool(bounced).is_true()
	assert_float(absf(body.position.x)).is_less(2.7)

func test_pause_rotation_and_restart_preserve_or_cancel_physics() -> void:
	var game := await make_game()
	game.roll()
	await get_tree().create_timer(0.2).timeout
	game.pause_game()
	var body: RigidBody3D = game.board.physics.bodies[0]
	var transform := body.transform
	await get_tree().create_timer(0.15).timeout
	assert_bool(body.transform.is_equal_approx(transform)).is_true()
	for dimensions in [Vector2i(844, 390), Vector2i(834, 1194), Vector2i(1194, 834), Vector2i(390, 844)]:
		game.get_viewport().size = dimensions
		for _frame in range(8):
			await get_tree().process_frame
		assert_bool(body.transform.is_equal_approx(transform)).is_true()
		assert_float(game.controls.get_global_rect().end.y).is_less_equal(float(dimensions.y))
	var menu := game.get_child(game.get_child_count() - 1) as GameMenu
	menu.close()
	game.new_round()
	await get_tree().create_timer(1).timeout
	assert_bool(game.rolling).is_false()
	assert_int(game.history.size()).is_equal(0)
	assert_int(game.board.physics.bodies.size()).is_equal(1)

func test_native_touch_and_motion_use_physical_throw() -> void:
	var game := await make_game()
	for _frame in range(8):
		await get_tree().process_frame
	var point: Vector2 = game.board.global_position + game.board.die_rect(0).get_center()
	for pressed in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = point
		event.pressed = pressed
		game.get_viewport().push_input(event, true)
	assert_bool(game.board.physics.rolling).is_true()
	game.new_round()
	for _i in range(100):
		game.sample_motion(Vector3(0, 9.81, 0), Vector3.ZERO, 0.01)
	game.sample_motion(Vector3.ZERO, Vector3(5, 0, 0), 0.05)
	game.sample_motion(Vector3.ZERO, Vector3(-5, 0, 0), 0.05)
	assert_bool(game.board.physics.rolling).is_true()
	game.new_round()
	game._toggle_motion()
	for _i in range(100):
		game.sample_motion(Vector3(0, 9.81, 0), Vector3.ZERO, 0.01)
	game.sample_motion(Vector3.ZERO, Vector3(5, 0, 0), 0.05)
	game.sample_motion(Vector3.ZERO, Vector3(-5, 0, 0), 0.05)
	assert_bool(game.rolling).is_false()

func test_top_face_reader_handles_all_faces_and_rejects_cocked_dice() -> void:
	for value in range(1, 7):
		var basis := Basis(Quaternion(DiceModel.NORMALS[value - 1], Vector3.UP))
		assert_int(DicePhysics.upward_face(basis)).is_equal(value)
	assert_int(DicePhysics.upward_face(Basis(Vector3.RIGHT, PI / 4))).is_equal(0)

func after_test() -> void:
	get_tree().paused = false

func test_cocked_dice_do_not_create_a_made_up_score() -> void:
	var game := await make_game()
	game.board.physics.rng.seed = 1
	game.roll()
	await wait_until_settled(game)
	# Feed the stable-contact reader a tilted pose; independent of random trajectories.
	var body: RigidBody3D = game.board.physics.bodies[0]
	body.freeze = true
	body.basis = Basis(Vector3.RIGHT, PI / 4)
	body.linear_velocity = Vector3.ZERO
	body.angular_velocity = Vector3.ZERO
	game.history.clear()
	game.rolling = true
	game.board.physics.rolling = true
	game.board.physics.still_time = 0
	game.board.physics._physics_process(0.8)
	assert_bool(game.has_result).is_false()
	assert_int(game.history.size()).is_equal(0)
	assert_bool(game.status_label.text.contains("斜卡")).is_true()
	assert_bool(game.roll_button.disabled).is_false()

func test_tray_touch_and_direct_count_selection_keep_results_honest() -> void:
	var game := await make_game()
	game._set_count(3)
	await get_tree().physics_frame
	assert_int(game.board.physics.bodies.size()).is_equal(3)
	assert_bool(game.result_panel.confirmed).is_false()
	# Tap empty felt, rather than a die, to begin the throw.
	game.board.tapped.emit(Vector2(0.1, 0.1))
	assert_bool(game.rolling).is_true()
	assert_bool(game.result_panel.rolling).is_true()
	for choice in game.count_choices:
		assert_bool(choice.disabled).is_true()
	game._set_count(1)
	assert_int(game.count).is_equal(3)
	await wait_until_settled(game)
	assert_bool(game.result_panel.confirmed).is_equal(game.has_result)
	if game.has_result:
		assert_array(game.result_panel.values).is_equal(game.values)
	game._set_count(2)
	assert_bool(game.result_panel.confirmed).is_false()
	assert_bool(game.result_panel.rolling).is_false()
	assert_int(game.board.physics.bodies.size()).is_equal(2)

func test_phone_dice_are_large_and_controls_stay_inside_short_viewport() -> void:
	var game := await make_game()
	for dimensions in [Vector2i(440, 956), Vector2i(440, 780)]:
		game.get_viewport().size = dimensions
		for amount in [1, 3]:
			game._set_count(amount)
			for frame in range(10): await get_tree().process_frame
			assert_float(game.controls.get_global_rect().end.y).is_less_equal(float(dimensions.y))
			assert_float(game.result_panel.size.y).is_greater_equal(76)
			assert_bool(game.get_node("PageScroll").get_v_scroll_bar().visible).is_false()
			for i in range(amount):
				assert_float(game.board.die_rect(i).size.x).is_greater_equal(52)
			for choice in game.count_choices:
				assert_float(choice.size.y).is_greater_equal(44)

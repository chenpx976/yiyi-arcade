class_name TestMinesRedesign
extends GdUnitTestSuite

func before_test() -> void:
	ArcadeProgress.storage_path = "user://test_mines_redesign.cfg"
	# Input fixtures start a fresh round; persistence is covered by test_mines_polish.
	preload("res://scripts/rules/mines_session_store.gd").clear(ArcadeProgress.storage_path + ".mines-session")
	DirAccess.remove_absolute(ArcadeProgress.storage_path + ".mines-session.records")

func after_test() -> void:
	get_tree().paused = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArcadeProgress.storage_path))
	ArcadeProgress.storage_path = "user://arcade_progress.cfg"

func test_modes_safe_openings_and_complete_wins() -> void:
	for mode in [1, 2]:
		var r := ClassicMinesRules.new()
		for attempt in range(50):
			r.start(mode)
			r.rng.seed = attempt
			r.reveal(attempt)
			assert_int(r.count(attempt)).is_equal(0)
			assert_int(r.mines.size()).is_equal(10 if mode == 1 else 40)
			for i in range(r.width * r.height):
				if i not in r.mines: r.reveal(i)
			assert_bool(r.won).is_true()

func test_chord_correct_flags_and_wrong_flags() -> void:
	for correct in [true, false]:
		var r := ClassicMinesRules.new()
		r.start()
		r.started = true
		r.mines.assign([0, 80])
		r.mine_count = 2
		r.reveal(1)
		r.flag(0 if correct else 2)
		assert_bool(r.chord(1)).is_true()
		assert_bool(r.won if correct else r.ended and not r.won).is_true()

func test_input_cancel_drag_long_press_and_restart_generation() -> void:
	var viewport := auto_free(SubViewport.new()) as SubViewport
	viewport.size = Vector2i(320, 568)
	add_child(viewport)
	var game := MinesArcadeGame.new()
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport.add_child(game)
	for _i in range(8): await get_tree().process_frame
	var at := game.field.global_position + game.field.offset + Vector2(24, 24)
	_send(viewport, at, true)
	_send(viewport, at, false, true)
	assert_bool(game.rules.started).is_false()
	_send(viewport, at, true)
	game.field.held = 0.5
	_send(viewport, at, false)
	assert_array(game.rules.flags).contains([0])
	game.new_round()
	_send(viewport, at, true)
	var drag := InputEventScreenDrag.new()
	drag.position = at - Vector2(30, 0)
	viewport.push_input(drag, true)
	_send(viewport, drag.position, false)
	assert_bool(game.rules.started).is_false()
	assert_float(game.field.offset.x).is_less(12)
	game.rules.started = true
	game.rules.mines.assign([0])
	game.play(0, false)
	assert_bool(game.round_over).is_true()
	game.new_round()
	await get_tree().process_frame
	assert_bool(get_tree().paused).is_false()
	assert_bool(game.round_over).is_false()
	assert_bool(game.field.active).is_false()
	for child in game.get_children(): assert_bool(child is GameMenu).is_false()

func _send(viewport: Viewport, at: Vector2, pressed: bool, canceled: bool = false) -> void:
	var e := InputEventScreenTouch.new()
	e.position = at
	e.pressed = pressed
	e.canceled = canceled
	viewport.push_input(e, true)

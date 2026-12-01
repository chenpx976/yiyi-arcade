class_name TestTetrisRedesign
extends GdUnitTestSuite

func before_test() -> void:
	ArcadeProgress.storage_path = "user://test_tetris_redesign.cfg"
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_tetris_redesign_tetris.cfg" + suffix))
func after_test() -> void:
	get_tree().paused = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_tetris_redesign.cfg"))
	ArcadeProgress.storage_path = "user://arcade_progress.cfg"

func _four_rows(r: ClassicTetrisRules) -> void:
	r.cells.fill(1)
	for i in range(160): r.cells[i] = 0
	for y in range(16, 20): r.cells[y * 10 + 4] = 0
	r.kind = 0
	r.piece.assign([Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(1, 3)])
	r.origin = Vector2i(3, 4)

func test_hold_has_cooldown_and_does_not_consume_preview_when_swapping() -> void:
	var r := ClassicTetrisRules.new()
	r.start()
	var original := r.kind
	var next := r.next_kind
	assert_bool(r.hold()).is_true()
	assert_int(r.held).is_equal(original)
	assert_int(r.kind).is_equal(next)
	assert_bool(r.hold()).is_false()
	r.drop()
	var queue := r.upcoming.duplicate()
	assert_bool(r.hold()).is_true()
	assert_array(r.upcoming).is_equal(queue)
	assert_int(r.kind).is_equal(original)
	assert_vector(r.origin).is_equal(Vector2i(3, 0))

func test_four_line_combo_and_back_to_back_scoring_and_animation_snapshot() -> void:
	var r := ClassicTetrisRules.new()
	r.start()
	_four_rows(r)
	r.drop()
	assert_int(r.last_clear).is_equal(4)
	assert_int(r.last_bonus).is_equal(800)
	assert_array(r.last_rows).is_equal([16, 17, 18, 19])
	assert_int(r.last_board.count(0)).is_equal(160)
	assert_int(r.cells.count(0)).is_equal(200)
	_four_rows(r)
	r.drop()
	assert_int(r.last_bonus).is_equal(1250)
	assert_int(r.combo).is_equal(1)
	assert_int(r.lock_serial).is_equal(2)
	r.start()
	assert_int(r.combo).is_equal(-1)
	assert_bool(r.back_to_back).is_false()
	assert_array(r.last_rows).is_empty()

func test_floor_and_wall_rotation_stay_legal() -> void:
	var r := ClassicTetrisRules.new()
	r.start()
	r.kind = 2
	r.piece.assign(ClassicTetrisRules.SHAPES[2])
	r.origin = Vector2i(3, 18)
	assert_bool(r.rotate()).is_true()
	assert_bool(r.fits(r.piece, r.origin)).is_true()
	for _i in range(12): r.move(Vector2i.LEFT)
	assert_bool(r.rotate()).is_true()
	assert_bool(r.fits(r.piece, r.origin)).is_true()

func _game() -> TetrisArcadeGame:
	var viewport := auto_free(SubViewport.new()) as SubViewport
	viewport.size = Vector2i(440, 780)
	add_child(viewport)
	var game := TetrisArcadeGame.new()
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport.add_child(game)
	for _i in range(12): await get_tree().process_frame
	game.set_process(false)
	return game

func test_lock_delay_grants_adjustment_time_and_resets_are_bounded() -> void:
	var game := await _game()
	game._start()
	game.rules.origin = game.rules.ghost()
	var serial: int = game.rules.lock_serial
	game._process(0.1)
	game._process(0.1)
	assert_int(game.rules.lock_serial).is_equal(serial)
	game._direction(Vector2i.LEFT)
	assert_float(game.ground_clock).is_equal(0.0)
	game.lock_resets = 15
	game.ground_clock = 0.4
	game._direction(Vector2i.RIGHT)
	assert_float(game.ground_clock).is_equal(0.4)
	game.rules.origin.y -= 1
	game._process(0.1)
	assert_float(game.ground_clock).is_equal(0.4)
	game.rules.origin = game.rules.ghost()
	game._process(0.1)
	assert_int(game.rules.lock_serial).is_equal(serial + 1)

func test_clear_animation_blocks_input_restart_cancels_old_effects() -> void:
	var game := await _game()
	game._start()
	_four_rows(game.rules)
	game._drop()
	var origin: Vector2i = game.rules.origin
	game._direction(Vector2i.RIGHT)
	game._drop()
	assert_vector(game.rules.origin).is_equal(origin)
	assert_int(game.rules.lock_serial).is_equal(1)
	assert_float(game.clear_clock).is_greater(0)
	game.new_round()
	assert_float(game.clear_clock).is_equal(0.0)
	assert_float(game.drop_clock).is_equal(0.0)
	assert_float(game.effect_clock).is_equal(0.0)
	assert_int(game.rules.lines).is_equal(0)

func test_modes_finish_and_resize_does_not_restart_round() -> void:
	var game := await _game()
	game.mode = 1
	game.rules.lines = 40
	game._check_end()
	assert_bool(game.round_over).is_true()
	game.new_round()
	game.mode = 2
	game._start()
	game.elapsed = 119.95
	game._process(0.1)
	game._check_end()
	assert_bool(game.round_over).is_true()
	game.new_round()
	game.mode = 0
	game.rules.lines = 40
	game._check_end()
	assert_bool(game.round_over).is_false()
	var serial := game.round_serial
	game.get_viewport().size = Vector2i(320, 472)
	for _i in range(12): await get_tree().process_frame
	assert_int(game.round_serial).is_equal(serial)
	assert_float(game.controls.get_global_rect().end.y).is_less_equal(472)

func test_pause_cancels_repeat_and_preserves_timer_and_position() -> void:
	var game := await _game()
	game._begin_repeat(Vector2i.LEFT)
	game.pause_game()
	assert_vector(game.repeat_direction).is_equal(Vector2i.ZERO)
	var origin: Vector2i = game.rules.origin
	var elapsed := game.elapsed
	await get_tree().create_timer(0.1, true).timeout
	assert_vector(game.rules.origin).is_equal(origin)
	assert_float(game.elapsed).is_equal(elapsed)
	for child in game.get_children():
		if child is GameMenu: child.close()

func test_frozen_resume_preserves_piece_queue_random_stream_and_lock_delay() -> void:
	var game := await _game()
	game.mode = 2
	game._start()
	game._hold()
	game._drop()
	game.elapsed = 37.25
	game.fall_clock = 0.31
	game.ground_clock = 0.2
	game.lock_resets = 4
	game.session.checkpoint(game)
	var state: Dictionary = game.session.snapshot(game)
	var restored := await _game()
	assert_bool(restored.resumed).is_true()
	assert_bool(restored.running).is_false()
	assert_dict(restored.session.snapshot(restored)).is_equal(state)
	for i in range(20):
		assert_int(restored.rules._take()).is_equal(game.rules._take())

func test_session_rejects_corruption_and_keeps_mode_records_separate() -> void:
	var game := await _game()
	var data: Dictionary = game.session.snapshot(game)
	assert_bool(game.session.valid(data)).is_true()
	data.cells[0] = 99
	assert_bool(game.session.valid(data)).is_false()
	data = game.session.snapshot(game)
	data.piece[1] = data.piece[0]
	assert_bool(game.session.valid(data)).is_false()
	game.rules.score = 450
	game.session.record(game)
	game.mode = 2
	game.rules.score = 100
	game.session.record(game)
	assert_int(game.session.best_score(0)).is_equal(450)
	assert_int(game.session.best_score(2)).is_equal(100)
	game.mode = 1
	game.rules.won = true
	game.elapsed = 132.5
	game.session.record(game)
	game.elapsed = 150
	game.session.record(game)
	assert_float(game.session.best_time()).is_equal(132.5)

func test_invalid_primary_recovers_valid_backup_without_poisoning_it() -> void:
	var game := await _game()
	game.rules.score = 75
	game.session.checkpoint(game)
	game.session.checkpoint(game)
	var corrupt := ConfigFile.new()
	corrupt.set_value("session", "round", {"cells": [99]})
	corrupt.save(game.session.path)
	var store = preload("res://scripts/games/tetris_session.gd").new()
	assert_bool(store.restore(game)).is_true()
	assert_int(game.rules.score).is_equal(75)
	store.checkpoint(game)
	var backup := ConfigFile.new()
	assert_int(backup.load(store.path + ".bak")).is_equal(OK)
	assert_bool(store.valid_config(backup)).is_true()

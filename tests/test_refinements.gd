class_name TestRefinements
extends GdUnitTestSuite

func before() -> void:
	ArcadeProgress.storage_path = "user://test_refinements.cfg"
	# A previous interrupted run must not change the expected win count.
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_refinements.cfg"))

func after() -> void:
	get_tree().paused = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_refinements.cfg"))
	ArcadeProgress.storage_path = "user://arcade_progress.cfg"

func test_records_keep_best_and_other_game_results() -> void:
	var first := ArcadeProgress.new()
	var second := ArcadeProgress.new()
	first.record("memory", 100, true, 25, 9)
	second.record("uno", 50, true)
	first.record("memory", 80, true, 30, 8)
	var saved := ArcadeProgress.new()
	assert_int(saved.value("memory", "best_score")).is_equal(100)
	assert_int(saved.value("memory", "best_seconds")).is_equal(25)
	assert_int(saved.value("memory", "best_moves")).is_equal(8)
	assert_int(saved.value("uno", "wins")).is_equal(1)
	assert_int(saved.last_error).is_equal(OK)

func test_uno_declare_and_catch_do_not_steal_turn() -> void:
	var rules := UnoRules.new()
	rules.start()
	rules.manual_uno = true
	rules.hands[0] = [{"color": 0, "value": "1"}, {"color": 0, "value": "2"}]
	rules.current_color = 0
	rules.play(0)
	assert_int(rules.uno_pending).is_equal(0)
	rules.ai_step()
	assert_int(rules.hands[0].size()).is_equal(3)
	assert_int(rules.turn).is_equal(1)
	rules.turn = 0
	rules.hands[0] = [{"color": 0, "value": "1"}, {"color": 0, "value": "2"}]
	assert_bool(rules.declare_uno()).is_true()
	rules.play(0)
	assert_int(rules.uno_pending).is_equal(-1)
	assert_int(rules.hands[0].size()).is_equal(1)

func test_uno_ai_blocks_nearly_finished_opponent() -> void:
	var rules := UnoRules.new()
	rules.start()
	rules.difficulty = UnoRules.Difficulty.HARD
	rules.turn = 1
	rules.current_color = 0
	rules.hands[1] = [{"color": 0, "value": "3"}, {"color": 0, "value": "skip"}]
	rules.hands[2] = [{"color": 1, "value": "5"}]
	rules.ai_step()
	assert_str(rules.discard.back().value).is_equal("skip")
	assert_int(rules.turn).is_equal(3)

func test_memory_modes_and_timeout_cancel_pending_resolution() -> void:
	var game := auto_free(MemoryGame.new()) as MemoryGame
	game.muted = true
	game.pair_count = 6
	game.time_limit = 1.0
	add_child(game)
	assert_int(game.deck.size()).is_equal(12)
	await _wait_memory_ready(game)
	game.flip(0)
	var other := game.deck.rfind(game.deck[0])
	game.flip(other)
	# Matching now awards immediately; timeout must prevent later animation awards.
	var earned_before_timeout := game.score
	assert_int(earned_before_timeout).is_greater(0)
	game._process(1.1)
	assert_bool(game.round_over).is_true()
	await get_tree().create_timer(0.4).timeout
	assert_int(game.score).is_equal(earned_before_timeout)
	assert_bool(is_instance_valid(game.modal)).is_true()

func test_pause_stops_memory_clock_and_resumes() -> void:
	var game := auto_free(MemoryGame.new()) as MemoryGame
	game.muted = true
	add_child(game)
	await _wait_memory_ready(game)
	game.flip(0)
	game.pause_game()
	var before_time := game.elapsed
	await get_tree().create_timer(0.15).timeout
	assert_float(game.elapsed).is_equal(before_time)
	var menu := game.get_child(game.get_child_count() - 1) as GameMenu
	menu.close()
	await get_tree().create_timer(0.15).timeout
	assert_float(game.elapsed).is_greater(before_time)

func test_fruit_landing_and_finished_merge_guard() -> void:
	var board := auto_free(FruitBoard.new()) as FruitBoard
	add_child(board)
	board.current = 0
	board.aim = 100
	var first := board.spawn(0, Vector2(100, 400))
	var second := board.spawn(0, Vector2(100, 450))
	first.freeze = true
	second.freeze = true
	assert_float(board.landing_y()).is_equal(368.0)
	board.ended = true
	board._finish_merge(first, second, board.generation)
	assert_int(board.fruits.size()).is_equal(2)
	assert_int(board.score).is_equal(0)

func _wait_memory_ready(game: MemoryGame) -> void:
	for _tick in range(80):
		if not game.locked:
			break
		await get_tree().create_timer(0.1).timeout
	assert_bool(game.locked).is_false()
	assert_bool(game.preview_done).is_true()

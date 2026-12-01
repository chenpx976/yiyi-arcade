class_name TestArcade
extends GdUnitTestSuite

func before() -> void:
	ArcadeProgress.storage_path = "user://test_arcade_progress.cfg"

func after() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArcadeProgress.storage_path))
	ArcadeProgress.storage_path = "user://arcade_progress.cfg"

func test_favorites_persist_and_sort_without_duplicates() -> void:
	var store := LibraryStore.new()
	store.file_path = "user://test_library.cfg"
	store.toggle("uno")
	store.toggle("watermelon")
	assert_array(store.ordered_ids()).is_equal(["watermelon", "uno", "memory"] + LibraryStore.IDS.slice(3))
	var reloaded := LibraryStore.new()
	reloaded.file_path = store.file_path
	reloaded.load_data()
	assert_array(reloaded.ordered_ids()).is_equal(store.ordered_ids())
	reloaded.toggle("uno")
	assert_array(reloaded.ordered_ids()).is_equal(["watermelon", "memory", "uno"] + LibraryStore.IDS.slice(3))
	assert_int(reloaded.last_error).is_equal(OK)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.file_path))

func test_memory_pairs_win_and_duplicate_click_is_ignored() -> void:
	var game := auto_free(MemoryGame.new()) as MemoryGame
	add_child(game)
	await _wait_memory_ready(game)
	game.flip(0)
	game.flip(0)
	assert_int(game.opened.size()).is_equal(1)
	assert_int(game.moves).is_equal(0)
	game.restart()
	await _wait_memory_ready(game)
	var kinds := {}
	for value in game.deck: kinds[value] = true
	for value in kinds:
		for i in range(16):
			if game.deck[i] == value:
				game.flip(i)
		await get_tree().create_timer(0.56).timeout
	assert_int(game.matched.size()).is_equal(16)
	assert_int(game.moves).is_equal(8)
	assert_str(game.message.text).contains("全部找到")
	await get_tree().create_timer(0.8).timeout
	assert_object(game.modal).is_not_null()
	assert_int(game.score).is_equal(2200)
	assert_int(game.best_combo).is_equal(8)
	game.restart()
	assert_int(game.matched.size()).is_equal(0)
	assert_int(game.moves).is_equal(0)

func test_memory_restart_during_mismatch_cancels_old_timer() -> void:
	var game := auto_free(MemoryGame.new()) as MemoryGame
	add_child(game)
	await _wait_memory_ready(game)
	game.flip(0)
	for i in range(1, 16):
		if game.deck[i] != game.deck[0]:
			game.flip(i)
			break
	assert_bool(game.locked).is_false()
	assert_int(game.resolving.size()).is_equal(2)
	game.restart()
	await _wait_memory_ready(game)
	game.flip(0)
	await get_tree().create_timer(0.85).timeout
	assert_array(game.opened).is_equal([0])
	assert_bool(game.locked).is_false()

func test_fruits_physically_merge_once_and_restart_clears_board() -> void:
	var board := auto_free(FruitBoard.new()) as FruitBoard
	add_child(board)
	board.spawn(0, Vector2(200, 470))
	board.spawn(0, Vector2(220, 470))
	await get_tree().create_timer(0.35).timeout
	assert_int(board.fruits.size()).is_equal(1)
	assert_int(board.fruits[0].level).is_equal(1)
	assert_int(board.score).is_equal(4)
	board.reset()
	assert_int(board.fruits.size()).is_equal(0)
	assert_int(board.score).is_equal(0)
	board.drop()
	board.drop()
	assert_int(board.fruits.size()).is_equal(1)

func test_overflow_ends_game_and_blocks_new_drops() -> void:
	var board := auto_free(FruitBoard.new()) as FruitBoard
	add_child(board)
	var fruit := board.spawn(0, Vector2(200, 80))
	fruit.freeze = true
	fruit.age = 2.0
	await get_tree().create_timer(1.85).timeout
	assert_bool(board.ended).is_true()
	board.drop()
	assert_int(board.fruits.size()).is_equal(1)

func _rules_with_hand(hand: Array) -> UnoRules:
	var rules := UnoRules.new()
	rules.start()
	rules.hands[0] = hand
	rules.discard = [{"color": 0, "value": "5"}]
	rules.current_color = 0
	return rules

func test_uno_color_number_wild_and_draw_four_restriction() -> void:
	var rules := _rules_with_hand([
		{"color": 0, "value": "7"}, {"color": 1, "value": "5"},
		{"color": 2, "value": "8"}, {"color": -1, "value": "wild"},
		{"color": -1, "value": "+4"}
	])
	assert_bool(rules.can_play(0)).is_true()
	assert_bool(rules.can_play(1)).is_true()
	assert_bool(rules.can_play(2)).is_false()
	assert_bool(rules.can_play(3)).is_true()
	assert_bool(rules.can_play(4)).is_false()
	assert_bool(rules.play(3)).is_false()
	assert_bool(rules.play(3, 2)).is_true()
	assert_int(rules.current_color).is_equal(2)

func test_uno_reverse_skip_and_penalty_turns() -> void:
	for value in ["reverse", "skip", "+2", "+4"]:
		var color := -1 if value == "+4" else 0
		var rules := _rules_with_hand([{"color": color, "value": value}, {"color": 1, "value": "9"}])
		var before: int = rules.hands[1].size()
		assert_bool(rules.play(0, 1)).is_true()
		assert_int(rules.turn).is_equal(3 if value == "reverse" else 2)
		if value == "reverse":
			assert_int(rules.direction).is_equal(-1)
		if value in ["+2", "+4"]:
			assert_int(rules.hands[1].size()).is_equal(before + (2 if value == "+2" else 4))

func test_uno_draw_can_only_play_drawn_card_and_recycles_discard() -> void:
	var rules := _rules_with_hand([{"color": 0, "value": "3"}])
	rules.deck = [{"color": 0, "value": "9"}]
	rules.draw_turn()
	assert_int(rules.turn).is_equal(0)
	assert_bool(rules.can_play(0)).is_false()
	assert_bool(rules.can_play(1)).is_true()
	rules.pass_drawn()
	assert_int(rules.turn).is_equal(1)
	rules.discard.push_front({"color": 3, "value": "2"})
	assert_bool(rules._draw_one(1)).is_true()
	assert_int(rules.discard.size()).is_equal(1)
	assert_str(rules.discard[0].value).is_equal("5")

func test_uno_last_action_card_still_penalizes_and_wins() -> void:
	var rules := _rules_with_hand([{"color": 0, "value": "+2"}])
	var before: int = rules.hands[1].size()
	rules.play(0)
	assert_int(rules.winner).is_equal(0)
	assert_int(rules.hands[1].size()).is_equal(before + 2)
	assert_bool(rules.can_play(0)).is_false()

func test_uno_fifty_complete_games_conserve_all_108_cards() -> void:
	for game_seed in range(50):
		seed(game_seed)
		var rules := UnoRules.new()
		rules.start()
		var turns := 0
		while rules.winner == -1 and turns < 2000:
			rules.ai_step()
			turns += 1
			var count := rules.deck.size() + rules.discard.size()
			for hand in rules.hands:
				count += hand.size()
			assert_int(count).is_equal(108)
		assert_int(rules.winner).is_not_equal(-1)
		if rules.winner >= 0:
			assert_int(rules.hands[rules.winner].size()).is_equal(0)

func test_all_screens_open_and_return_home() -> void:
	var app: Control = auto_free(preload("res://scenes/main.tscn").instantiate())
	add_child(app)
	for id in LibraryStore.IDS:
		app.open_game(id)
		await get_tree().process_frame
		assert_object(app.screen).is_not_null()
		app.screen.back_requested.emit()
		await get_tree().process_frame
		assert_int(app.home_grid.get_child_count()).is_equal(LibraryStore.IDS.size())

func _wait_memory_ready(game: MemoryGame) -> void:
	for _tick in range(80):
		if not game.locked:
			break
		await get_tree().create_timer(0.1).timeout
	assert_bool(game.locked).is_false()
	assert_bool(game.preview_done).is_true()

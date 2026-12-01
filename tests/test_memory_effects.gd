class_name TestMemoryEffects
extends GdUnitTestSuite

func before() -> void:
	ArcadeProgress.storage_path = "user://test_arcade_progress.cfg"

func after() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArcadeProgress.storage_path))
	ArcadeProgress.storage_path = "user://arcade_progress.cfg"

func _new_game() -> MemoryGame:
	var game := auto_free(MemoryGame.new()) as MemoryGame
	game.muted = true
	add_child(game)
	return game

func test_dealing_and_resolving_block_extra_taps() -> void:
	var game := _new_game()
	game.flip(0)
	assert_array(game.opened).is_empty()
	await _wait_ready(game)
	var second := game.deck.rfind(game.deck[0])
	game.flip(0)
	game.flip(second)
	game.flip(2 if second != 2 else 3)
	assert_int(game.opened.size()).is_equal(2)
	assert_int(game.moves).is_equal(1)
	assert_bool(game.locked).is_true()
	await get_tree().create_timer(0.56).timeout
	assert_int(game.matched.size()).is_equal(2)
	assert_int(game.score).is_equal(100)
	assert_bool(game.cards[0].found).is_true()
	assert_bool(game.cards[0].face_up).is_true()
	assert_bool(game.audio.playing).is_false()

func test_mismatch_resets_combo_and_turns_both_cards_back() -> void:
	var game := _new_game()
	await _wait_ready(game)
	game.flip(0)
	game.flip(game.deck.rfind(game.deck[0]))
	await get_tree().create_timer(0.56).timeout
	var remaining: Array[int] = []
	for i in range(16):
		if i not in game.matched:
			remaining.append(i)
	var a := remaining[0]
	var b := -1
	for i in remaining:
		if game.deck[i] != game.deck[a]:
			b = i
			break
	game.flip(a)
	game.flip(b)
	await get_tree().create_timer(1.4).timeout
	assert_bool(game.locked).is_false()
	assert_bool(game.cards[a].face_up).is_false()
	assert_bool(game.cards[b].face_up).is_false()
	assert_array(game.opened).is_empty()
	assert_int(game.combo).is_equal(0)
	assert_int(game.score).is_equal(100)
	assert_int(game.best_combo).is_equal(1)

func test_restarting_during_match_does_not_reward_new_round() -> void:
	var game := _new_game()
	await _wait_ready(game)
	game.flip(0)
	game.flip(game.deck.rfind(game.deck[0]))
	game.restart()
	await _wait_ready(game)
	assert_int(game.score).is_equal(0)
	assert_int(game.combo).is_equal(0)
	assert_array(game.matched).is_empty()
	assert_int(game.grid.get_child_count()).is_equal(16)
	assert_int(game.effects.particles.size()).is_equal(0)
	assert_bool(game.locked).is_false()
	assert_object(game.modal).is_null()

func test_repeated_restart_and_exit_during_flip_cleanup() -> void:
	var game := MemoryGame.new()
	game.muted = true
	add_child(game)
	for _i in range(4):
		game.restart()
		await get_tree().create_timer(0.05).timeout
	await _wait_ready(game)
	assert_bool(game.locked).is_false()
	assert_int(game.cards.size()).is_equal(16)
	game.flip(0)
	game.flip(1)
	game.queue_free()
	await get_tree().create_timer(1.5).timeout
	assert_bool(is_instance_valid(game)).is_false()

func _wait_ready(game: MemoryGame) -> void:
	for _tick in range(100):
		if not game.locked: return
		await get_tree().create_timer(0.1).timeout
	assert_bool(game.locked).is_false()

func test_preview_blocks_taps_and_clock_until_all_cards_are_hidden() -> void:
	var game := _new_game()
	await get_tree().create_timer(1.2).timeout
	assert_bool(game.locked).is_true()
	assert_bool(game.cards[0].face_up).is_true()
	assert_bool(game.cards.back().face_up).is_false()
	game.flip(0)
	assert_array(game.opened).is_empty()
	assert_int(game.moves).is_equal(0)
	assert_float(game.elapsed).is_equal(0.0)
	await _wait_ready(game)
	for card in game.cards:
		assert_bool(card.face_up).is_false()
		assert_bool(card.flipping).is_false()
	assert_bool(game.preview_done).is_true()
	assert_float(game.elapsed).is_equal(0.0)
	game.flip(0)
	assert_array(game.opened).contains([0])

func test_restart_during_preview_cannot_unlock_new_intro() -> void:
	var game := _new_game()
	await get_tree().create_timer(1.2).timeout
	game.restart()
	await get_tree().create_timer(1.2).timeout
	assert_bool(game.locked).is_true()
	assert_bool(game.cards[0].face_up).is_true()
	assert_bool(game.cards.back().face_up).is_false()
	assert_int(game.moves).is_equal(0)
	await _wait_ready(game)
	assert_bool(game.preview_done).is_true()

func test_preview_revolutions_finish_in_order_without_global_hide_wave() -> void:
	var game := _new_game()
	await get_tree().create_timer(3.5).timeout
	assert_bool(game.cards[0].face_up).is_false()
	assert_bool(game.cards[0].flipping).is_false()
	assert_bool(game.cards.back().face_up).is_true()
	assert_bool(game.cards.back().flipping).is_true()
	assert_bool(game.locked).is_true()
	game.flip(0)
	assert_array(game.opened).is_empty()
	await _wait_ready(game)
	for card in game.cards:
		assert_bool(card.face_up).is_false()
		assert_float(card.flip_width).is_equal(1.0)

func test_opening_wave_never_reveals_a_wall_of_cards() -> void:
	var game := _new_game()
	var maximum_visible := 0
	for _frame in range(120):
		await get_tree().create_timer(0.04).timeout
		var visible_count := 0
		for card in game.cards:
			if card.face_up: visible_count += 1
		maximum_visible = maxi(maximum_visible, visible_count)
		assert_int(visible_count).is_less_equal(4)
		if not game.locked: break
	assert_int(maximum_visible).is_greater(0)
	assert_bool(game.locked).is_false()

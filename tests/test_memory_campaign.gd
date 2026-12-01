class_name TestMemoryCampaign
extends GdUnitTestSuite

const PATH := "user://test_campaign_progress.cfg"

func before_test() -> void:
	ArcadeProgress.storage_path = PATH
	_cleanup()

func after_test() -> void:
	get_tree().paused = false
	_cleanup()
	ArcadeProgress.storage_path = "user://arcade_progress.cfg"

func _cleanup() -> void:
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH.get_basename() + "_memory_campaign.cfg" + suffix))

func test_all_hundred_levels_are_solvable_and_stars_attainable() -> void:
	for id in range(1, 101):
		var spec := MemoryLevels.level(id)
		var deck := MemoryLevels.make_deck(spec)
		assert_int(deck.size()).is_equal(spec.pairs * 2)
		assert_int(deck.size()).is_between(16, 32)
		assert_int(spec.pairs).is_less_equal(MemoryCard.NAMES.size())
		if id > 1: assert_int(spec.pairs).is_greater_equal(MemoryLevels.level(id - 1).pairs)
		for kind in MemoryLevels.order_for(spec): assert_int(deck.count(kind)).is_equal(2)
		assert_int(MemoryLevels.stars(spec, spec.pairs, 1, spec.pairs, true)).is_equal(3)
		assert_int(MemoryLevels.stars(spec, 999, 999, 0, true)).is_equal(1)
		assert_int(MemoryLevels.stars(spec, 0, 0, 0, false)).is_equal(0)
		assert_int(spec.seal_after).is_less(spec.pairs)
		assert_int(spec.two_moves).is_greater(spec.three_moves)
		assert_int(MemoryLevels.stars(spec, spec.three_moves + 1, 1, spec.pairs, true)).is_equal(2)

func test_unlock_all_chapters_and_keep_highest_stars_after_reload() -> void:
	var store := MemoryCampaignStore.new()
	store.record(20, 3, 8, 10, 500)
	assert_int(store.stars_for(20)).is_equal(0)
	for id in range(1, 101):
		assert_int(store.unlocked_level()).is_equal(id)
		store.record(id, 3, 8, 10, 500)
		store.record(id, 1, 20, 30, 100)
		assert_int(store.stars_for(id)).is_equal(3)
	var restored := MemoryCampaignStore.new()
	assert_int(restored.total_stars()).is_equal(300)
	for chapter in range(10): assert_bool(restored.chapter_unlocked(chapter)).is_true()

func _game(id: int = 1, wait_for_preview: bool = true) -> MemoryGame:
	var store := MemoryCampaignStore.new()
	store.set_preview_difficulty(2)
	for previous in range(1, id): store.record(previous, 1, 8, 10, 100)
	var game := MemoryGame.new()
	game.campaign_enabled = true
	game.muted = true
	game.size = Vector2(390, 844)
	add_child(game)
	await get_tree().create_timer(maxf(0.85, (game.deck.size() - 1) * 0.025 + 0.48)).timeout
	if wait_for_preview:
		for _tick in range(120):
			if not game.locked: break
			await get_tree().create_timer(0.1).timeout
	return game

func _pair(game: MemoryGame, kind: int) -> void:
	game.flip(game.deck.find(kind))
	game.flip(game.deck.rfind(kind))
	await get_tree().create_timer(0.6).timeout
	# Wait for the decision, including completion effects, on slower render hosts.
	for frame in range(15):
		if not game.locked or game.round_over: break
		await get_tree().create_timer(0.1).timeout

func test_resume_preserves_pairs_moves_and_deck() -> void:
	var game := await _game()
	await _pair(game, game.deck[0])
	var previous := game.deck.duplicate()
	game.free()
	var resumed := await _game()
	assert_array(resumed.deck).is_equal(previous)
	assert_int(resumed.matched.size()).is_equal(2)
	assert_int(resumed.moves).is_equal(1)
	assert_bool(resumed.cards[resumed.matched[0]].found).is_true()
	resumed.free()

func test_sealed_cards_unlock_and_order_rejects_wrong_pair() -> void:
	var game := await _game(51)
	var order := MemoryLevels.order_for(game.spec)
	game.flip(game.deck.find(order.back()))
	assert_array(game.opened).is_empty()
	for i in range(3): await _pair(game, order[i])
	assert_bool(game._sealed(game.deck.find(order.back()))).is_false()
	game.free()
	_cleanup()
	game = await _game(43)
	order = MemoryLevels.order_for(game.spec)
	await _pair(game, order[1])
	await get_tree().create_timer(0.8).timeout
	assert_array(game.matched).is_empty()
	assert_int(game.moves).is_equal(1)
	await _pair(game, order[0])
	assert_int(game.matched.size()).is_equal(2)
	game.free()

func test_final_allowed_attempt_wins_and_next_level_unlocks() -> void:
	var game := await _game(31)
	var order := MemoryLevels.order_for(game.spec)
	for i in range(order.size() - 1): await _pair(game, order[i])
	game.moves = game.spec.move_limit - 1
	await _pair(game, order.back())
	await get_tree().create_timer(0.6).timeout
	assert_bool(game.round_over).is_true()
	assert_int(game.journey.stars_for(31)).is_greater(0)
	assert_int(game.journey.unlocked_level()).is_equal(32)
	game.free()

func test_failed_attempt_does_not_unlock_and_preview_restart_is_safe() -> void:
	var game := await _game(31)
	game.moves = game.spec.move_limit - 1
	game.flip(0)
	for i in range(1, game.deck.size()):
		if game.deck[i] != game.deck[0]:
			game.flip(i)
			break
	await get_tree().create_timer(1.5).timeout
	assert_bool(game.round_over).is_true()
	assert_int(game.journey.unlocked_level()).is_equal(31)
	game.free()
	_cleanup()
	game = await _game(4, false)
	assert_bool(game.locked).is_true()
	game.start_level(1)
	await get_tree().create_timer(6.0).timeout
	assert_int(game.level_id).is_equal(1)
	assert_bool(game.locked).is_false()
	assert_array(game.opened).is_empty()
	game.free()

func test_representative_levels_fit_iphone_ipad_and_map_pause() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(390, 844)
	add_child(viewport)
	var game := MemoryGame.new()
	game.campaign_enabled = true
	game.muted = true
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport.add_child(game)
	for dimensions in [Vector2i(320, 548), Vector2i(320, 568), Vector2i(390, 844), Vector2i(768, 1024), Vector2i(834, 1194), Vector2i(1024, 1366), Vector2i(1194, 834), Vector2i(1366, 1024), Vector2i(507, 834), Vector2i(844, 390)]:
		viewport.size = dimensions
		for id in [1, 21, 31, 41, 43, 51, 61, 71, 81, 98, 100]:
			game.level_id = id
			game.restart()
			for frame in range(8): await get_tree().process_frame
			if dimensions.x >= 600 and dimensions.y >= 600:
				assert_float(game.grid.size.x * game.grid.size.y).is_greater(float(dimensions.x * dimensions.y) * 0.45)
				assert_float(game.grid.size.y).is_greater(float(dimensions.y) * 0.55)
				assert_bool(game.quest_title.visible).is_false()
				if dimensions.x > dimensions.y:
					assert_int(game.deck.size() % game.grid.columns).is_equal(0)
					if game.deck.size() == 16: assert_int(game.grid.columns).is_equal(8)
			assert_int(game.deck.size() % game.grid.columns).is_equal(0)
			var page := game.get_node("PageScroll") as ScrollContainer
			assert_float(page.get_child(0).get_combined_minimum_size().x).is_less_equal(float(dimensions.x))
			for index in range(game.cards.size()):
				var card := game.cards[index]
				assert_float(card.size.x).is_greater_equal(44.0)
				assert_float(card.size.y).is_greater_equal(44.0)
				assert_float(card.size.x / card.size.y).is_between(0.549, 2.201)
				if dimensions.x > dimensions.y and dimensions.y >= 600:
					assert_float(card.size.x / card.size.y).is_between(0.549, 1.001)
				var row_start: int = (index / game.grid.columns) * game.grid.columns
				assert_float(card.position.y).is_equal(game.cards[row_start].position.y)
				assert_float(card.position.x).is_equal(game.cards[index % game.grid.columns].position.x)
				assert_float(card.get_global_rect().end.x).is_less_equal(float(dimensions.x))
				assert_float(card.get_global_rect().end.y).is_less_equal(float(dimensions.y))
		game.choose_mode()
		for frame in range(8): await get_tree().process_frame
		var map := game.get_child(game.get_child_count() - 1) as MemoryJourneyMenu
		assert_bool(get_tree().paused).is_true()
		assert_float(map.body.get_combined_minimum_size().x).is_less_equal(float(dimensions.x) - 32)
		map.show_level(1)
		var detail := map.get_child(map.get_child_count() - 1) as GameMenu
		detail.close()
		await get_tree().process_frame
		assert_bool(get_tree().paused).is_true()
		map.close()
		await get_tree().process_frame
		assert_bool(get_tree().paused).is_false()
	viewport.free()

func test_invalid_resume_data_is_rejected_and_backup_recovers_progress() -> void:
	var store := MemoryCampaignStore.new()
	store.record(1, 3, 3, 8, 450)
	store.record(2, 2, 5, 14, 350)
	store.save_round({"level": 99, "deck": [], "matched": []})
	assert_dict(store.saved_round()).is_empty()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path))
	var recovered := MemoryCampaignStore.new()
	assert_int(recovered.stars_for(1)).is_equal(3)
	assert_int(recovered.stars_for(2)).is_equal(2)

func test_closing_map_after_result_restores_summary() -> void:
	var game := await _game()
	for kind in MemoryLevels.order_for(game.spec): await _pair(game, kind)
	await get_tree().create_timer(0.6).timeout
	(game.modal as GameMenu).close()
	game.choose_mode()
	await get_tree().process_frame
	var map := game.get_child(game.get_child_count() - 1) as MemoryJourneyMenu
	map.close()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(game.round_over).is_true()
	assert_bool(is_instance_valid(game.modal)).is_true()
	assert_bool(get_tree().paused).is_true()
	game.free()

func test_old_small_round_is_discarded_without_losing_stars() -> void:
	var store := MemoryCampaignStore.new()
	store.record(1, 3, 3, 10, 450)
	store.save_round({"level": 2, "deck": [0, 0, 1, 1, 2, 2], "matched": [], "moves": 0, "elapsed": 0.0, "score": 0, "combo": 0, "best_combo": 0})
	var restored := MemoryCampaignStore.new()
	assert_dict(restored.saved_round()).is_empty()
	assert_int(restored.stars_for(1)).is_equal(3)
	assert_int(restored.unlocked_level()).is_equal(2)

func test_progression_introduces_unique_roles_before_extra_constraints() -> void:
	for index in range(5):
		var spec := MemoryLevels.level(index * 20 + 1)
		assert_int(spec.pairs).is_equal(8 + index * 2)
		if index > 0:
			assert_float(spec.preview).is_greater(0.0)
			assert_int(spec.move_limit).is_equal(0)
			assert_float(spec.time_limit).is_equal(0.0)
			assert_bool(spec.ordered).is_false()

func test_final_stage_all_sixteen_roles_pair_and_unlock() -> void:
	var game := await _game(98)
	assert_int(game.deck.size()).is_equal(32)
	assert_int(MemoryCard.portrait_regions.size()).is_equal(MonsterCatalog.NAMES.size())
	for kind in MemoryLevels.order_for(game.spec):
		await _pair(game, kind)
	assert_int(game.matched.size()).is_equal(32)
	assert_int(game.score).is_equal(7600)
	assert_bool(game.round_over).is_true()
	assert_int(game.journey.unlocked_level()).is_equal(99)
	game.free()

func test_restart_shuffles_and_immediate_exit_resumes_new_round() -> void:
	var game := await _game()
	await _pair(game, game.deck[0])
	var layouts := [game.deck.duplicate()]
	for attempt in range(4):
		game.restart()
		if not game.deck in layouts: layouts.append(game.deck.duplicate())
	assert_int(layouts.size()).is_greater(1)
	assert_array(game.matched).is_empty()
	assert_int(game.moves).is_equal(0)
	var latest := game.deck.duplicate()
	game.free()
	var resumed := await _game()
	assert_array(resumed.deck).is_equal(latest)
	assert_array(resumed.matched).is_empty()
	assert_int(resumed.moves).is_equal(0)
	resumed.free()

func test_legacy_layout_resumes_and_invalid_card_contents_are_rejected() -> void:
	var spec := MemoryLevels.level(1)
	var legacy: Array[int] = []
	for kind in MemoryLevels.order_for(spec):
		legacy.append(kind)
		legacy.append(kind)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4702100 + spec.id * 7919
	for i in range(legacy.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var value := legacy[i]
		legacy[i] = legacy[j]
		legacy[j] = value
	var snapshot := {"level": 1, "deck": legacy, "matched": [], "moves": 0, "elapsed": 0.0, "score": 0, "combo": 0, "best_combo": 0}
	var store := MemoryCampaignStore.new()
	store.save_round(snapshot)
	var game := await _game()
	assert_array(game.deck).is_equal(legacy)
	game.free()
	for invalid_kind in [-1, spec.pairs, "0", 0.0, (legacy[0] + 1) % spec.pairs]:
		var invalid: Array = []
		invalid.assign(legacy)
		invalid[0] = invalid_kind
		snapshot.deck = invalid
		store.save_round(snapshot)
		assert_dict(store.saved_round()).is_empty()

func test_ordered_round_resumes_the_same_monsters_and_target() -> void:
	var game := await _game(43)
	var order := MemoryLevels.order_for(game.spec)
	await _pair(game, order[0])
	var deck := game.deck.duplicate()
	game.free()
	var resumed := await _game()
	assert_int(resumed.level_id).is_equal(43)
	assert_array(resumed.deck).is_equal(deck)
	assert_array(MemoryLevels.order_for(resumed.spec)).is_equal(order)
	assert_int(resumed.matched.size()).is_equal(2)
	await _pair(resumed, order[1])
	assert_int(resumed.matched.size()).is_equal(4)
	resumed.free()

func test_untouched_round_replays_preview_on_reentry() -> void:
	# Both an interrupted preview and an idle board should welcome the player again.
	for finish_preview in [false, true]:
		var game := await _game(4, finish_preview)
		var original := game.deck.duplicate()
		game.free()
		game = await _game(1, false)
		await get_tree().create_timer(0.3).timeout
		assert_int(game.level_id).is_equal(4)
		assert_array(game.deck).is_equal(original)
		assert_bool(game.preview_done).is_false()
		assert_bool(game.locked).is_true()
		assert_bool(game.cards[0].face_up).is_true()
		assert_float(game.elapsed).is_equal(0.0)
		assert_bool(game.has_flipped).is_false()
		game.free()
		_cleanup()

func test_single_flip_immediate_exit_does_not_replay_preview() -> void:
	var game := await _game()
	game.flip(0)
	# No frame or pair decision has elapsed: the explicit first-tap marker matters.
	assert_int(game.moves).is_equal(0)
	assert_float(game.elapsed).is_equal(0.0)
	var original := game.deck.duplicate()
	game.free()
	game = await _game(1, false)
	assert_array(game.deck).is_equal(original)
	assert_bool(game.has_flipped).is_true()
	assert_bool(game.preview_done).is_true()
	assert_bool(game.locked).is_false()
	assert_array(game.opened).is_empty()
	for card in game.cards: assert_bool(card.face_up).is_false()
	game.free()

func test_last_pair_is_persisted_before_result_animation_finishes() -> void:
	var game := await _game()
	var order := MemoryLevels.order_for(game.spec)
	for kind in order.slice(0, order.size() - 1): await _pair(game, kind)
	var last: int = order.back()
	game.flip(game.deck.find(last))
	game.flip(game.deck.rfind(last))
	await get_tree().create_timer(0.4).timeout
	assert_int(game.matched.size()).is_equal(game.deck.size())
	assert_bool(game.round_over).is_false()
	# Leaving during the celebration must not roll the win back to one pair left.
	game.free()
	var restored := MemoryCampaignStore.new()
	assert_int(restored.stars_for(1)).is_greater(0)
	assert_int(restored.unlocked_level()).is_equal(2)
	assert_dict(restored.saved_round()).is_empty()
	await get_tree().create_timer(0.7).timeout

func test_timed_resume_does_not_spend_remaining_time_on_dealing() -> void:
	var store := MemoryCampaignStore.new()
	for id in range(1, 73): store.record(id, 1, 20, 30, 100)
	var spec := MemoryLevels.level(73)
	var remaining := 0.4
	store.save_round({"level": 73, "deck": MemoryLevels.make_deck(spec), "matched": [], "moves": 1,
		"elapsed": spec.time_limit - remaining, "score": 0, "combo": 0, "best_combo": 0, "preview_done": true})
	var game := MemoryGame.new()
	game.campaign_enabled = true
	game.muted = true
	game.size = Vector2(440, 780)
	add_child(game)
	await get_tree().create_timer(0.6).timeout
	assert_bool(game.locked).is_true()
	assert_bool(game.started).is_false()
	assert_bool(game.round_over).is_false()
	assert_float(game.elapsed).is_equal(spec.time_limit - remaining)
	for _frame in range(120):
		if not game.locked: break
		await get_tree().process_frame
	assert_bool(game.locked).is_false()
	assert_bool(game.started).is_true()
	assert_bool(game.round_over).is_false()
	await get_tree().create_timer(0.5).timeout
	assert_bool(game.round_over).is_true()
	game.free()

func test_escape_keeps_win_and_loss_results_and_primary_actions_working() -> void:
	var game := await _game()
	for won in [true, false]:
		game._campaign_result(won)
		var result := game.modal
		var cancel := InputEventKey.new()
		cancel.keycode = KEY_ESCAPE
		cancel.pressed = true
		get_viewport().push_input(cancel)
		await get_tree().process_frame
		assert_bool(is_instance_valid(result)).is_true()
		assert_bool(get_tree().paused).is_true()
		assert_bool(game.round_over).is_true()
		var primary := result.find_child("PrimaryAction", true, false) as Button
		primary.pressed.emit()
		await get_tree().process_frame
		assert_bool(get_tree().paused).is_false()
		assert_bool(game.round_over).is_false()
		assert_int(game.level_id).is_equal(2)
	game.free()

func test_ordered_pairs_can_complete_without_waiting_for_animations() -> void:
	var game := await _game(43)
	for kind in MemoryLevels.order_for(game.spec):
		game.flip(game.deck.find(kind))
		game.flip(game.deck.rfind(kind))
	assert_int(game.moves).is_equal(game.pair_count)
	assert_int(game.matched.size()).is_equal(game.deck.size())
	assert_int(game.combo).is_equal(game.pair_count)
	assert_int(MemoryCampaignStore.new().stars_for(43)).is_equal(3)
	await get_tree().create_timer(1.0).timeout
	assert_bool(game.round_over).is_true()
	game.free()

func test_final_attempt_cannot_be_exceeded_by_rapid_taps() -> void:
	var game := await _game(31)
	game.moves = game.spec.move_limit - 1
	var roles := MemoryLevels.order_for(game.spec)
	game.flip(game.deck.find(roles[0]))
	game.flip(game.deck.find(roles[1]))
	game.flip(game.deck.find(roles[2]))
	game.flip(game.deck.rfind(roles[2]))
	assert_int(game.moves).is_equal(game.spec.move_limit)
	assert_array(game.opened).is_empty()
	assert_array(game.matched).is_empty()
	assert_dict(MemoryCampaignStore.new().saved_round()).is_empty()
	await get_tree().create_timer(1.0).timeout
	assert_bool(game.round_over).is_true()
	assert_int(game.journey.stars_for(31)).is_equal(0)
	game.free()

func test_exit_during_overlapping_pairs_resumes_committed_decisions() -> void:
	var game := await _game()
	var roles := MemoryLevels.order_for(game.spec)
	game.flip(game.deck.find(roles[0]))
	game.flip(game.deck.rfind(roles[0]))
	game.flip(game.deck.find(roles[1]))
	game.flip(game.deck.find(roles[2]))
	game.flip(game.deck.find(roles[3]))
	var deck := game.deck.duplicate()
	game.free()
	game = await _game()
	assert_array(game.deck).is_equal(deck)
	assert_int(game.moves).is_equal(2)
	assert_int(game.score).is_equal(100)
	assert_int(game.combo).is_equal(0)
	assert_int(game.matched.size()).is_equal(2)
	assert_array(game.opened).is_empty()
	for i in range(game.cards.size()):
		assert_bool(game.cards[i].face_up).is_equal(i in game.matched)
	game.free()

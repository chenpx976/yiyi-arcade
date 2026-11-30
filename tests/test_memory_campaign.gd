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
	var special := 0
	for id in range(1, 101):
		var spec := MemoryLevels.level(id)
		var deck := MemoryLevels.make_deck(spec)
		assert_int(deck.size()).is_equal(spec.pairs * 2)
		assert_array(deck).is_equal(MemoryLevels.make_deck(spec))
		for kind in MemoryLevels.order_for(spec): assert_int(deck.count(kind)).is_equal(2)
		assert_int(MemoryLevels.stars(spec, spec.pairs, 1, spec.pairs, true)).is_equal(3)
		assert_int(MemoryLevels.stars(spec, 999, 999, 0, true)).is_equal(1)
		assert_int(MemoryLevels.stars(spec, 0, 0, 0, false)).is_equal(0)
		assert_int(spec.seal_after).is_less(spec.pairs)
		if spec.stagger: special += 1
	assert_int(special).is_equal(5)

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

func _game(id: int = 1) -> MemoryGame:
	var store := MemoryCampaignStore.new()
	for previous in range(1, id): store.record(previous, 1, 8, 10, 100)
	var game := MemoryGame.new()
	game.campaign_enabled = true
	game.muted = true
	game.size = Vector2(390, 844)
	add_child(game)
	await get_tree().create_timer(0.85).timeout
	return game

func _pair(game: MemoryGame, kind: int) -> void:
	game.flip(game.deck.find(kind))
	game.flip(game.deck.rfind(kind))
	await get_tree().create_timer(0.6).timeout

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
	game = await _game(41)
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
	game = await _game(4)
	assert_bool(game.locked).is_true()
	game.start_level(1)
	await get_tree().create_timer(4.0).timeout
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
	for dimensions in [Vector2i(320, 568), Vector2i(390, 844), Vector2i(834, 1194), Vector2i(1194, 834), Vector2i(507, 834), Vector2i(844, 390)]:
		viewport.size = dimensions
		for id in [1, 18, 31, 41, 51, 61, 71, 98, 100]:
			game.level_id = id
			game.restart()
			for frame in range(8): await get_tree().process_frame
			var page := game.get_node("PageScroll") as ScrollContainer
			assert_float(page.get_child(0).get_combined_minimum_size().x).is_less_equal(float(dimensions.x))
			for card in game.cards:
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

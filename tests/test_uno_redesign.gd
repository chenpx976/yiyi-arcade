class_name TestUnoRedesign
extends GdUnitTestSuite

func _game(dimensions: Vector2i) -> UnoGame:
	var viewport := auto_free(SubViewport.new()) as SubViewport
	viewport.size = dimensions
	add_child(viewport)
	var game := UnoGame.new()
	game.theme = ArcadeUI.make_theme()
	game.size = Vector2(dimensions)
	viewport.add_child(game)
	game.restart()
	await _settle()
	return game

func _settle() -> void:
	for i in range(12): await get_tree().process_frame

func test_cards_keep_exact_values_and_share_generated_atlas() -> void:
	var game := await _game(Vector2i(440, 956))
	game.rules.hands[0] = [{"color":0,"value":"reverse"},{"color":1,"value":"skip"},{"color":-1,"value":"wild"},{"color":-1,"value":"+4"}]
	game.refresh()
	await _settle()
	assert_int(UnoCard.ATLAS.get_width()).is_equal(1536)
	for i in range(4):
		var button: UnoCard = game.hand_row.get_child(i)
		assert_dict(button.card).is_equal(game.rules.hands[0][i])
		assert_str(button.text).is_equal(game._card_caption(button.card))
	assert_str(game.hand_row.get_child(0).text).is_equal("反转")
	assert_str(game.hand_row.get_child(1).text).is_equal("跳过")

func test_phone_actions_fit_normal_and_wild_color_selection() -> void:
	for dimensions in [Vector2i(320,568),Vector2i(440,780),Vector2i(440,956)]:
		var game := await _game(dimensions)
		for wild in [false,true]:
			if wild:
				game.rules.hands[0] = [{"color":-1,"value":"wild"},{"color":0,"value":"2"}]
				game._play(0)
			await _settle()
			var scroll: ScrollContainer = game.get_node("PageScroll")
			assert_float(scroll.get_child(0).get_combined_minimum_size().x).is_less_equal(float(dimensions.x))
			assert_float(game.pass_button.get_global_rect().end.y if wild else game.draw_button.get_global_rect().end.y).is_less_equal(float(dimensions.y))
			if wild:
				assert_int(game.color_picker.get_child_count()).is_equal(4)
				game._pass()
				assert_int(game.selected_wild).is_equal(-1)
				assert_int(game.rules.hands[0].size()).is_equal(2)

func test_setup_defaults_to_medium_and_requires_start() -> void:
	var game := auto_free(UnoGame.new()) as UnoGame
	game.size = Vector2(320, 568)
	add_child(game)
	await _settle()
	assert_bool(game.choosing_difficulty).is_true()
	assert_int(game.rules.difficulty).is_equal(UnoRules.Difficulty.MEDIUM)
	var before: Array = game.rules.hands[0].duplicate(true)
	game._draw_card()
	game._play(0)
	assert_array(game.rules.hands[0]).is_equal(before)
	game.rules.turn = 1
	game._process(10)
	assert_int(game.rules.turn).is_equal(1)
	game.difficulty_buttons[2].pressed.emit()
	game.setup_panel.find_child("StartUno", true, false).pressed.emit()
	await _settle()
	assert_bool(game.choosing_difficulty).is_false()
	assert_int(game.rules.difficulty).is_equal(UnoRules.Difficulty.HARD)
	assert_int(game.rules.hands.size()).is_equal(4)
	for hand in game.rules.hands: assert_int(hand.size()).is_equal(7)
	for player in [1, 2, 3]:
		assert_object(game.table_content.find_child("Seat%d" % player, true, false)).is_not_null()
	game.show_setup()
	assert_bool(game.choosing_difficulty).is_true()
	assert_int(game.rules.difficulty).is_equal(UnoRules.Difficulty.HARD)

func test_setup_stops_background_hand_from_consuming_native_touches() -> void:
	var game := await _game(Vector2i(320, 568))
	var viewport := game.get_viewport()
	var point := game.hand_row.get_global_rect().get_center()
	var touch := InputEventScreenTouch.new()
	touch.index = 7
	touch.position = point
	touch.pressed = true
	viewport.push_input(touch, true)
	assert_int(game.hand_row.touch_id).is_equal(7)
	game.show_setup()
	assert_int(game.hand_row.touch_id).is_equal(-1)
	viewport.push_input(touch, true)
	assert_int(game.hand_row.touch_id).is_equal(-1)
	touch.pressed = false
	touch.canceled = true
	viewport.push_input(touch, true)
	game.restart()
	await _settle()
	touch.position = game.hand_row.get_global_rect().get_center()
	touch.pressed = true
	touch.canceled = false
	viewport.push_input(touch, true)
	assert_int(game.hand_row.touch_id).is_equal(7)
	touch.pressed = false
	touch.canceled = true
	viewport.push_input(touch, true)
	assert_int(game.hand_row.touch_id).is_equal(-1)

func test_four_player_wrap_penalty_scoring_and_stalemate() -> void:
	var rules := UnoRules.new()
	rules.start()
	assert_int(rules.deck.size()).is_equal(79)
	rules.turn = 3
	rules.current_color = 0
	rules.hands[3] = [{"color":0,"value":"+2"}, {"color":1,"value":"9"}]
	var before: int = rules.hands[0].size()
	rules.play(0)
	assert_int(rules.hands[0].size()).is_equal(before + 2)
	assert_int(rules.turn).is_equal(1)
	rules.hands = [[{"color":0,"value":"1"}], [{"color":0,"value":"2"}], [], [{"color":-1,"value":"wild"}]]
	rules.winner = 2
	assert_int(rules.round_points()).is_equal(53)
	rules.winner = -1
	rules.deck.clear()
	rules.discard = [{"color":0,"value":"5"}]
	for i in range(3): rules.draw_turn()
	assert_int(rules.winner).is_equal(-1)
	rules.draw_turn()
	assert_int(rules.winner).is_equal(-2)

func test_all_difficulties_finish_and_conserve_cards() -> void:
	for level in range(3):
		for game_seed in range(10):
			seed(game_seed)
			var rules := UnoRules.new()
			rules.difficulty = level as UnoRules.Difficulty
			rules.start()
			var steps := 0
			while rules.winner == -1 and steps < 2000:
				rules.ai_step()
				steps += 1
				var count := rules.deck.size() + rules.discard.size()
				for hand in rules.hands: count += hand.size()
				assert_int(count).is_equal(108)
			assert_int(rules.winner).is_not_equal(-1)

func test_hard_interrupts_while_medium_manages_own_colors() -> void:
	for level in [UnoRules.Difficulty.MEDIUM, UnoRules.Difficulty.HARD]:
		var rules := UnoRules.new()
		rules.start()
		rules.difficulty = level
		rules.current_color = 0
		rules.discard = [{"color":0,"value":"skip"}]
		rules.hands[0] = [{"color":0,"value":"9"},{"color":1,"value":"skip"},{"color":0,"value":"8"},{"color":0,"value":"7"}]
		rules.hands[1] = [{"color":2,"value":"4"}]
		rules.ai_step()
		assert_str(rules.discard.back().value).is_equal("skip" if level == UnoRules.Difficulty.HARD else "9")

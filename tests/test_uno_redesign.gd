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

class_name TestUnoFan
extends GdUnitTestSuite

func _game(dimensions: Vector2i, count: int) -> UnoGame:
	var viewport := auto_free(SubViewport.new()) as SubViewport
	viewport.size = dimensions
	add_child(viewport)
	var game := UnoGame.new()
	game.theme = ArcadeUI.make_theme()
	game.size = Vector2(dimensions)
	viewport.add_child(game)
	game.restart()
	game.rules.hands[0] = []
	for i in range(count): game.rules.hands[0].append({"color":0,"value":str(i%10)})
	game.rules.turn = 0
	game.rules.current_color = 0
	game.refresh()
	await _settle()
	return game

func _settle() -> void:
	for frame in range(12): await get_tree().process_frame

func test_fan_layers_and_rotated_hit_areas_remain_reachable() -> void:
	for count in [7,14,21]:
		var game := await _game(Vector2i(440,956), count)
		assert_int(game.hand_row.rows).is_equal(count / 7)
		assert_float(game.hand_row.get_child(0).rotation).is_less(0)
		assert_float(game.hand_row.get_child(6).rotation).is_greater(0)
		var reachable := {}
		for y in range(0, int(game.hand_row.size.y), 3):
			for x in range(0, int(game.hand_row.size.x), 3):
				var hit := game.hand_row.card_at(game.hand_row.global_position + Vector2(x,y))
				if hit >= 0: reachable[hit] = true
		assert_int(reachable.size()).is_equal(count)
		assert_float(game.draw_button.get_global_rect().end.y).is_less_equal(956)

func test_large_hands_page_without_playing_and_keep_short_phone_actions_visible() -> void:
	for dimensions in [Vector2i(440,780), Vector2i(320,568)]:
		var game := await _game(dimensions, 30)
		var before: Array = game.rules.hands[0].duplicate(true)
		assert_float(game.draw_button.get_global_rect().end.y).is_less_equal(float(dimensions.y))
		game._hand_page(ceili(30.0 / game.hand_row.page_capacity) - 1)
		await _settle()
		assert_int(game.hand_row.page_index).is_equal(ceili(30.0 / game.hand_row.page_capacity) - 1)
		assert_bool(game.hand_row.get_child(0).visible).is_false()
		assert_bool(game.hand_row.get_child(29).visible).is_true()
		assert_array(game.rules.hands[0]).is_equal(before)
		game.rules.hands[0][0] = {"color":-1,"value":"wild"}
		game._play(0)
		await _settle()
		assert_float(game.pass_button.get_global_rect().end.y).is_less_equal(float(dimensions.y))

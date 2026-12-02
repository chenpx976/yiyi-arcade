class_name TestMobile
extends GdUnitTestSuite

func before() -> void:
	ArcadeProgress.storage_path = "user://test_mobile_progress.cfg"

func before_test() -> void:
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("test_mobile_progress_session_"):
			DirAccess.remove_absolute("user://" + file)

func after() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArcadeProgress.storage_path))
	ArcadeProgress.storage_path = "user://arcade_progress.cfg"

func _make_app(dimensions: Vector2i) -> Control:
	var viewport := auto_free(SubViewport.new()) as SubViewport
	viewport.size = dimensions
	viewport.world_2d = World2D.new()
	add_child(viewport)
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	viewport.add_child(app)
	await _settle()
	return app

func _settle() -> void:
	for _frame in range(8):
		await get_tree().process_frame

func test_phone_widths_have_no_horizontal_page_overflow() -> void:
	for dimensions in [Vector2i(320, 568), Vector2i(360, 640), Vector2i(390, 844), Vector2i(430, 932), Vector2i(744, 1133), Vector2i(768, 1024), Vector2i(820, 1180), Vector2i(834, 1194), Vector2i(1024, 1366), Vector2i(1194, 834), Vector2i(1366, 1024), Vector2i(507, 1024), Vector2i(694, 1024), Vector2i(844, 390)]:
		var app := await _make_app(dimensions)
		assert_int(app.home_grid.columns).is_equal(1 if dimensions.x < 700 else (2 if dimensions.x < 1040 else 3))
		var home: ScrollContainer = app.screen
		assert_float(home.get_child(0).get_combined_minimum_size().x).is_less_equal(float(dimensions.x))
		for id in LibraryStore.IDS:
			app.open_game(id)
			await _settle()
			var page: ScrollContainer = app.screen.get_node("PageScroll")
			assert_float(page.get_child(0).get_combined_minimum_size().x).is_less_equal(float(dimensions.x))
			if id == "uno":
				app.screen.restart()
				app.screen.rules.hands[0] = [{"color": -1, "value": "wild"}]
				app.screen._play(0)
				await _settle()
				assert_float(page.get_child(0).get_combined_minimum_size().x).is_less_equal(float(dimensions.x))
				assert_bool(app.screen.color_picker.visible).is_true()

func test_resize_keeps_current_memory_round_and_fruit_physics_world() -> void:
	var app := await _make_app(Vector2i(390, 844))
	app.open_game("memory")
	await _settle()
	var memory: MemoryGame = app.screen
	await _wait_memory_ready(memory)
	memory.flip(0)
	var previous_deck := memory.deck.duplicate()
	app.get_viewport().size = Vector2i(1200, 820)
	await _settle()
	assert_array(memory.deck).is_equal(previous_deck)
	assert_array(memory.opened).is_equal([0])
	assert_bool(memory.content.vertical).is_true()
	app.open_game("watermelon")
	await _settle()
	var game: WatermelonGame = app.screen
	var fruit := game.board.spawn(2, Vector2(100, 300))
	fruit.freeze = true
	app.get_viewport().size = Vector2i(390, 844)
	await _settle()
	assert_int(game.board.fruits.size()).is_equal(1)
	assert_vector(fruit.position).is_equal(Vector2(100, 300))
	assert_vector(game.board.get_viewport().size_2d_override).is_equal(Vector2i(432, 510))
	assert_float(game.stage.viewport_box.scale.x).is_less(1.0)

func _touch(index: int, pos: Vector2, pressed: bool, canceled: bool = false) -> InputEventScreenTouch:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = pos
	event.pressed = pressed
	event.canceled = canceled
	return event

func test_touch_drag_multitouch_and_cancel_drop_exactly_once() -> void:
	var app := await _make_app(Vector2i(390, 844))
	app.open_game("watermelon")
	await _settle()
	var board: FruitBoard = app.screen.board
	var viewport := board.get_viewport()
	viewport.push_input(_touch(0, Vector2(90, 200), true), true)
	viewport.push_input(_touch(1, Vector2(300, 200), true), true)
	viewport.push_input(_touch(1, Vector2(300, 200), false), true)
	assert_int(board.fruits.size()).is_equal(0)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(240, 220)
	viewport.push_input(drag, true)
	assert_float(board.aim).is_equal(240.0)
	viewport.push_input(_touch(0, Vector2(240, 220), false), true)
	assert_int(board.fruits.size()).is_equal(1)
	assert_float(board.fruits[0].position.x).is_equal(240.0)
	board.cooldown = 0
	# An emulated mouse release following a touch must not produce a second fruit.
	var mouse := InputEventMouseButton.new()
	mouse.device = -1
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.position = Vector2(240, 220)
	board._gui_input(mouse)
	assert_int(board.fruits.size()).is_equal(1)
	viewport.push_input(_touch(0, Vector2(100, 200), true), true)
	viewport.push_input(_touch(0, Vector2(100, 200), false, true), true)
	assert_int(board.fruits.size()).is_equal(1)
	viewport.push_input(_touch(0, Vector2(100, 200), true), true)
	viewport.push_input(_touch(0, Vector2(-20, 200), false), true)
	assert_int(board.fruits.size()).is_equal(1)

func test_safe_area_padding_reduces_screen_without_hiding_controls() -> void:
	var app := await _make_app(Vector2i(390, 844))
	app.safe_frame.add_theme_constant_override("margin_top", 47)
	app.safe_frame.add_theme_constant_override("margin_bottom", 34)
	app.open_game("uno")
	await _settle()
	assert_float(app.screen.position.y).is_equal(47.0)
	assert_float(app.screen.size.y).is_equal(763.0)
	assert_float(app.screen.draw_button.get_global_rect().end.y).is_less_equal(810.0)

func test_scaled_stage_forwards_touch_without_scrolling_page() -> void:
	var app := await _make_app(Vector2i(390, 844))
	app.open_game("watermelon")
	await _settle()
	var game: WatermelonGame = app.screen
	var viewport := app.get_viewport()
	var box := game.stage.viewport_box
	var start := box.global_position + Vector2(100, 200) * box.scale
	var finish := box.global_position + Vector2(260, 180) * box.scale
	viewport.push_input(_touch(0, start, true), true)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = finish
	drag.relative = finish - start
	viewport.push_input(drag, true)
	viewport.push_input(_touch(0, finish, false), true)
	assert_int(game.board.fruits.size()).is_equal(1)
	if game.board.fruits.size() == 1:
		assert_float(game.board.fruits[0].position.x).is_equal_approx(260.0, 0.1)
	assert_int(game.get_node("PageScroll").scroll_vertical).is_equal(0)

func test_uno_hand_drag_does_not_accidentally_play_a_card() -> void:
	var app := await _make_app(Vector2i(390, 844))
	app.open_game("uno")
	await _settle()
	var game: UnoGame = app.screen
	game.restart()
	var before: Array = game.rules.hands[0].duplicate(true)
	var viewport := app.get_viewport()
	var start := game.hand_row.global_position + Vector2(250, 45)
	viewport.push_input(_touch(0, start, true), true)
	for offset in [30, 70, 120]:
		var drag := InputEventScreenDrag.new()
		drag.index = 0
		drag.position = start - Vector2(offset, 0)
		drag.relative = Vector2(-40, 0)
		viewport.push_input(drag, true)
		await get_tree().process_frame
	viewport.push_input(_touch(0, start - Vector2(120, 0), false), true)
	assert_int(game.hand_row.page_index).is_equal(0)
	assert_array(game.rules.hands[0]).is_equal(before)
	assert_int(game.rules.turn).is_equal(0)

func test_uno_touch_tap_plays_card_and_wild_can_be_canceled() -> void:
	var app := await _make_app(Vector2i(390, 844))
	app.open_game("uno")
	await _settle()
	var game: UnoGame = app.screen
	game.restart()
	game.rules.hands[0] = [{"color": -1, "value": "wild"}, {"color": 0, "value": "3"}]
	game.refresh()
	await _settle()
	var point: Vector2 = game.hand_row.get_child(0).get_global_rect().get_center()
	app.get_viewport().push_input(_touch(0, point, true), true)
	app.get_viewport().push_input(_touch(0, point, false), true)
	assert_int(game.selected_wild).is_equal(0)
	assert_bool(game.color_picker.visible).is_true()
	game._pass()
	assert_int(game.selected_wild).is_equal(-1)
	assert_int(game.rules.hands[0].size()).is_equal(2)
	await _settle()
	point = game.hand_row.get_child(0).get_global_rect().get_center()
	app.get_viewport().push_input(_touch(0, point, true), true)
	app.get_viewport().push_input(_touch(0, point, false), true)
	game._choose_color(2)
	assert_int(game.rules.hands[0].size()).is_equal(1)
	assert_int(game.rules.current_color).is_equal(2)
	assert_int(game.rules.turn).is_equal(1)

func test_retina_windows_use_points_not_aspect_ratio() -> void:
	assert_vector(DeviceLayout.logical_size(Vector2i(1170, 2532), 3)).is_equal(Vector2i(390, 844))
	assert_vector(DeviceLayout.logical_size(Vector2i(1668, 2388), 2)).is_equal(Vector2i(834, 1194))
	assert_vector(DeviceLayout.logical_size(Vector2i(2388, 1668), 2)).is_equal(Vector2i(1194, 834))
	assert_vector(DeviceLayout.logical_size(Vector2i(1014, 2048), 2)).is_equal(Vector2i(507, 1024))

func test_safe_area_updates_when_rotating_and_clears_stale_insets() -> void:
	var app := await _make_app(Vector2i(390, 844))
	app.apply_safe_area(Rect2i(0, 141, 1170, 2289), Vector2i(1170, 2532))
	await _settle()
	assert_float(app.screen.position.y).is_equal(47.0)
	assert_float(app.screen.size.y).is_equal(763.0)
	app.get_viewport().size = Vector2i(844, 390)
	await _settle()
	app.apply_safe_area(Rect2i(141, 0, 2250, 1107), Vector2i(2532, 1170))
	await _settle()
	assert_float(app.screen.position.x).is_equal(47.0)
	assert_float(app.screen.position.y).is_equal(0.0)
	assert_float(app.screen.size.x).is_equal(750.0)
	app.apply_safe_area(Rect2i(), Vector2i(2532, 1170))
	await _settle()
	assert_vector(app.screen.position).is_equal(Vector2.ZERO)

func test_ipad_rotation_and_split_view_keep_all_game_state() -> void:
	var app := await _make_app(Vector2i(834, 1194))
	app.open_game("memory")
	var memory: MemoryGame = app.screen
	await _wait_memory_ready(memory)
	memory.flip(0)
	var deck := memory.deck.duplicate()
	for dimensions in [Vector2i(1194, 834), Vector2i(507, 834), Vector2i(834, 1194)]:
		app.get_viewport().size = dimensions
		await _settle()
		assert_float(memory.cards.back().get_global_rect().end.y).is_less_equal(memory.get_global_rect().end.y)
		assert_array(memory.deck).is_equal(deck)
		assert_array(memory.opened).is_equal([0])
		assert_float(memory.cards[0].size.x).is_greater_equal(44.0)
	app.open_game("watermelon")
	await _settle()
	var fruit_game: WatermelonGame = app.screen
	fruit_game.board.active_touch = 7
	fruit_game.board.pointer_down = true
	var fruit := fruit_game.board.spawn(3, Vector2(200, 400))
	fruit.freeze = true
	for dimensions in [Vector2i(1194, 834), Vector2i(507, 834), Vector2i(834, 1194)]:
		app.get_viewport().size = dimensions
		await _settle()
		assert_int(fruit_game.board.fruits.size()).is_equal(1)
		assert_int(fruit_game.board.active_touch).is_equal(-1)
		assert_bool(fruit_game.board.pointer_down).is_false()
		assert_vector(fruit_game.board.get_viewport().size_2d_override).is_equal(Vector2i(432, 510))
	assert_float(fruit_game.stage.viewport_box.scale.x).is_greater(1.0)
	app.open_game("uno")
	await _settle()
	var uno: UnoGame = app.screen
	var hand: Array = uno.rules.hands[0].duplicate(true)
	for dimensions in [Vector2i(1194, 834), Vector2i(507, 834), Vector2i(834, 1194)]:
		app.get_viewport().size = dimensions
		await _settle()
		assert_array(uno.rules.hands[0]).is_equal(hand)
		assert_int(uno.rules.turn).is_equal(0)

func test_primary_play_areas_take_priority_over_controls() -> void:
	for dimensions in [Vector2i(320, 568), Vector2i(390, 844), Vector2i(834, 1194), Vector2i(1194, 834)]:
		var app := await _make_app(dimensions)
		app.open_game("memory")
		await _settle()
		var memory: MemoryGame = app.screen
		assert_float(memory.grid.size.y).is_greater(float(dimensions.y) * 0.45)
		assert_float(memory.cards.back().get_global_rect().end.y).is_less_equal(float(dimensions.y))
		app.open_game("watermelon")
		await _settle()
		var melon: WatermelonGame = app.screen
		var displayed := Vector2(melon.board.get_viewport().size_2d_override) * melon.stage.viewport_box.scale
		if dimensions.x < 900:
			assert_float(displayed.x).is_greater(float(dimensions.x) * 0.86)
		else:
			assert_float(displayed.y).is_greater(float(dimensions.y) * 0.80)
		app.open_game("uno")
		(app.screen as UnoGame).restart()
		await _settle()
		var uno: UnoGame = app.screen
		var play_height: float = uno.table_content.get_parent().size.y + uno.hand_row.size.y
		assert_float(play_height).is_greater(float(dimensions.y) * 0.65)
		assert_float(uno.draw_button.get_global_rect().end.y).is_less_equal(float(dimensions.y))

func _wait_memory_ready(game: MemoryGame) -> void:
	for _tick in range(80):
		if not game.locked:
			break
		await get_tree().create_timer(0.1).timeout
	assert_bool(game.locked).is_false()
	assert_bool(game.preview_done).is_true()

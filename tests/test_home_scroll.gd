class_name TestHomeScroll
extends GdUnitTestSuite

func before_test() -> void:
	# ScrollContainer consumes the emulated mouse stream on touch devices.
	Input.emulate_touch_from_mouse = true

func after_test() -> void:
	Input.emulate_touch_from_mouse = false

func _app() -> Control:
	var viewport := auto_free(SubViewport.new()) as SubViewport
	viewport.size = Vector2i(440, 956)
	viewport.world_2d = World2D.new()
	viewport.handle_input_locally = true
	add_child(viewport)
	viewport.notify_mouse_entered()
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	viewport.add_child(app)
	for frame in range(12): await get_tree().process_frame
	return app

func _touch(viewport: Viewport, point: Vector2, pressed: bool) -> void:
	# Match the pointer-position update emitted before a browser touch click.
	if pressed:
		var motion := InputEventMouseMotion.new()
		motion.position = point
		motion.global_position = point
		viewport.push_input(motion, true)
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.position = point
	event.global_position = point
	event.pressed = pressed
	viewport.push_input(event, true)

func test_swipes_from_cover_text_and_buttons_scroll_without_activation() -> void:
	var app := await _app()
	var home: ScrollContainer = app.screen
	var card: Control = app.home_grid.get_child(1)
	var body: Control = card.get_child(0)
	var targets: Array[Control] = [body.get_child(0), body.get_child(1).get_child(0), card.find_child("Play_*", true, false), card.find_child("Favorite_*", true, false)]
	var favorites: Array = app.store.favorites.duplicate()
	for target in targets:
		home.scroll_vertical = 0
		for frame in range(4): await get_tree().process_frame
		var point := target.get_global_rect().get_center()
		_touch(app.get_viewport(), point, true)
		for step in range(5):
			var drag := InputEventMouseMotion.new()
			drag.button_mask = MOUSE_BUTTON_MASK_LEFT
			drag.position = point - Vector2(0, (step + 1) * 24)
			drag.relative = Vector2(0, -24)
			app.get_viewport().push_input(drag, true)
			await get_tree().process_frame
		_touch(app.get_viewport(), point - Vector2(0, 120), false)
		assert_bool(app.screen == home).is_true()
		assert_array(app.store.favorites).is_equal(favorites)
		assert_int(home.scroll_vertical).is_greater(60)

func test_tap_still_opens_game_and_desktop_wheel_scrolls() -> void:
	var app := await _app()
	var home: ScrollContainer = app.screen
	Input.emulate_touch_from_mouse = false
	var wheel := InputEventMouseButton.new()
	wheel.position = app.home_grid.get_child(1).get_global_rect().get_center()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	app.get_viewport().push_input(wheel, true)
	wheel.pressed = false
	app.get_viewport().push_input(wheel, true)
	assert_int(home.scroll_vertical).is_greater(0)
	home.scroll_vertical = 0
	for frame in range(4): await get_tree().process_frame
	Input.emulate_touch_from_mouse = true
	var play: Button = home.find_child("Play_uno", true, false)
	var point := play.get_global_rect().get_center()
	_touch(app.get_viewport(), point, true)
	await get_tree().process_frame
	_touch(app.get_viewport(), point, false)
	assert_str(app.current_game_id).is_equal("uno")

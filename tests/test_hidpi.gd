class_name TestHiDPI
extends GdUnitTestSuite

func _settle() -> void:
	for frame in range(8):
		await get_tree().process_frame

func _viewport(points: Vector2i, density: float) -> SubViewport:
	var viewport := auto_free(SubViewport.new()) as SubViewport
	viewport.size = Vector2i(Vector2(points) * density)
	viewport.size_2d_override = points
	viewport.size_2d_override_stretch = true
	viewport.world_2d = World2D.new()
	add_child(viewport)
	return viewport

func test_render_budget_handles_fractional_density_and_extreme_sizes() -> void:
	assert_vector(DeviceLayout.bounded_render_size(Vector2(487.5, 1055))).is_equal(Vector2i(488, 1055))
	for pixels in [Vector2(4095.1, 2048.1), Vector2(8000, 6000), Vector2(100000, 1), Vector2.ZERO]:
		var result := DeviceLayout.bounded_render_size(pixels)
		assert_int(result.x).is_between(2, 4096)
		assert_int(result.y).is_between(2, 4096)
		assert_int(result.x * result.y).is_less_equal(DeviceLayout.MAX_RENDER_PIXELS)

func test_fruit_density_changes_preserve_world_and_touch_coordinates() -> void:
	var viewport := _viewport(Vector2i(390, 844), 1)
	var stage := FruitStage.new()
	stage.position = Vector2(12, 70)
	stage.size = Vector2(366, 600)
	viewport.add_child(stage)
	await _settle()
	var fruit := stage.board.spawn(2, Vector2(180, 350))
	fruit.freeze = true
	var logical_size := stage.board.size
	for density in [1.0, 1.25, 2.0, 3.0]:
		viewport.size = Vector2i(Vector2(390, 844) * density)
		await _settle()
		var displayed := stage.viewport_box.size * stage.viewport_box.scale
		assert_vector(stage.viewport.size).is_equal(Vector2i(ceil(displayed * density)))
		assert_vector(stage.board.size).is_equal(logical_size)
		assert_vector(fruit.position).is_equal(Vector2(180, 350))
		assert_vector(stage.viewport.get_visible_rect().size).is_equal(Vector2(432, 510))
		stage.board.cooldown = 0
		var before := stage.board.fruits.size()
		var target := Vector2(250, 180)
		var point := stage.viewport_box.get_global_transform_with_canvas() * target
		for pressed in [true, false]:
			var event := InputEventScreenTouch.new()
			event.index = 0
			event.position = point
			event.pressed = pressed
			viewport.push_input(event, true)
		assert_int(stage.board.fruits.size()).is_equal(before + 1)
		assert_float(stage.board.fruits.back().position.x).is_equal_approx(250, 0.1)

func test_dice_density_updates_without_logical_resize_or_reset() -> void:
	var viewport := _viewport(Vector2i(390, 844), 1)
	var board := DiceBoard.new()
	board.size = Vector2(350, 520)
	viewport.add_child(board)
	await _settle()
	board.reset_dice(3)
	await get_tree().physics_frame
	var original := board.physics.bodies[0]
	for density in [1.0, 1.25, 2.0, 3.0]:
		viewport.size = Vector2i(Vector2(390, 844) * density)
		await _settle()
		assert_vector(board.scene_view.size).is_equal(Vector2i(ceil(board.size * density)))
		assert_vector(board.size).is_equal(Vector2(350, 520))
		assert_object(board.physics.bodies[0]).is_same(original)
		assert_int(board.physics.bodies.size()).is_equal(3)

func test_parent_scale_is_included_once_in_render_resolution() -> void:
	var viewport := _viewport(Vector2i(390, 844), 3)
	var parent := Control.new()
	parent.scale = Vector2(0.5, 0.75)
	viewport.add_child(parent)
	var item := Control.new()
	parent.add_child(item)
	assert_vector(DeviceLayout.render_size(item, Vector2(100, 200))).is_equal(Vector2i(150, 450))

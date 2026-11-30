class_name FruitStage
extends Control

# Render a fixed physics world into a scaled viewport. Resizing the phone must
# never resize collision shapes or change the physical fruit/container ratios.
var board := FruitBoard.new()
var viewport_box: SubViewportContainer
var max_display_height := 510.0

func _ready() -> void:
	viewport_box = SubViewportContainer.new()
	viewport_box.stretch = false
	# Handle pointer capture explicitly, including releases outside the board.
	# This also prevents the surrounding ScrollContainer from stealing drags.
	viewport_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(viewport_box)
	viewport_box.set_process_input(false)
	viewport_box.set_process_unhandled_input(false)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(int(FruitBoard.WIDTH), int(FruitBoard.HEIGHT))
	viewport.world_2d = World2D.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.handle_input_locally = true
	viewport_box.add_child(viewport)
	viewport.add_child(board)
	board.size = Vector2(FruitBoard.WIDTH, FruitBoard.HEIGHT)
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	# A rotation/window resize invalidates the in-progress gesture coordinates.
	board.active_touch = -1
	board.pointer_down = false
	var width := minf(size.x, max_display_height * FruitBoard.WIDTH / FruitBoard.HEIGHT)
	if width <= 0 or not is_instance_valid(viewport_box):
		return
	var factor := width / FruitBoard.WIDTH
	custom_minimum_size.y = FruitBoard.HEIGHT * factor
	viewport_box.scale = Vector2.ONE * factor
	viewport_box.position = Vector2((size.x - width) / 2.0, maxf(0, (size.y - FruitBoard.HEIGHT * factor) / 2.0))

func _input(event: InputEvent) -> void:
	if not is_instance_valid(viewport_box) or not is_visible_in_tree():
		return
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouse):
		return
	if event is InputEventMouse and event.device == -1:
		return
	var point: Vector2 = viewport_box.get_global_transform_with_canvas().affine_inverse() * event.position
	var inside := Rect2(Vector2.ZERO, Vector2(FruitBoard.WIDTH, FruitBoard.HEIGHT)).has_point(point)
	var local_event := event.duplicate() as InputEvent
	local_event.position = point
	if event is InputEventScreenTouch:
		if (event.pressed and inside) or (not event.pressed and event.index == board.active_touch):
			board._input(local_event)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if event.index == board.active_touch:
			board._input(local_event)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		if inside:
			board._gui_input(local_event)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if inside:
			board._gui_input(local_event)
			get_viewport().set_input_as_handled()
		elif not event.pressed and board.pointer_down:
			board.pointer_down = false
			get_viewport().set_input_as_handled()

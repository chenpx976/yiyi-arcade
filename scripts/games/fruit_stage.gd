class_name FruitStage
extends Control

# Keep world coordinates fixed; only the render texture follows display density.
var board := FruitBoard.new()
var viewport_box: Control
var viewport: SubViewport
var max_display_height := 510.0

func _ready() -> void:
	viewport_box = Control.new()
	viewport_box.size = Vector2(FruitBoard.WIDTH, FruitBoard.HEIGHT)
	# Handle pointer capture explicitly, including releases outside the board.
	# This also prevents the surrounding ScrollContainer from stealing drags.
	viewport_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(viewport_box)
	viewport_box.set_process_input(false)
	viewport_box.set_process_unhandled_input(false)
	viewport = SubViewport.new()
	viewport.size_2d_override = Vector2i(int(FruitBoard.WIDTH), int(FruitBoard.HEIGHT))
	viewport.size_2d_override_stretch = true
	viewport.size = viewport.size_2d_override
	viewport.transparent_bg = true
	viewport.world_2d = World2D.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.handle_input_locally = true
	viewport_box.add_child(viewport)
	var picture := TextureRect.new()
	var canvas_material := CanvasItemMaterial.new()
	canvas_material.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	picture.material = canvas_material
	picture.texture = viewport.get_texture()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport_box.add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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

func _process(_delta: float) -> void:
	# Density can change without logical Control.resized (browser zoom / moving monitors).
	if is_visible_in_tree():
		_sync_resolution()

func _sync_resolution() -> void:
	if not is_instance_valid(viewport):
		return
	var desired := DeviceLayout.render_size(viewport_box, viewport_box.size)
	if viewport.size != desired:
		viewport.size = desired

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

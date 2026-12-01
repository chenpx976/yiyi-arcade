extends PanelContainer

signal activated
var pressed_at := Vector2.ZERO
var pending := false
var touch_index := -1
var scroll_origin := 0
var scroll: ScrollContainer

func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var ancestor := get_parent()
	while ancestor:
		if ancestor is ScrollContainer:
			scroll = ancestor
			break
		ancestor = ancestor.get_parent()
	_pass_content(self)

func _pass_content(node: Node) -> void:
	for child in node.get_children():
		if child is BaseButton: continue
		if child is Control: child.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pass_content(child)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if touch_index >= 0:
				pending = false
				return
			touch_index = event.index
			_begin(event.position)
		elif event.index == touch_index:
			touch_index = -1
			_finish(event.position, event.canceled)
	elif event is InputEventScreenDrag and event.index == touch_index:
		if event.position.distance_to(pressed_at) > 10: pending = false
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.pressed: _begin(event.position)
		else: _finish(event.position, false)
	elif event is InputEventMouseMotion and pending:
		if event.position.distance_to(pressed_at) > 10: pending = false

func _begin(point: Vector2) -> void:
	pressed_at = point
	pending = true
	scroll_origin = scroll.scroll_vertical if is_instance_valid(scroll) else 0

func _finish(point: Vector2, canceled: bool) -> void:
	var activate := pending and not canceled and Rect2(Vector2.ZERO, size).has_point(point) and point.distance_to(pressed_at) < 10
	if is_instance_valid(scroll) and absi(scroll.scroll_vertical - scroll_origin) > 3: activate = false
	pending = false
	if activate: activated.emit()

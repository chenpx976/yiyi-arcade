class_name BoardCanvas
extends Control

signal tapped(point: Vector2)
signal swiped(direction: Vector2i)
signal dragged(point: Vector2)
signal released(point: Vector2)

var gesture_surface: Control
var scene_actions: Array[Control] = []
var touch_id := -1
var pressed_at := Vector2.ZERO
var moving := false
var drag_threshold := 14.0
var mouse_down := false
var font := preload("res://assets/fonts/NotoSansCJKsc-Regular.otf")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(func():
		cancel_gesture()
		queue_redraw()
	)

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	var local: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
	if event is InputEventScreenTouch:
		var inside := Rect2(Vector2.ZERO, size).has_point(local)
		if is_instance_valid(gesture_surface):
			inside = gesture_surface.get_global_rect().has_point(event.position)
		if event.pressed and _over_scene_action(event.position): return
		if event.pressed and touch_id == -1 and inside:
			touch_id = event.index
			pressed_at = local
			moving = false
			get_viewport().set_input_as_handled()
		elif not event.pressed and event.index == touch_id:
			touch_id = -1
			get_viewport().set_input_as_handled()
			if not event.canceled:
				finish_gesture(local)
			else:
				cancel_gesture()
	elif event.index == touch_id:
		moving = moving or local.distance_to(pressed_at) > drag_threshold
		if moving:
			dragged.emit(local / size)
		get_viewport().set_input_as_handled()

func _over_scene_action(global_point: Vector2) -> bool:
	for action in scene_actions:
		if is_instance_valid(action) and action.is_visible_in_tree() and action.get_global_rect().has_point(global_point): return true
	return false

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse and event.device == -1:
		return
	if event is InputEventMouseButton and event.pressed and _over_scene_action(get_global_transform_with_canvas() * event.position): return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			mouse_down = true
			pressed_at = event.position
			moving = false
		elif mouse_down:
			mouse_down = false
			finish_gesture(event.position)
		accept_event()
	elif event is InputEventMouseMotion and mouse_down:
		moving = moving or event.position.distance_to(pressed_at) > drag_threshold
		if moving:
			dragged.emit(event.position / size)
		accept_event()

func finish_gesture(point: Vector2) -> void:
	var delta := point - pressed_at
	released.emit(point / size)
	if delta.length() >= 28:
		swiped.emit(Vector2i(signi(int(delta.x)), 0) if absf(delta.x) > absf(delta.y) else Vector2i(0, signi(int(delta.y))))
	elif not moving and Rect2(Vector2.ZERO, size).has_point(point):
		tapped.emit(point / size)

func text_at(text: String, center: Vector2, font_size: int, color: Color) -> void:
	text = LocaleText.text(text)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, center + Vector2(-width / 2, font_size * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func cancel_gesture() -> void:
	touch_id = -1
	mouse_down = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		cancel_gesture()

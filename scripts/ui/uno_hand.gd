class_name UnoHand
extends Control

signal card_chosen(index: int)
const PER_ROW := 7
const PER_PAGE := 21
var page_index := 0
var page_capacity := PER_PAGE
var card_height := 132.0
var rows := 1
var touch_id := -1
var start := Vector2.ZERO
var moved := false
var pressed_card := -1

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(arrange)

func arrange() -> void:
	cancel_gesture()
	var count := get_child_count()
	page_index = clampi(page_index, 0, maxi(0, ceili(count / float(page_capacity)) - 1))
	var first := page_index * page_capacity
	var shown := mini(page_capacity, count - first)
	rows = maxi(1, ceili(shown / float(PER_ROW)))
	var step_y := card_height * 0.67
	custom_minimum_size.y = card_height + 38 + (rows - 1) * step_y
	var card_width := card_height / 1.5
	for i in range(count):
		var card := get_child(i) as UnoCard
		card.visible = i >= first and i < first + shown
		if not card.visible: continue
		var offset := i - first
		var row := offset / PER_ROW
		var column := offset % PER_ROW
		var in_row := mini(PER_ROW, shown - row * PER_ROW)
		var step_x := minf(card_width * 0.76, (size.x - card_width - 36) / maxf(1, in_row - 1))
		var t := (float(column) / (in_row - 1) * 2 - 1) if in_row > 1 else 0.0
		card.size = Vector2(card_width, card_height)
		card.pivot_offset = card.size * 0.5
		card.position = Vector2((size.x - card_width) * 0.5 + (column - (in_row - 1) * 0.5) * step_x, 13 + row * step_y + absf(t) * 12)
		card.rotation = deg_to_rad(t * 12)
		card.queue_redraw()

func card_at(point: Vector2) -> int:
	# Last drawn card wins; never select a hidden/covered card through another.
	for i in range(get_child_count() - 1, -1, -1):
		var card := get_child(i) as Control
		if card.visible and Rect2(Vector2.ZERO, card.size).has_point(card.get_global_transform_with_canvas().affine_inverse() * point):
			return i
	return -1

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if event is InputEventScreenTouch:
		if event.pressed and touch_id < 0 and get_global_rect().has_point(event.position):
			touch_id = event.index
			_begin(event.position)
			get_viewport().set_input_as_handled()
		elif not event.pressed and event.index == touch_id:
			touch_id = -1
			if not event.canceled: _finish(event.position)
			else: cancel_gesture()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == touch_id:
		moved = moved or start.distance_to(event.position) >= 12
		get_viewport().set_input_as_handled()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse and event.device == -1: return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var point: Vector2 = get_global_transform_with_canvas() * event.position
		if event.pressed: _begin(point)
		else: _finish(point)
		accept_event()
	elif event is InputEventMouseMotion and pressed_card >= 0:
		moved = moved or start.distance_to(get_global_transform_with_canvas() * event.position) >= 12

func _begin(point: Vector2) -> void:
	start = point
	moved = false
	pressed_card = card_at(point)

func _finish(point: Vector2) -> void:
	var index := pressed_card
	pressed_card = -1
	if not moved and start.distance_to(point) < 12 and index >= 0 and index == card_at(point):
		var card := get_child(index) as UnoCard
		if not card.disabled: card_chosen.emit(index)

func cancel_gesture() -> void:
	touch_id = -1
	pressed_card = -1
	moved = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		cancel_gesture()

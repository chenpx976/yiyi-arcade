extends ScrollContainer
## Explicit touch scrolling also works in desktop Web mobile emulation. Wheel,
## trackpad and scrollbar input continue to use the engine's native behavior.
var finger := -1
var origin := Vector2.ZERO
var initial_scroll := 0
var dragging := false
var suppress_mouse := false
var touches := {}

func _ready() -> void:
	resized.connect(_cancel_touch)

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
	# A secondary modal must receive the gesture exclusively.
	var modal := get_parent()
	if modal is GameMenu:
		for child in modal.get_children():
			if child is GameMenu and child.visible: return
		for sibling in modal.get_parent().get_children():
			if sibling is GameMenu and sibling.get_index() > modal.get_index() and sibling.visible: return
	if event is InputEventScreenTouch:
		if event.pressed:
			suppress_mouse = false
			touches[event.index] = true
			if touches.size() > 1:
				_cancel_touch()
				return
			if not get_global_rect().has_point(event.position): return
			finger = event.index
			origin = event.position
			initial_scroll = scroll_vertical
			dragging = false
			suppress_mouse = false
		else:
			touches.erase(event.index)
			if event.index != finger: return
			if dragging or event.canceled:
				get_viewport().set_input_as_handled()
				_cancel_touch()
			finger = -1
	elif event is InputEventScreenDrag and event.index == finger:
		if not dragging and absf(event.position.y - origin.y) > 12:
			dragging = true
			suppress_mouse = true
			propagate_notification(Control.NOTIFICATION_SCROLL_BEGIN)
		if dragging:
			scroll_vertical = initial_scroll + roundi(origin.y - event.position.y)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION and suppress_mouse:
		get_viewport().set_input_as_handled()

func _cancel_touch() -> void:
	propagate_notification(Control.NOTIFICATION_SCROLL_BEGIN)
	propagate_notification(Control.NOTIFICATION_SCROLL_END)
	suppress_mouse = true
	dragging = false
	finger = -1

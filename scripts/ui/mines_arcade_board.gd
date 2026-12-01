class_name MinesArcadeBoard
extends BoardCanvas

signal chosen(index: int, flag: bool)
var rules: ClassicMinesRules
var offset := Vector2(12, 12)
var cell := 48.0
var finger := -1
var down := Vector2.ZERO
var previous := Vector2.ZERO
var held := 0.0
var dragging := false
var active := false
var blocked := false
var ages := {}

func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(func(): cancel_gesture(); constrain(); queue_redraw())

func constrain() -> void:
	if rules == null: return
	offset.x = clampf(offset.x, minf(12, size.x - rules.width * cell - 12), 12)
	offset.y = clampf(offset.y, minf(12, size.y - rules.height * cell - 12), 12)

func _process(dt: float) -> void:
	if blocked: return
	if active: held += dt
	var changed := false
	for i in rules.opened:
		if ages.get(i, 0.0) < 1:
			ages[i] = minf(1, ages.get(i, 0.0) + dt * 5)
			changed = true
	if changed: queue_redraw()

func _input(_event: InputEvent) -> void:
	pass

func cancel_gesture() -> void:
	super.cancel_gesture()
	active = false
	finger = -1
	dragging = false
	held = 0

func _gui_input(e: InputEvent) -> void:
	if blocked: return
	if e is InputEventScreenTouch:
		if e.pressed:
			if active: active = false; finger = -2; return
			if finger == -2: return
			finger = e.index
			begin(e.position)
		elif e.index == finger:
			finish(e.position, e.canceled)
			finger = -1
		elif finger == -2: finger = -1
	elif e is InputEventScreenDrag and e.index == finger: move(e.position)
	elif e is InputEventMouse and e.device != InputEvent.DEVICE_ID_EMULATION and finger == -1:
		if e is InputEventMouseButton:
			if e.button_index == MOUSE_BUTTON_LEFT:
				if e.pressed: begin(e.position)
				else: finish(e.position, false)
			elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
				begin(e.position); held = 1; finish(e.position, false)
		elif e is InputEventMouseMotion and active: move(e.position)

func begin(p: Vector2) -> void:
	active = true; down = p; previous = p; held = 0; dragging = false

func move(p: Vector2) -> void:
	if not active: return
	if p.distance_to(down) > 9: dragging = true
	if dragging: offset += p - previous; constrain(); queue_redraw()
	previous = p

func finish(p: Vector2, canceled: bool) -> void:
	if active and not dragging and not canceled and Rect2(Vector2.ZERO, size).has_point(p):
		var q := Vector2i((p - offset) / cell)
		if p.x >= offset.x and p.y >= offset.y and q.x >= 0 and q.y >= 0 and q.x < rules.width and q.y < rules.height:
			chosen.emit(q.y * rules.width + q.x, held >= 0.45)
	active = false

func point_at(index: int) -> Vector2:
	return (offset + (Vector2(index % rules.width, index / rules.width) + Vector2.ONE * 0.5) * cell) / size

func _draw() -> void:
	if not has_meta("immersive_scene"):
		draw_style_box(ArcadeUI.style(Color("122c39"), 18), Rect2(Vector2.ZERO, size))
	if rules == null: return
	var colors := [Color.WHITE, Color("2078b5"), Color("21805b"), Color("c45343"), Color("7355a3"), Color("923f58"), Color("127c80"), Color("333b48"), Color("666666")]
	for i in range(rules.width * rules.height):
		var rect := Rect2(offset + Vector2(i % rules.width, i / rules.width) * cell, Vector2.ONE * (cell - 3))
		if not rect.intersects(Rect2(Vector2.ZERO, size)): continue
		var open := i in rules.opened
		var color := Color("dce8e5") if open else Color("306072")
		if open: color = Color("82cbb6").lerp(color, ages.get(i, 0.0))
		draw_style_box(ArcadeUI.style(color, 7), rect)
		if not open: draw_line(rect.position + Vector2(7, 3), rect.position + Vector2(rect.size.x - 7, 3), Color("518093"), 2)
		if rules.ended and i in rules.mines and open:
			draw_rect(rect.grow(-2), Color("ff554f"), false, 3)
		var c := rect.get_center()
		if rules.ended and i in rules.flags and i not in rules.mines:
			draw_line(rect.position + Vector2(5,5), rect.end - Vector2(5,5), Color("ff554f"), 3)
			draw_line(Vector2(rect.end.x - 5, rect.position.y + 5), Vector2(rect.position.x + 5, rect.end.y - 5), Color("ff554f"), 3)
		if i in rules.flags:
			draw_line(c + Vector2(-5, -13), c + Vector2(-5, 13), Color("f9ead3"), 3)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-4,-13), c + Vector2(13,-7), c + Vector2(-4,0)]), Color("ffbc69"))
		elif rules.ended and i in rules.mines:
			draw_circle(c, 9, Color("ed796a"))
			for a in range(8):
				var v := Vector2.from_angle(a * PI / 4)
				draw_line(c + v * 7, c + v * 14, Color("ed796a"), 2)
		elif open and rules.count(i) > 0:
			var text := str(rules.count(i))
			draw_string(ThemeDB.fallback_font, c + Vector2(-7, 9), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, colors[rules.count(i)])

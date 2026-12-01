class_name SpotArcadeBoard
extends BoardCanvas

var game: SpotArcadeGame
var panels: Array[TextureRect] = []
var rects: Array[Rect2] = []
var zoomed := false
var showing_b := false
var view_offset := Vector2.ZERO
var drag_last := Vector2.INF
var clock := 0.0
var pulse := 0.0
var marked := -1
var hint_index := -1
var hint_clock := 0.0
var miss_point := Vector2(-1, -1)
var miss_clock := 0.0
const BASE = preload("res://assets/redesign/spot/tea_house_base.png")
const NIGHT_BASE = preload("res://assets/redesign/spot/observatory_base.png")
const NIGHT_EDIT = preload("res://assets/redesign/spot/observatory_edit.png")
const EDIT = preload("res://assets/redesign/spot/tea_house_edit.png")
const PATCH = preload("res://assets/redesign/spot/spot_pair.gdshader")

func _ready() -> void:
	super._ready()
	clip_contents = true
	dragged.connect(_pan_image)
	released.connect(func(_p: Vector2): drag_last = Vector2.INF)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for index in range(2):
		var panel := TextureRect.new()
		panel.texture = BASE
		panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat := ShaderMaterial.new()
		mat.shader = PATCH
		mat.set_shader_parameter("alternate", EDIT)
		panel.material = mat
		add_child(panel)
		panels.append(panel)
	resized.connect(arrange)
	arrange()

func arrange(cancel_input: bool = true) -> void:
	if cancel_input:
		cancel_gesture()
		drag_last = Vector2.INF
	rects.clear()
	var gap := 28.0
	var width := minf(size.x - 12, (size.y - (36 if zoomed else 64)) * (1.5 if zoomed else 0.75))
	width = maxf(12, width)
	if zoomed: width = maxf(width, size.x * 1.6)
	var height := width / 1.5
	var top := (size.y - (height if zoomed else height * 2 + gap)) / 2
	for index in range(2):
		var rect := Rect2(Vector2((size.x - width) / 2, top + index * (height + gap)), Vector2(width, height))
		if zoomed:
			rect.position.y = top
			rect.position += view_offset
		rects.append(rect)
		if panels.size() > index:
			panels[index].position = rect.position
			panels[index].size = rect.size
			panels[index].visible = not zoomed or index == int(showing_b)
	update_pair()

func _pan_image(normalized: Vector2) -> void:
	if not zoomed: return
	var point := normalized * size
	var previous := pressed_at if drag_last == Vector2.INF else drag_last
	view_offset += point - previous
	drag_last = point
	var limit := (rects[0].size - size).max(Vector2.ZERO) / 2 + Vector2(6, 0)
	view_offset = view_offset.clamp(-limit, limit)
	arrange(false)

func focus_detail(index: int) -> void:
	if not zoomed: return
	var target: Vector2 = game.rules.hotspot(index).get_center()
	view_offset = (Vector2(0.5, 0.5) - target) * rects[0].size
	var limit := (rects[0].size - size).max(Vector2.ZERO) / 2 + Vector2(6, 0)
	view_offset = view_offset.clamp(-limit, limit)
	arrange()

func update_pair() -> void:
	for index in range(panels.size()):
		panels[index].texture = BASE if game.rules.scene_index() == 0 else NIGHT_BASE
		var mat := panels[index].material as ShaderMaterial
		mat.set_shader_parameter("alternate", EDIT if game.rules.scene_index() == 0 else NIGHT_EDIT)
		for detail in range(6):
			var rect: Rect2 = game.rules.hotspot(detail)
			mat.set_shader_parameter("region_%d" % detail, Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y))
			var decorated := (detail + game.level) % 2 == 0
			if index == 1 and detail in game.rules.differences: decorated = not decorated
			mat.set_shader_parameter("change_%d" % detail, decorated)
	queue_redraw()

func reset_effects() -> void:
	pulse = 0
	hint_clock = 0
	miss_clock = 0
	marked = -1
	hint_index = -1
	cancel_gesture()
	update_pair()

func _process(delta: float) -> void:
	if game.orientation_blocked: return
	clock += delta
	if pulse > 0 or hint_clock > 0 or miss_clock > 0:
		pulse = maxf(0, pulse - delta)
		hint_clock = maxf(0, hint_clock - delta)
		miss_clock = maxf(0, miss_clock - delta)
		queue_redraw()

func _draw() -> void:
	# Marks are drawn by a separate foreground so the paintings remain underneath.
	if not has_node("Marks"):
		var foreground := Control.new()
		foreground.name = "Marks"
		foreground.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(foreground)
		foreground.draw.connect(_draw_marks.bind(foreground))
	get_node("Marks").queue_redraw()

func _draw_marks(layer: Control) -> void:
	for side in range(rects.size()):
		if zoomed and side != int(showing_b): continue
		var rect := rects[side]
		layer.draw_string(font, rect.position + Vector2(3, -7), "B · 寻找变化" if side else "A · " + game.rules.scene_title(), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("537a72"))
		for index in game.rules.found:
			var hotspot: Rect2 = game.rules.hotspot(index)
			var center_point: Vector2 = rect.position + hotspot.get_center() * rect.size
			var radius := maxf(13, (hotspot.size * rect.size).length() / 2)
			var expand := pulse * 10 if index == marked else 0.0
			layer.draw_arc(center_point, radius + expand, 0, TAU, 64, Color("219d87"), 2.2, true)
		if hint_clock > 0 and hint_index >= 0:
			var center_point: Vector2 = rect.position + game.rules.hotspot(hint_index).get_center() * rect.size
			layer.draw_arc(center_point, 30 + sin(clock * 5) * 4, 0, TAU, 64, Color(0.91, 0.66, 0.24, 0.8), 2, true)
	if miss_clock > 0:
		layer.draw_arc(miss_point, 12 + (0.55 - miss_clock) * 14, 0, TAU, 32, Color(0.78, 0.37, 0.25, miss_clock / 0.55), 2, true)

func panel_at(point: Vector2) -> int:
	for side in range(rects.size()):
		if zoomed and side != int(showing_b): continue
		if rects[side].has_point(point): return side
	return -1

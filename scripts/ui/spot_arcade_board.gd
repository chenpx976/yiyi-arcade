class_name SpotArcadeBoard
extends BoardCanvas

var game: SpotArcadeGame
var panels: Array[TextureRect] = []
var windows: Array[Control] = []
var marks: Array[Control] = []
var slots: Array[Rect2] = []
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
const BASES = [BASE, NIGHT_BASE, preload("res://assets/redesign/spot/greenhouse_base.png"), preload("res://assets/redesign/spot/snow_post_base.png")]
const EDITS = [EDIT, NIGHT_EDIT, preload("res://assets/redesign/spot/greenhouse_edit.png"), preload("res://assets/redesign/spot/snow_post_edit.png")]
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
		var window := Control.new()
		window.clip_contents = true
		window.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(window)
		window.add_child(panel)
		windows.append(window)
		var mark := Control.new()
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		window.add_child(mark)
		mark.draw.connect(_draw_marks.bind(mark, index))
		marks.append(mark)
		panels.append(panel)
	resized.connect(arrange)
	arrange()

func arrange(cancel_input: bool = true) -> void:
	if cancel_input:
		cancel_gesture()
		drag_last = Vector2.INF
	rects.clear()
	slots.clear()
	var gap := 28.0
	var width := maxf(12, minf(size.x - 12, (size.y - 64) * 0.75))
	var height := width / 1.5
	var top := (size.y - (height * 2 + gap)) / 2
	if zoomed:
		width = size.x - 12
		height = maxf(40, (size.y - 64) / 2)
		top = 22
	var image_size := Vector2(width, height)
	if zoomed: image_size = Vector2(maxf(size.x * 2.0, 640), maxf(size.x * 2.0, 640) / 1.5)
	var limit := (image_size - Vector2(width, height)).max(Vector2.ZERO) / 2
	view_offset = view_offset.clamp(-limit, limit) if zoomed else Vector2.ZERO
	for index in range(2):
		var slot := Rect2(Vector2((size.x - width) / 2, top + index * (height + gap)), Vector2(width, height))
		slots.append(slot)
		var rect := Rect2(slot.position + (slot.size - image_size) / 2 + view_offset, image_size)
		rects.append(rect)
		if panels.size() > index:
			windows[index].position = slot.position
			windows[index].size = slot.size
			panels[index].position = rect.position - slot.position
			panels[index].size = rect.size
	update_pair()

func _pan_image(normalized: Vector2) -> void:
	if not zoomed: return
	var point := normalized * size
	var previous := pressed_at if drag_last == Vector2.INF else drag_last
	view_offset += point - previous
	drag_last = point
	var limit := (rects[0].size - slots[0].size).max(Vector2.ZERO) / 2
	view_offset = view_offset.clamp(-limit, limit)
	arrange(false)

func focus_detail(index: int) -> void:
	if not zoomed: return
	var target: Vector2 = game.rules.hotspot(index).get_center()
	view_offset = (Vector2(0.5, 0.5) - target) * rects[0].size
	var limit := (rects[0].size - slots[0].size).max(Vector2.ZERO) / 2
	view_offset = view_offset.clamp(-limit, limit)
	arrange()

func update_pair() -> void:
	for index in range(panels.size()):
		panels[index].texture = BASES[game.rules.scene_index()]
		var mat := panels[index].material as ShaderMaterial
		mat.set_shader_parameter("alternate", EDITS[game.rules.scene_index()])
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
	for side in range(slots.size()):
		draw_string(font, slots[side].position + Vector2(3, -7), (LocaleText.text("B · 同步比较") if side else LocaleText.text("A · 拖动画面")) if zoomed else (LocaleText.text("B · 寻找变化") if side else "A · " + game.rules.scene_title()), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("537a72"))
	for layer in marks: layer.queue_redraw()
	if miss_clock > 0:
		draw_arc(miss_point, 12 + (0.55 - miss_clock) * 14, 0, TAU, 32, Color(0.78, 0.37, 0.25, miss_clock / 0.55), 2, true)

func _draw_marks(layer: Control, side: int) -> void:
	if side >= rects.size(): return
	var rect := Rect2(rects[side].position - slots[side].position, rects[side].size)
	for index in game.rules.found:
		var hotspot: Rect2 = game.rules.hotspot(index)
		var center_point: Vector2 = rect.position + hotspot.get_center() * rect.size
		var radius := maxf(13, (hotspot.size * rect.size).length() / 2)
		var expand := pulse * 10 if index == marked else 0.0
		layer.draw_arc(center_point, radius + expand, 0, TAU, 64, Color("219d87"), 2.2, true)
	if hint_clock > 0 and hint_index >= 0:
		var center_point: Vector2 = rect.position + game.rules.hotspot(hint_index).get_center() * rect.size
		layer.draw_arc(center_point, 30 + sin(clock * 5) * 4, 0, TAU, 64, Color(0.91, 0.66, 0.24, 0.8), 2, true)

func panel_at(point: Vector2) -> int:
	for side in range(slots.size()):
		if slots[side].has_point(point): return side
	return -1

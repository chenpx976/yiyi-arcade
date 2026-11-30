class_name MemoryCard
extends Button

const ATLAS = preload("res://assets/memory/creatures.png")
const NAMES := ["蘑菇仔", "芽芽冻", "小夜翼", "花花猪", "慢慢螺", "咕咕博士", "雪球怪", "橡果精"]
var back_color := Color("327773")
var sealed := false
var creature := 0
var face_up := false
var found := false
var flipping := false
var flip_tween: Tween
var effect_tween: Tween
var flip_width := 1.0:
	set(value):
		flip_width = value
		queue_redraw()
var zoom := 1.0:
	set(value):
		zoom = value
		queue_redraw()
var shift := Vector2.ZERO:
	set(value):
		shift = value
		queue_redraw()
var flash := 0.0:
	set(value):
		flash = value
		queue_redraw()
var shine := -1.0:
	set(value):
		shine = value
		queue_redraw()

func _ready() -> void:
	text = ""
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	resized.connect(queue_redraw)
	mouse_entered.connect(func():
		if not disabled and not found and not flipping:
			_pulse(1.04, 0.13)
	)
	mouse_exited.connect(func():
		if not found and not flipping:
			_pulse(1.0, 0.13)
	)
	button_down.connect(func():
		if not found and not flipping:
			_pulse(0.94, 0.07)
	)

func deal(delay: float) -> void:
	zoom = 0.08
	shift = Vector2(0, -28)
	modulate.a = 0
	effect_tween = create_tween()
	effect_tween.tween_interval(delay)
	effect_tween.tween_property(self, "zoom", 1.0, 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	effect_tween.parallel().tween_property(self, "shift", Vector2.ZERO, 0.36)
	effect_tween.parallel().tween_property(self, "modulate:a", 1.0, 0.16)

func turn_over(show_face: bool) -> void:
	if is_instance_valid(flip_tween):
		flip_tween.kill()
	if is_instance_valid(effect_tween):
		effect_tween.kill()
	flipping = true
	zoom = 1
	shift = Vector2.ZERO
	flip_tween = create_tween()
	flip_tween.tween_property(self, "flip_width", 0.03, 0.11).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	flip_tween.tween_callback(func():
		face_up = show_face
		queue_redraw()
	)
	flip_tween.tween_property(self, "flip_width", 1.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	flip_tween.tween_callback(func(): flipping = false)

func celebrate() -> void:
	found = true
	face_up = true
	tooltip_text = NAMES[creature] + " · 已找到"
	if is_instance_valid(effect_tween):
		effect_tween.kill()
	effect_tween = create_tween()
	effect_tween.tween_property(self, "zoom", 1.12, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	effect_tween.tween_property(self, "zoom", 1.0, 0.32).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	shine = 0
	effect_tween.parallel().tween_property(self, "shine", 1.0, 0.45)
	effect_tween.tween_callback(func(): shine = -1)

func mismatch() -> void:
	if is_instance_valid(effect_tween):
		effect_tween.kill()
	flash = 0.65
	effect_tween = create_tween()
	for x in [-4.0, 4.0, -3.0, 2.0, 0.0]:
		effect_tween.tween_property(self, "shift:x", x, 0.055)
	effect_tween.tween_property(self, "flash", 0.0, 0.15)

func _pulse(target: float, duration: float) -> void:
	if is_instance_valid(effect_tween):
		effect_tween.kill()
	effect_tween = create_tween()
	effect_tween.tween_property(self, "zoom", target, duration).set_trans(Tween.TRANS_QUAD)

func _draw() -> void:
	var center := size * 0.5
	draw_set_transform(center + shift, 0, Vector2(flip_width, 1) * zoom)
	var rect := Rect2(-center + Vector2(2, 1), size - Vector2(4, 8))
	var shadow := ArcadeUI.style(Color("714b35"), 10)
	draw_style_box(shadow, Rect2(rect.position + Vector2(0, 5), rect.size))
	var border := Color("c89551") if not found else Color("86aa55")
	var bg := Color("fff2cf") if face_up else back_color
	var box := ArcadeUI.style(bg, 10, border)
	box.set_border_width_all(3)
	draw_style_box(box, rect)
	var inner := rect.grow(-6)
	draw_style_box(ArcadeUI.style(Color.TRANSPARENT, 6, Color("e4c781") if not face_up else Color("ead5a7")), inner)
	if face_up:
		var texture := AtlasTexture.new()
		texture.atlas = ATLAS
		var unit := Vector2(ATLAS.get_size()) / Vector2(4, 2)
		texture.region = Rect2(Vector2(creature % 4, creature / 4) * unit, unit)
		var side := minf(inner.size.x - 4, inner.size.y - 14)
		var area := Rect2(Vector2(-side / 2, -side / 2 - 6), Vector2.ONE * side)
		draw_texture_rect(texture, area, false)
		var font := get_theme_font("font")
		var fs := 10 if size.x < 90 else 12
		var text_width := font.get_string_size(NAMES[creature], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2(-text_width / 2, rect.end.y - 8), NAMES[creature], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("72563c"))
		if found:
			draw_circle(rect.position + Vector2(11, 11), 7, Color("719653"))
			draw_line(rect.position + Vector2(8, 11), rect.position + Vector2(10, 13), Color.WHITE, 1.5, true)
			draw_line(rect.position + Vector2(10, 13), rect.position + Vector2(14, 8), Color.WHITE, 1.5, true)
	else:
		var radius := minf(size.x * 0.25, 25)
		draw_circle(Vector2(0, -4), radius, Color("285f60"))
		draw_arc(Vector2(0, -4), radius, 0, TAU, 40, Color("d9b96f"), 1.4, true)
		var leaf := PackedVector2Array([Vector2(0,-1), Vector2(-0.3,-0.4), Vector2(-0.7,-0.6), Vector2(-0.55,-0.1), Vector2(-0.95,0.12), Vector2(-0.4,0.3), Vector2(-0.45,0.65), Vector2(0,0.45), Vector2(0.45,0.65), Vector2(0.4,0.3), Vector2(0.95,0.12), Vector2(0.55,-0.1), Vector2(0.7,-0.6), Vector2(0.3,-0.4)])
		for i in range(leaf.size()):
			leaf[i] = leaf[i] * radius * 0.7 + Vector2(0, -4)
		draw_colored_polygon(leaf, Color("edd495"))
		draw_line(Vector2(0, -4), Vector2(0, radius * 0.55), Color("edd495"), 2, true)
		for p in [inner.position + Vector2(5, 5), inner.end - Vector2(5, 5)]:
			draw_circle(p, 1.5, Color("e9d59b"))
	if flash > 0:
		draw_style_box(ArcadeUI.style(Color(0.95, 0.45, 0.35, flash * 0.4), 10), rect)
	if shine >= 0:
		var x := lerpf(inner.position.x, inner.end.x, shine)
		draw_line(Vector2(x, inner.position.y + 3), Vector2(x, inner.end.y - 3), Color(1, 1, 0.8, 0.4 * sin(shine * PI)), 7)
	if has_focus() and not disabled:
		draw_style_box(ArcadeUI.style(Color.TRANSPARENT, 11, Color("ffe3a0")), rect.grow(2))
	if sealed and not face_up:
		draw_style_box(ArcadeUI.style(Color("d8b766"), 5), Rect2(-16, -12, 32, 24))
		draw_arc(Vector2(0, -12), 9, PI, TAU, 20, Color("ffe5a1"), 4, true)
		draw_circle(Vector2.ZERO, 3, Color("72563c"))
	draw_set_transform(Vector2.ZERO)

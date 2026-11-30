class_name MemoryCard
extends Button

const ATLAS = preload("res://assets/memory/creatures.png")
const ATLASES := [ATLAS, preload("res://assets/memory/creatures-expansion.png")]
const NAMES := ["蘑菇仔", "芽芽冻", "小夜翼", "花花猪", "慢慢螺", "咕咕博士", "雪球怪", "橡果精", "枫叶狐", "莓莓兔", "苹果刺", "荷叶蛙", "蜜糖蜂", "枝角鹿", "青壳龟", "星袋狸"]
var back_color := Color("327773")
static var portrait_regions: Array[Rect2] = []
var chapter := 0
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
	if portrait_regions.is_empty():
		for texture in ATLASES:
			var atlas_image: Image = texture.get_image()
			var unit := atlas_image.get_size() / Vector2i(4, 2)
			for index in range(8):
				var origin := Vector2i(index % 4, index / 4) * unit
				var used := atlas_image.get_region(Rect2i(origin, unit)).get_used_rect()
				portrait_regions.append(Rect2(origin + used.position, used.size))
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
	var compact_face := size.x < 105 or size.y < 80
	# Shallow relief on small cards leaves the height for the character itself.
	var rect := Rect2(-center + Vector2(2, 1), size - Vector2(4, 3 if compact_face else 8))
	var shadow := ArcadeUI.style(Color("142d2b"), 10)
	draw_style_box(shadow, Rect2(rect.position + Vector2(0, 2 if compact_face else 5), rect.size))
	var border := Color("cdb885") if not found else Color("acd5ac")
	var bg := Color("fff6df") if face_up else back_color.darkened(0.12)
	var box := ArcadeUI.style(bg, 10, border)
	box.set_border_width_all(2)
	draw_style_box(box, rect)
	var inner := rect.grow(-3 if compact_face else -6)
	draw_style_box(ArcadeUI.style(Color.TRANSPARENT, 6, Color("e4c781") if not face_up else Color("ead5a7")), inner)
	if face_up:
		var wide := not compact_face and inner.size.x > inner.size.y * 1.35
		var image_width := inner.size.x * 0.57 if wide else rect.size.x - 6
		var image_height := rect.size.y - 2 if compact_face else (inner.size.y - 2 if wide else inner.size.y - 30)
		var region := portrait_regions[creature]
		var image_scale := minf(image_width / region.size.x, image_height / region.size.y)
		var image_size := region.size * image_scale
		var portrait_center := Vector2(inner.position.x + image_size.x * 0.5, -3) if wide else Vector2(0, -0.5 if compact_face else -12)
		var halo := minf(image_size.x, image_size.y) * 0.48
		draw_circle(portrait_center, halo, Color("e9e8c9") if not found else Color("d8e9cb"))
		if not compact_face:
			draw_arc(portrait_center, halo + 3, 0, TAU, 48, Color("d7c699"), 1, true)
		if not compact_face and not wide and inner.size.y > image_size.y + 65:
			var accent_y := inner.position.y + 17
			for dx in [-12, 0, 12]:
				draw_circle(Vector2(dx, accent_y), 2 if dx == 0 else 1, Color("c0a76c"))
			var footer_y := inner.end.y - 39
			draw_line(Vector2(-inner.size.x * 0.26, footer_y), Vector2(inner.size.x * 0.26, footer_y), Color("d8c594"), 1, true)
		draw_texture_rect_region(ATLASES[creature / 8], Rect2(portrait_center - image_size * 0.5, image_size), region)
		if not compact_face:
			var font := get_theme_font("font")
			var text_space := inner.size.x - image_size.x if wide else inner.size.x
			var fs := clampi(int(text_space / 4.5), 10, 18)
			var text_width := font.get_string_size(NAMES[creature], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var text_center := inner.position.x + image_size.x + text_space * 0.5 if wide else 0.0
			var baseline := 3.0 if wide else rect.end.y - 11
			if not wide:
				var ribbon := Rect2(Vector2(inner.position.x + 2, baseline - fs - 3), Vector2(inner.size.x - 4, fs + 10))
				draw_style_box(ArcadeUI.style(Color("dce8cf") if found else Color("eee4c9"), 6), ribbon)
			draw_string(font, Vector2(text_center - text_width * 0.5, baseline), NAMES[creature], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("3f6045"))
		if found:
			draw_circle(rect.position + Vector2(12, 12), 7, Color("719653"))
			draw_line(rect.position + Vector2(9, 12), rect.position + Vector2(11, 14), Color.WHITE, 1.5, true)
			draw_line(rect.position + Vector2(11, 14), rect.position + Vector2(15, 9), Color.WHITE, 1.5, true)
	else:
		MemoryCardArt.draw_back(self, inner, back_color.darkened(0.12), chapter)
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

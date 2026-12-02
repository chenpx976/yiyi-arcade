class_name UnoCard
extends Button

# Generated art provides the paper/foil design; game values stay exact and legible.
const ATLAS := preload("res://assets/uno/card-atlas.png")
const FONT := preload("res://assets/fonts/NotoSansCJKsc-Regular.otf")
const COLORS := [Color("dc503a"), Color("efb72e"), Color("249b67"), Color("327ccb")]
var card: Dictionary = {"color": 0, "value": "0"}
var face_down := false
var playable := false
var show_corner := false

func _ready() -> void:
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color", "font_focus_color"]:
		add_theme_color_override(state, Color.TRANSPARENT)
	# Text remains available to keyboard/accessibility and does not force card width.
	clip_text = true
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	resized.connect(queue_redraw)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)

func _draw() -> void:
	var rect := Rect2(Vector2(3, 3), size - Vector2(6, 8))
	var shadow := ArcadeUI.style(Color(0.03, 0.08, 0.06, 0.22), 11)
	draw_style_box(shadow, Rect2(rect.position + Vector2(0, 4), rect.size))
	var border := Color("ffdf80") if playable else Color("f4e9c9")
	if has_focus() or (is_hovered() and not disabled): border = Color.WHITE
	var frame := ArcadeUI.style(border, 10)
	draw_style_box(frame, rect)
	var index := 5 if face_down else (4 if card.color < 0 else int(card.color))
	# Atlas rows are aligned at y=488; use interior boundaries to exclude neighboring cells.
	var source := Rect2(index % 3 * 512 + 4, (0 if index < 3 else 490) + 4, 504, 480 if index < 3 else 526)
	var inner := rect.grow(-3)
	draw_texture_rect_region(ATLAS, inner, source, Color.WHITE if not disabled or face_down else Color(0.85, 0.85, 0.85))
	if face_down:
		return
	var value: String = card.value
	if show_corner:
		var corner := LocaleText.text("转") if value == "reverse" else (LocaleText.text("停") if value == "skip" else (LocaleText.text("色") if value == "wild" else value))
		_text(corner, Vector2(17, 21), 17 if value.length() < 2 else 14, Color("fff8dc"))
	var center := rect.get_center()
	var ink := Color("fff8dc")
	if value == "skip":
		var radius := size.x * 0.21
		draw_arc(center, radius, 0, TAU, 48, ink, maxf(3, size.x * 0.055), true)
		draw_line(center + Vector2(-radius, radius) * 0.72, center + Vector2(radius, -radius) * 0.72, ink, maxf(3, size.x * 0.055), true)
	elif value == "reverse":
		for direction in [1, -1]:
			var y: float = center.y + direction * size.x * 0.11
			var start := Vector2(center.x - direction * size.x * 0.23, y)
			var finish := Vector2(center.x + direction * size.x * 0.23, y)
			draw_line(start, finish, ink, maxf(3, size.x * 0.055), true)
			draw_colored_polygon(PackedVector2Array([finish + Vector2(direction * 4, 0), finish + Vector2(-direction * size.x * 0.12, -size.x * 0.10), finish + Vector2(-direction * size.x * 0.12, size.x * 0.10)]), ink)
	elif value == "wild":
		for i in range(4):
			var offset := Vector2(-1 if i % 2 == 0 else 1, -1 if i < 2 else 1) * size.x * 0.115
			draw_circle(center + offset, size.x * 0.13, ink)
			draw_circle(center + offset, size.x * 0.10, COLORS[i])
	else:
		_text(value, center, int(size.x * (0.43 if value.begins_with("+") else 0.62)), ink)
	var caption: String = LocaleText.text("换色") if value == "wild" else (LocaleText.text("反转") if value == "reverse" else (LocaleText.text("跳过") if value == "skip" else (LocaleText.text("抽 ") + value.right(1) + LocaleText.text(" 张") if value.begins_with("+") else LocaleText.text(UnoRules.COLOR_NAMES[card.color]).left(1))))
	_text(caption, Vector2(center.x, rect.end.y - size.y * 0.20), maxi(11, int(size.x * 0.13)), ink)
	if playable:
		draw_circle(Vector2(rect.end.x - 7, rect.position.y + 7), 4, Color("ffdf80"))

func _text(value: String, center: Vector2, font_size: int, color: Color) -> void:
	var position := center + Vector2(-FONT.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x / 2, font_size * 0.36)
	draw_string_outline(FONT, position, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, maxi(1, int(size.x * 0.018)), Color(0.1, 0.13, 0.09, 0.5))
	draw_string(FONT, position, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

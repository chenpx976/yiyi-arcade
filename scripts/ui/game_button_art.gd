extends RefCounted

static var textures: Dictionary = {}

static func family(id: String) -> String:
	match id:
		"tetris", "breakout": return "console"
		"sokoban", "mines", "bubble", "dice": return "brass"
		"memory", "mole", "link", "snake", "tap_match", "ludo": return "woodland"
		_: return "ivory"

static func texture(id: String) -> ImageTexture:
	if not textures.has(id):
		var source := load("res://assets/ui/buttons/" + id + ".png") as Texture2D
		var pixels := source.get_image()
		if pixels.is_compressed(): pixels.decompress()
		pixels.generate_mipmaps()
		var result := ImageTexture.create_from_image(pixels)
		# Preserve 3x artwork while nine-slice corners are measured in logical points.
		result.set_size_override(Vector2i(256,64))
		textures[id] = result
	return textures[id]

static func apply(button: Button, id: String) -> void:
	if button.has_meta("scene_hotspot"): return
	var light := id == "ivory"
	var ink := Color("493d2d") if light else Color("fff3d8")
	button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var box := StyleBoxTexture.new()
		box.texture = texture(id)
		box.texture_margin_left = 22
		box.texture_margin_right = 22
		box.texture_margin_top = 14
		box.texture_margin_bottom = 14
		box.content_margin_left = 10
		box.content_margin_right = 10
		box.content_margin_top = 6
		box.content_margin_bottom = 6
		match state:
			"hover": box.modulate_color = Color(1.1,1.08,1.04)
			"pressed", "hover_pressed": box.modulate_color = Color("b5d4bf") if button.toggle_mode else Color("b6bbb7")
			"disabled": box.modulate_color = Color(0.65,0.68,0.65,0.7)
		button.add_theme_stylebox_override(state, box)
	var focus := ArcadeUI.style(Color.TRANSPARENT, 12, Color("f3cd72"))
	focus.set_border_width_all(2)
	button.add_theme_stylebox_override("focus", focus)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]: button.add_theme_color_override(state, ink)
	button.add_theme_color_override("font_disabled_color", Color("aba99b") if not light else Color("716d61"))
	button.add_theme_color_override("font_shadow_color", Color(0,0,0,0.45) if not light else Color.TRANSPARENT)
	button.add_theme_constant_override("shadow_offset_y", 1 if not light else 0)
	if button is NavigationButton: button.symbol_color = ink
	button.set_meta("button_art", id)

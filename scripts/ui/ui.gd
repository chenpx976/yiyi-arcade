class_name ArcadeUI
extends RefCounted

const INK := Color("203d35")
const MUTED := Color("7b8980")
const GREEN := Color("26765b")
const BG := Color("f7f7f1")
const LINE := Color("e4e8df")

static func style(color: Color, radius: int = 16, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.border_color = border
	s.set_border_width_all(1 if border.a > 0 else 0)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	return s

static func make_theme() -> Theme:
	var t := Theme.new()
	var font := preload("res://assets/fonts/NotoSansCJKsc-Regular.otf")
	t.default_font = font
	t.default_font_size = 17
	t.set_color("font_color", "Label", INK)
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", INK)
	t.set_color("font_pressed_color", "Button", INK)
	t.set_color("font_focus_color", "Button", INK)
	t.set_color("font_disabled_color", "Button", Color("9ba49e"))
	t.set_stylebox("normal", "Button", style(Color.WHITE, 14, LINE))
	t.set_stylebox("hover", "Button", style(Color("edf4e9"), 14, GREEN.lightened(0.5)))
	t.set_stylebox("pressed", "Button", style(Color("dcebdc"), 14))
	t.set_stylebox("disabled", "Button", style(Color("eef0eb"), 14))
	var focus := style(Color.TRANSPARENT, 14, GREEN)
	focus.set_border_width_all(2)
	t.set_stylebox("focus", "Button", focus)
	return t

static func label(text: String, font_size: int = 16, color: Color = INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", maxi(14, font_size))
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func button(text: String, callback: Callable, primary: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size.y = 56
	b.pressed.connect(callback)
	if primary:
		paint_button(b, GREEN, Color.WHITE)
	return b

static func paint_button(b: Button, color: Color, foreground: Color = Color.WHITE) -> void:
	b.add_theme_stylebox_override("normal", style(color, 14))
	b.add_theme_stylebox_override("hover", style(color.lightened(0.12), 14))
	b.add_theme_stylebox_override("pressed", style(color.darkened(0.12), 14))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, foreground)

static func column(separation: int = 16) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", separation)
	return v

static func row(separation: int = 16) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", separation)
	return h

static func expand(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c

static func spacer() -> Control:
	return expand(Control.new())

static func margin(amount: int = 24) -> MarginContainer:
	var m := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, amount)
	return m

static func panel(color: Color = Color.WHITE, radius: int = 22) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style(color, radius))
	return p

static func pill(text: String, color: Color = Color("eaf1e6")) -> PanelContainer:
	var p := panel(color, 20)
	var s := style(color, 20)
	s.content_margin_top = 5
	s.content_margin_bottom = 5
	s.content_margin_left = 12
	s.content_margin_right = 12
	p.add_theme_stylebox_override("panel", s)
	p.add_child(label(text, 12, GREEN))
	return p

static func clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()

static func heading(parent: Node, title: String, subtitle: String, back: Callable, restart: Callable) -> void:
	var bar := row(8)
	bar.add_child(button(LocaleText.text("‹ 返回"), back))
	var titles := column(3)
	var title_label := label(title, 22)
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	titles.add_child(title_label)
	var sub := wrapped(subtitle, 13)
	titles.add_child(sub)
	bar.add_child(expand(titles))
	bar.add_child(button(LocaleText.text("Ⅱ 菜单"), restart))
	parent.add_child(bar)
	bar.resized.connect(func(): sub.visible = bar.size.x >= 700)
	sub.visible = parent.get_viewport().get_visible_rect().size.x >= 760

static func wrapped(text: String, font_size: int = 14, color: Color = MUTED) -> Label:
	var result := label(text, font_size, color)
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return result

static func game_page(root: Control, touch_menu: bool = false) -> VBoxContainer:
	var scroll: ScrollContainer = preload("res://scripts/ui/menu_scroll.gd").new() if touch_menu else ScrollContainer.new()
	scroll.name = "PageScroll"
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 12
	root.add_child(scroll)
	var margins := margin(16)
	margins.name = "PageMargins"
	margins.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margins.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(margins)
	var page := column(14)
	margins.add_child(page)
	return page

static func navigation_button(symbol: String, hint: String, callback: Callable) -> NavigationButton:
	var control := NavigationButton.new()
	control.symbol = symbol
	# Touch-generated mouse hover can leave navigation tooltips over the game.
	control.accessibility_name = hint
	control.custom_minimum_size = Vector2(44, 44)
	control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	control.pressed.connect(callback)
	for state in ["normal", "hover", "pressed", "focus"]:
		var box := style(Color("ffffffeb") if state == "normal" else Color("e4eee7"), 22)
		box.content_margin_left = 0
		box.content_margin_right = 0
		box.content_margin_top = 0
		box.content_margin_bottom = 0
		if state == "focus":
			box.bg_color = Color.TRANSPARENT
			box.border_color = GREEN
			box.set_border_width_all(2)
		control.add_theme_stylebox_override(state, box)
	return control

static func navigation_bar(title: String, back: Callable, action: Callable, action_symbol: String = "more") -> HBoxContainer:
	var bar := row(12)
	bar.name = "NavigationBar"
	bar.custom_minimum_size.y = 44
	var leading := navigation_button("back", LocaleText.text("返回游戏列表"), back)
	leading.name = "NavigateBack"
	bar.add_child(leading)
	var caption := label(title, 18)
	caption.name = "NavigationTitle"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	caption.clip_text = true
	bar.add_child(expand(caption))
	var trailing := navigation_button(action_symbol, LocaleText.text("更多操作"), action)
	trailing.name = "MoreActions"
	bar.add_child(trailing)
	return bar

static func play_heading(parent: Node, title: String, pause: Callable) -> HBoxContainer:
	var game := parent.get_parent().get_parent().get_parent() as Control
	var bar := navigation_bar(title, func(): game.back_requested.emit(), pause)
	# Keep the content index used by responsive game layouts, while pinning navigation.
	var placeholder := Control.new()
	placeholder.name = "NavigationPlaceholder"
	parent.add_child(placeholder)
	var surface := PanelContainer.new()
	surface.name = "NavigationSurface"
	surface.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	var box := style(Color("f7f7f1"), 0, LINE)
	box.set_border_width_all(0)
	box.border_width_bottom = 1
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	surface.add_theme_stylebox_override("panel", box)
	game.add_child(surface)
	surface.add_child(bar)
	(parent.get_parent() as MarginContainer).add_theme_constant_override("margin_top", 60)
	return bar

static func play_page(root: Control) -> VBoxContainer:
	var page := game_page(root)
	var margins := page.get_parent() as MarginContainer
	for side in ["left", "right"]:
		margins.add_theme_constant_override("margin_" + side, 8)
	for side in ["top", "bottom"]:
		margins.add_theme_constant_override("margin_" + side, 12)
	return page

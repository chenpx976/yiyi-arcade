class_name GameMenu
extends Control

var owns_pause := false
var content: VBoxContainer
var accent := Color("26765b")
var paper := Color("fbfcf8")
var ink := Color("203d35")
var close_action: Callable
var leave_button: Button
var button_art_family := ""

static func palette(game: Control) -> Array[Color]:
	if game.has_meta("scene_palette"):
		var colors: Array[Color] = []
		colors.assign(game.get_meta("scene_palette"))
		return colors
	var id := str(game.get("game_id")) if game is ArcadeGame else ""
	if GameSessions.identity(game) == "uno": id = "uno"
	if GameSessions.identity(game) == "memory": id = "memory"
	if GameSessions.identity(game) == "watermelon": id = "watermelon"
	match id:
		"tetris", "breakout": return [Color("324e77"), Color("edf3fc"), Color("162b48")]
		"sokoban": return [Color("906634"), Color("faf1df"), Color("453522")]
		"bubble", "mines": return [Color("246d7d"), Color("ecf6f5"), Color("183e49")]
		"uno": return [Color("a54c43"), Color("fff2e7"), Color("56372e")]
		"gomoku", "reversi", "ludo", "ludo_express": return [Color("79613c"), Color("f6f0e3"), Color("463c2b")]
		"2048": return [Color("916432"), Color("faf0df"), Color("4c3924")]
		"spot", "jigsaw": return [Color("796585"), Color("f5f0f7"), Color("473c50")]
		_: return [Color("26765b"), Color("f2f7ea"), Color("203d35")]

func _fit_content() -> void:
	if not is_instance_valid(content): return
	var dark := paper.get_luminance() < 0.45
	if dark:
		for label in content.find_children("*", "Label", true, false):
			if label.find_parent("Character*") == null: label.add_theme_color_override("font_color", ink)
	for node in content.find_children("*", "Button", true, false):
		var button := node as Button
		button.custom_minimum_size.y = maxf(44, button.custom_minimum_size.y)
		button.custom_minimum_size.x = maxf(44, button.custom_minimum_size.x)
		button.add_theme_font_size_override("font_size", 15)
		# Portrait tiles own their selection color and caption contrast.
		if button.name.begins_with("Character"): continue
		if dark:
			for state in ["normal", "hover", "pressed", "disabled"]:
				button.add_theme_stylebox_override(state, ArcadeUI.style(paper.lightened(0.06 if state == "normal" else 0.12), 12))
			for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: button.add_theme_color_override(state, ink)
			button.add_theme_color_override("font_disabled_color", ink.lerp(paper,0.4))
		if button.toggle_mode:
			button.add_theme_stylebox_override("pressed", ArcadeUI.style(paper.lightened(0.16) if dark else accent.lightened(0.8), 12, accent))
			button.add_theme_color_override("font_pressed_color", ink)
		# Text wraps instead of forcing a wide panel on narrow phones.
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		for state in ["normal", "hover", "pressed", "disabled"]:
			var box := button.get_theme_stylebox(state).duplicate() as StyleBox
			box.content_margin_left = 10
			box.content_margin_right = 10
			button.add_theme_stylebox_override(state, box)

		if button_art_family != "": preload("res://scripts/ui/game_button_art.gd").apply(button, button_art_family)

func organize(rules: String) -> void:
	content.get_child(1).hide()
	var help := ArcadeUI.button(LocaleText.text("玩法说明  +"), func(): pass)
	help.toggle_mode = true
	help.toggled.connect(func(expanded: bool):
		content.get_child(1).visible = expanded
		help.text = LocaleText.text("收起说明  −") if expanded else LocaleText.text("玩法说明  +")
	)
	content.add_child(help)
	content.move_child(help, 5)
	content.get_child(1).text = rules
	_arrange_actions.call_deferred()
	content.get_child(0).text = content.get_child(0).text.replace(LocaleText.text(" · 已暂停"), LocaleText.text(" · 更多"))


func _arrange_actions() -> void:
	# These references are captured after callers have finished adding game actions.
	if not is_instance_valid(content) or content.get_child_count() < 6: return
	var restart := content.get_child(3)
	var leave := content.get_child(4)
	var help := content.get_child(5)
	content.move_child(help, content.get_child_count() - 1)
	content.move_child(restart, content.get_child_count() - 1)
	content.move_child(leave, content.get_child_count() - 1)

static func open(game: Control, title: String, rules: String, restart: Callable, leave: Callable) -> GameMenu:
	var menu := GameMenu.new()
	menu.theme = ArcadeUI.make_theme()
	menu.button_art_family = str(game.get_meta("button_art_family", ""))
	var colors := palette(game)
	menu.accent = colors[0]
	menu.paper = colors[1]
	menu.ink = colors[2]
	menu.process_mode = Node.PROCESS_MODE_ALWAYS
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game.add_child(menu)
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.08, 0.12, 0.58)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(shade)
	var scroll := preload("res://scripts/ui/menu_scroll.gd").new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 12
	scroll.offset_bottom = -12
	scroll.scroll_deadzone = 12
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	menu.add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var panel := ArcadeUI.panel(menu.paper, 24)
	panel.custom_minimum_size.x = minf(480, maxf(260, game.size.x - 32))
	center.add_child(panel)
	menu.resized.connect(func(): panel.custom_minimum_size.x = minf(480, maxf(260, menu.size.x - 32)))
	var col := ArcadeUI.column(10)
	menu.content = col
	col.child_entered_tree.connect(func(_child: Node): menu._fit_content.call_deferred())
	panel.add_child(col)
	var heading := ArcadeUI.label(title + LocaleText.text(" · 已暂停"), 20)
	heading.add_theme_color_override("font_color", menu.ink)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.custom_minimum_size.y = 100
	heading.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(heading)
	col.add_child(ArcadeUI.wrapped(rules, 14))
	col.add_child(ArcadeUI.button(LocaleText.text("继续游戏"), menu.close, true))
	ArcadeUI.paint_button(col.get_child(2), menu.accent)
	col.add_child(ArcadeUI.button(LocaleText.text("重新开局"), func():
		if menu.is_queued_for_deletion(): return
		menu.close()
		restart.call()
	))
	col.add_child(ArcadeUI.button(LocaleText.text("返回游戏列表"), func():
		if menu.is_queued_for_deletion(): return
		menu.close()
		leave.call()
	))
	# Read-only records/help panels may intentionally omit destructive actions.
	col.get_child(3).visible = restart.is_valid()
	col.get_child(4).visible = leave.is_valid()
	menu.leave_button = col.get_child(4)
	if OS.has_feature("web"):
		col.add_child(ArcadeUI.button(LocaleText.text("分享这个游戏"), func(): JavaScriptBridge.eval("window.YiyiShare.open()")))
	menu.add_to_group("game_menus")
	menu.add_dismiss()
	menu.owns_pause = not menu.get_tree().paused
	menu.get_tree().paused = true
	return menu

func add_dismiss() -> void:
	var menu := self
	var dismiss := ArcadeUI.button(LocaleText.text("返回游戏  ×"), func():
		if menu.is_queued_for_deletion(): return
		if menu.close_action.is_valid(): menu.close_action.call()
		else: menu.close()
	)
	dismiss.name = "DismissMenu"
	dismiss.custom_minimum_size.x = 120
	var place := func():
		if is_instance_valid(content) and is_instance_valid(dismiss):
			dismiss.position = content.global_position - global_position
			dismiss.size = Vector2(minf(180, content.size.x), 44)
	content.item_rect_changed.connect(place)
	place.call_deferred()
	dismiss.custom_minimum_size.y = 44
	ArcadeUI.paint_button(dismiss, menu.paper, menu.ink)
	if button_art_family != "": preload("res://scripts/ui/game_button_art.gd").apply(dismiss, button_art_family)
	menu.add_child(dismiss)

func close() -> void:
	if is_queued_for_deletion(): return
	_release_pause()
	hide()
	queue_free()

func _release_pause() -> void:
	if not owns_pause or not get_tree(): return
	owns_pause = false
	for candidate in get_tree().get_nodes_in_group("game_menus"):
		if candidate != self and not candidate.is_queued_for_deletion():
			candidate.owns_pause = true
			return
	get_tree().paused = false

func _exit_tree() -> void:
	_release_pause()

static func result(game: Control, title: String, detail: String, restart: Callable, leave: Callable) -> GameMenu:
	var menu := open(game, title, detail, restart, leave)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	col.get_child(0).text = title
	col.get_child(2).hide()
	col.get_child(3).text = LocaleText.text("再来一局")
	return menu

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		var menus := get_tree().get_nodes_in_group("game_menus").filter(func(item: Node): return not item.is_queued_for_deletion())
		if menus.is_empty() or menus.back() != self: return
		get_viewport().set_input_as_handled()
		if close_action.is_valid(): close_action.call()
		else: close()

func _process(_delta: float) -> void:
	var dismiss := get_node_or_null("DismissMenu") as Control
	if is_instance_valid(dismiss) and is_instance_valid(content):
		dismiss.position = content.global_position - global_position
		dismiss.visible = content.global_position.y >= global_position.y + 10

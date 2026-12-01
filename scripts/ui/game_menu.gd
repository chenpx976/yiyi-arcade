class_name GameMenu
extends Control

var owns_pause := false

static func open(game: Control, title: String, rules: String, restart: Callable, leave: Callable) -> GameMenu:
	var menu := GameMenu.new()
	menu.theme = ArcadeUI.make_theme()
	menu.process_mode = Node.PROCESS_MODE_ALWAYS
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game.add_child(menu)
	var shade := ColorRect.new()
	shade.color = Color(0.08, 0.14, 0.12, 0.38)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(shade)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	menu.add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var panel := ArcadeUI.panel(Color("fbfcf8"), 26)
	panel.custom_minimum_size.x = minf(480, maxf(260, game.size.x - 32))
	center.add_child(panel)
	menu.resized.connect(func(): panel.custom_minimum_size.x = minf(480, maxf(260, menu.size.x - 32)))
	var col := ArcadeUI.column(16)
	panel.add_child(col)
	var heading := ArcadeUI.label(title + " · 已暂停", 20)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(heading)
	col.add_child(ArcadeUI.wrapped(rules, 14))
	col.add_child(ArcadeUI.button("继续游戏", menu.close, true))
	col.add_child(ArcadeUI.button("重新开局", func():
		menu.close()
		restart.call()
	))
	col.add_child(ArcadeUI.button("返回游戏列表", func():
		menu.close()
		leave.call()
	))
	# Read-only records/help panels may intentionally omit destructive actions.
	col.get_child(3).visible = restart.is_valid()
	col.get_child(4).visible = leave.is_valid()
	if OS.has_feature("web"):
		col.add_child(ArcadeUI.button("分享这个游戏", func(): JavaScriptBridge.eval("window.YiyiShare.open()")))
	menu.owns_pause = true
	menu.get_tree().paused = true
	return menu

func close() -> void:
	if owns_pause:
		get_tree().paused = false
		owns_pause = false
	queue_free()

func _exit_tree() -> void:
	if owns_pause and get_tree():
		get_tree().paused = false

static func result(game: Control, title: String, detail: String, restart: Callable, leave: Callable) -> GameMenu:
	var menu := open(game, title, detail, restart, leave)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	col.get_child(0).text = title
	col.get_child(2).hide()
	col.get_child(3).text = "再来一局"
	return menu

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()

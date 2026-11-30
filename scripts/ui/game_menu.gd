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
	col.add_child(ArcadeUI.button("结束本局，返回列表", func():
		menu.close()
		leave.call()
	))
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

static func request_return(game: Control) -> void:
	if game.get_tree().paused:
		return
	if game is ArcadeGame:
		game.board.cancel_gesture()
	elif game is WatermelonGame:
		game.board.active_touch = -1
		game.board.pointer_down = false
	var saved: bool = game is MemoryGame and game.campaign_enabled
	if saved:
		game._save_round()
	var detail := "返回后，可从最近保存的闯关进度继续。" if saved else "返回后，本局将结束。已获得的历史成绩和收藏会保留。"
	var menu := open(game, "返回游廊？", detail, func(): pass, func(): game.back_requested.emit())
	menu.name = "ReturnConfirmation"
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	col.get_child(0).text = "返回游廊？"
	col.get_child(2).text = "继续玩"
	col.get_child(2).name = "KeepPlaying"
	col.get_child(3).hide()
	col.get_child(4).text = "返回游廊" if saved else "结束本局并返回"
	col.get_child(4).name = "ConfirmReturn"
	if not saved:
		ArcadeUI.paint_button(col.get_child(4), Color("f8ece8"), Color("a75042"))

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()

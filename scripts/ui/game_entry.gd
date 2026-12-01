extends RefCounted

# The launch surface never resets a recovered board until the player chooses Start.
static func open(game: Control, id: String, title: String, description: String) -> GameMenu:
	if game is ArcadeGame and game.round_over:
		return null # Completed saved rounds keep their existing reward/next-level flow.
	if game is UnoGame:
		return null # UNO already has a dedicated four-player difficulty lobby.
	var saved := has_saved_round(game, id)
	var menu := GameMenu.open(game, title, description, Callable(), Callable())
	menu.name = "GameEntry"
	var col := menu.content
	col.get_child(0).text = title
	for index in range(col.get_child_count() - 1, 1, -1): col.get_child(index).free()
	menu.close_action = func():
		menu.close()
		game.back_requested.emit()
	menu.get_node("DismissMenu").text = "返回列表  ‹"
	var options := ArcadeUI.column(8)
	options.name = "StartOptions"
	var pending := {}
	if saved:
		var resume := ArcadeUI.button("继续上次游戏", func():
			menu.close()
			resume_game(game, id)
		, true)
		resume.name = "ContinueGame"
		ArcadeUI.paint_button(resume, menu.accent)
		col.add_child(resume)
		if game is ArcadeGame:
			col.add_child(ArcadeUI.wrapped(game.score_label.text, 14, menu.ink))
		var configure := ArcadeUI.button("配置新一局  +", func(): pass)
		configure.name = "ConfigureNewGame"
		configure.toggle_mode = true
		configure.toggled.connect(func(on: bool): options.visible = on)
		col.add_child(configure)
		options.hide()
	col.add_child(options)
	if saved: options.add_child(ArcadeUI.wrapped("开始新局会替换当前续局，历史成绩保留。", 14))
	match id:
		"memory":
			choice(options, pending, "difficulty", "观察难度", MemoryGame.DIFFICULTIES, [0,1,2], game.difficulty)
		"mole":
			choice(options, pending, "mole_difficulty", "守卫难度", ["简单", "普通", "困难"], [0,1,2], game.rules.difficulty)
		"snake":
			choice(options, pending, "speed", "移动速度", ["悠闲", "标准", "敏捷"], [0.20,0.16,0.11], game.speed)
			choice(options, pending, "wrap", "边界", ["经典撞墙", "穿墙环绕"], [false,true], game.rules.wrap_edges)
		"gomoku", "reversi":
			choice(options, pending, "ai_enabled", "对手", ["电脑", "双人同屏"], [true,false], game.ai_enabled)
			choice(options, pending, "difficulty", "电脑难度", ["入门", "标准", "挑战"], [1,2,3], game.difficulty)
		"ludo":
			choice(options, pending, "ai_enabled", "对手", ["单人 + 电脑", "四人同屏"], [true,false], game.ai_enabled)
			choice(options, pending, "express", "航程", ["经典 · 4 架抵达", "极速 · 2 架抵达"], [false,true], game.express)
		"jigsaw": choice(options, pending, "dimension", "拼图块数", ["9 片", "16 片", "25 片"], [3,4,5], game.dimension)
		"dice": choice(options, pending, "count", "骰子数量", ["1 颗", "2 颗", "3 颗"], [1,2,3], game.count)
		"tetris": choice(options, pending, "mode", "挑战模式", TetrisArcadeGame.MODES, [0,1,2], game.mode)
		"link": choice(options, pending, "mode", "花园玩法", LinkArcadeGame.MODES, [0,1,2], game.mode)
		"mines": choice(options, pending, "mode", "勘探区域", ["初级 · 9 × 9", "中级 · 16 × 16"], [1,2], game.mode)
		"tap_match", "bubble", "breakout", "sokoban", "spot":
			var total: int = {"tap_match":4,"bubble":8,"breakout":8,"sokoban":12,"spot":10}[id]
			options.add_child(ArcadeUI.label("起始关卡", 15, menu.ink))
			var grid := GridContainer.new()
			grid.columns = 4
			grid.add_theme_constant_override("h_separation", 6)
			grid.add_theme_constant_override("v_separation", 6)
			options.add_child(grid)
			pending.level = game.level
			var group := ButtonGroup.new()
			for level in range(1, total + 1):
				var button := ArcadeUI.button(str(level), func(): pending.level = level)
				button.toggle_mode = true
				button.button_group = group
				button.button_pressed = game.level == level
				button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				grid.add_child(button)
	var start := ArcadeUI.button("开始新一局" if saved else "开始游戏", func():
		for key in pending:
			if key == "wrap": game.rules.wrap_edges = pending[key]
			elif key == "mole_difficulty": game.rules.difficulty = pending[key]
			else: game.set(key, pending[key])
		if game is MemoryGame: game.journey.set_preview_difficulty(game.difficulty)
		menu.close()
		if game is ArcadeGame: game.new_round()
		else: game.restart()
		resume_game(game, id)
	, true)
	start.name = "StartGame"
	ArcadeUI.paint_button(start, menu.accent)
	options.add_child(start)
	return menu

static func choice(parent: VBoxContainer, pending: Dictionary, key: String, title: String, labels: Array, values: Array, current: Variant) -> void:
	parent.add_child(ArcadeUI.label(title, 15))
	var row := GridContainer.new()
	row.columns = labels.size() if str(labels[0]).length() <= 5 else 1
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 5)
	parent.add_child(row)
	var group := ButtonGroup.new()
	pending[key] = current
	for index in range(labels.size()):
		var button := ArcadeUI.button(str(labels[index]), func(): pending[key] = values[index])
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = current == values[index]
		button.custom_minimum_size.y = 44
		button.add_theme_stylebox_override("pressed", ArcadeUI.style(Color("d6e7dd"), 12, Color("26765b")))
		row.add_child(button)

static func has_saved_round(game: Control, id: String) -> bool:
	if game is ArcadeGame and game.round_over: return false
	match id:
		"memory": return game.journey.saved_round().get("has_flipped", false) or game.started or game.moves > 0 or game.elapsed > 0
		"tetris", "mole": return game.resumed
		"breakout": return game.resume_wait
		"mines": return game.awaiting_resume
		"link": return game.begun
		"bubble": return game.rules.shots_used > 0
		"sokoban": return not game.route.is_empty()
		"spot": return not game.rules.found.is_empty() or game.elapsed > 0
	return false

static func resume_game(game: Control, id: String) -> void:
	match id:
		"tetris", "snake", "mole":
			var active: bool = game.rules.running if id == "mole" else game.running
			if not active: game._start()
		"link": game._dismiss_resume()
		"mines": game._resume_session()
		"breakout":
			if game.resume_wait: game._start()

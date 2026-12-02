class_name GamePreparation
extends Control

signal back_requested
signal play_requested(game: Control, new_round: bool, options: Dictionary)

var game: Control
var game_id := ""
var details: Dictionary
var pending := {}
var has_saved := false
var transitioning := false
var content: VBoxContainer
var options: VBoxContainer
var primary: Button
var configure: Button
var art: GameCover
var scroll: ScrollContainer
var new_game := true

func _ready() -> void:
	name = "GamePreparation"
	game.hide()
	game.process_mode = Node.PROCESS_MODE_DISABLED
	game.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	game.size = size
	add_child(game)
	GameSessions.restore(game, game_id)
	has_saved = has_saved_round(game, game_id)
	new_game = not has_saved
	_build()
	resized.connect(_layout)
	scroll.resized.connect(_layout)
	_layout()

func _build() -> void:
	var background := ColorRect.new()
	background.color = ArcadeUI.BG
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var margin := ArcadeUI.margin(16)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(margin)
	var page := ArcadeUI.column(12)
	margin.add_child(page)
	var header := ArcadeUI.row(10)
	var back := ArcadeUI.navigation_button("back", LocaleText.text("返回游戏列表"), _back)
	back.name = "PreparationBack"
	header.add_child(back)
	var heading := ArcadeUI.wrapped(LocaleText.text(details.title), 18)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	page.add_child(header)
	scroll = preload("res://scripts/ui/menu_scroll.gd").new()
	scroll.name = "PreparationScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.scroll_deadzone = 12
	page.add_child(scroll)
	var center := HBoxContainer.new()
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	content = ArcadeUI.column(16)
	content.name = "PreparationContent"
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_child(content)
	art = GameCover.new()
	art.game_id = game_id
	art.name = "PreparationArtwork"
	content.add_child(art)
	var identity := ArcadeUI.column(6)
	identity.add_child(ArcadeUI.wrapped(LocaleText.text(details.title), 30, ArcadeUI.INK))
	identity.add_child(ArcadeUI.wrapped(LocaleText.text(details.tag) + " · " + LocaleText.text(details.time), 14, ArcadeUI.GREEN))
	identity.add_child(ArcadeUI.wrapped(LocaleText.text(details.desc), 16))
	content.add_child(identity)
	if has_saved:
		var summary := ArcadeUI.panel(details.color, 16)
		var saved_info := ArcadeUI.column(5)
		saved_info.add_child(ArcadeUI.label(LocaleText.text("上次的游戏"), 17, ArcadeUI.GREEN))
		saved_info.add_child(ArcadeUI.wrapped(saved_summary(), 15))
		summary.add_child(saved_info)
		content.add_child(summary)
		configure = ArcadeUI.button(LocaleText.text("配置新一局  +"), _toggle_options)
		configure.name = "ConfigureNewGame"
		configure.toggle_mode = true
		content.add_child(configure)
	options = ArcadeUI.column(10)
	options.name = "StartOptions"
	options.visible = new_game
	content.add_child(options)
	if has_saved: options.add_child(ArcadeUI.wrapped(LocaleText.text("开始新局会替换当前续局，历史成绩保留。"), 14))
	_build_options()
	var rules := ArcadeUI.wrapped(game.instructions if game is ArcadeGame else _short_rules(), 15)
	rules.name = "PreparationRules"
	rules.hide()
	var help := ArcadeUI.button(LocaleText.text("玩法说明  +"), func(): pass)
	help.toggle_mode = true
	help.toggled.connect(func(expanded: bool):
		rules.visible = expanded
		help.text = LocaleText.text("收起说明  −") if expanded else LocaleText.text("玩法说明  +")
	)
	content.add_child(help)
	content.add_child(rules)
	primary = ArcadeUI.button("", _play, true)
	var footer := CenterContainer.new()
	page.add_child(footer)
	footer.add_child(primary)
	_update_primary()
	_fit_buttons(content)

func _layout() -> void:
	if not is_instance_valid(content): return
	content.custom_minimum_size.x = minf(600, maxf(240, size.x - 48))
	content.size_flags_horizontal = Control.SIZE_FILL
	primary.custom_minimum_size.x = minf(600, maxf(240, size.x - 32))
	art.custom_minimum_size.y = clampf(size.y * 0.25, 130, 280)
	if is_instance_valid(game): game.size = size

func _toggle_options() -> void:
	if transitioning: return
	new_game = not new_game
	options.visible = new_game
	configure.text = LocaleText.text("取消新局设置") if new_game else LocaleText.text("配置新一局  +")
	_update_primary()
	if new_game: scroll.ensure_control_visible.call_deferred(options)

func _update_primary() -> void:
	primary.name = "StartGame" if new_game else "ContinueGame"
	primary.text = (LocaleText.text("开始新一局") if has_saved else LocaleText.text("开始游戏")) if new_game else LocaleText.text("继续上次游戏")

func _play() -> void:
	if transitioning or is_queued_for_deletion(): return
	transitioning = true
	primary.disabled = true
	var candidate := game
	remove_child(candidate)
	game = null
	play_requested.emit(candidate, new_game, pending.duplicate())

func _back() -> void:
	if transitioning or is_queued_for_deletion(): return
	transitioning = true
	back_requested.emit()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()

func saved_summary() -> String:
	if GameSessions.identity(game) == "memory":
		return LocaleText.text("第 %d 关 · %d 步 · %d 分") % [game.level_id, game.moves, game.score]
	if GameSessions.identity(game) == "uno":
		return LocaleText.text("%s难度 · 手牌 %d 张") % [LocaleText.text(game.rules.DIFFICULTY_NAMES[game.rules.difficulty]), game.rules.hands[0].size()]
	if GameSessions.identity(game) == "watermelon": return LocaleText.text("得分 %d") % game.board.score
	if GameSessions.identity(game) == "dice": return LocaleText.text("%d 颗骰子 · 最近 %d 次记录") % [game.count, game.history.size()]
	if game is ArcadeGame: return game.score_label.text
	return LocaleText.text("继续上次游戏")

func _short_rules() -> String:
	match game_id:
		"memory": return LocaleText.text("翻开卡片，找出相同的小伙伴。观察后记住位置，配齐所有卡片即可过关。")
		"watermelon": return LocaleText.text("按住拖动瞄准，松手投放。相同水果碰撞后合成更大的水果，留意顶部的危险线。")
		"uno": return LocaleText.text("打出相同颜色或数字的牌，功能牌可以改变回合。剩一张牌时记得喊 UNO，先出完手牌获胜。")
	return LocaleText.text(details.desc)

static func _fit_buttons(node: Node) -> void:
	for child in node.get_children():
		if child is Button:
			child.custom_minimum_size.y = maxf(44, child.custom_minimum_size.y)
			child.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			child.add_theme_font_size_override("font_size", 16)
			for state in ["normal", "hover", "pressed", "disabled", "focus"]:
				var style := child.get_theme_stylebox(state).duplicate() as StyleBox
				style.content_margin_left = 10
				style.content_margin_right = 10
				child.add_theme_stylebox_override(state, style)
		_fit_buttons(child)

func _build_options() -> void:
	match game_id:
		"uno": choice(options, pending, "uno_difficulty", LocaleText.text("电脑难度"), game.rules.DIFFICULTY_NAMES, [0,1,2], game.rules.difficulty)
		"memory":
			choice(options, pending, "difficulty", LocaleText.text("观察难度"), game.DIFFICULTIES, [0,1,2], game.difficulty)
		"mole":
			choice(options, pending, "mole_difficulty", LocaleText.text("守卫难度"), [LocaleText.text("简单"), LocaleText.text("普通"), LocaleText.text("困难")], [0,1,2], game.rules.difficulty)
		"snake":
			choice(options, pending, "speed", LocaleText.text("移动速度"), [LocaleText.text("悠闲"), LocaleText.text("标准"), LocaleText.text("敏捷")], [0.20,0.16,0.11], game.speed)
			choice(options, pending, "wrap", LocaleText.text("边界"), [LocaleText.text("经典撞墙"), LocaleText.text("穿墙环绕")], [false,true], game.rules.wrap_edges)
		"gomoku", "reversi":
			choice(options, pending, "ai_enabled", LocaleText.text("对手"), [LocaleText.text("电脑"), LocaleText.text("双人同屏")], [true,false], game.ai_enabled)
			choice(options, pending, "difficulty", LocaleText.text("电脑难度"), [LocaleText.text("入门"), LocaleText.text("标准"), LocaleText.text("挑战")], [1,2,3], game.difficulty)
		"ludo":
			choice(options, pending, "ai_enabled", LocaleText.text("对手"), [LocaleText.text("单人 + 电脑"), LocaleText.text("四人同屏")], [true,false], game.ai_enabled)
			choice(options, pending, "express", LocaleText.text("航程"), [LocaleText.text("经典 · 4 架抵达"), LocaleText.text("极速 · 2 架抵达")], [false,true], game.express)
		"jigsaw": choice(options, pending, "dimension", LocaleText.text("拼图块数"), [LocaleText.text("9 片"), LocaleText.text("16 片"), LocaleText.text("25 片")], [3,4,5], game.dimension)
		"dice": choice(options, pending, "count", LocaleText.text("骰子数量"), [LocaleText.text("1 颗"), LocaleText.text("2 颗"), LocaleText.text("3 颗")], [1,2,3], game.count)
		"tetris": choice(options, pending, "mode", LocaleText.text("挑战模式"), game.MODES, [0,1,2], game.mode)
		"link": choice(options, pending, "mode", LocaleText.text("花园玩法"), game.MODES, [0,1,2], game.mode)
		"mines": choice(options, pending, "mode", LocaleText.text("勘探区域"), [LocaleText.text("初级 · 9 × 9"), LocaleText.text("中级 · 16 × 16")], [1,2], game.mode)
		"tap_match", "bubble", "breakout", "sokoban", "spot":
			var total: int = {"tap_match":4,"bubble":8,"breakout":8,"sokoban":12,"spot":10}[game_id]
			options.add_child(ArcadeUI.label(LocaleText.text("起始关卡"), 15, ArcadeUI.INK))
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

static func start_new_game(game: Control, pending: Dictionary) -> void:
	GameSessions.started(game)
	for key in pending:
		if key == "wrap": game.rules.wrap_edges = pending[key]
		elif key == "uno_difficulty" or key == "mole_difficulty": game.rules.difficulty = pending[key]
		else: game.set(key, pending[key])
	if GameSessions.identity(game) == "memory": game.journey.set_preview_difficulty(game.difficulty)
	if game is ArcadeGame: game.new_round()
	else: game.restart()

static func choice(parent: VBoxContainer, pending: Dictionary, key: String, title: String, labels: Array, values: Array, current: Variant) -> void:
	parent.add_child(ArcadeUI.label(title, 15))
	var row := GridContainer.new()
	row.columns = labels.size() if LocaleText.text(str(labels[0])).length() <= 5 else 1
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 5)
	parent.add_child(row)
	var group := ButtonGroup.new()
	pending[key] = current
	for index in range(labels.size()):
		var button := ArcadeUI.button(LocaleText.text(str(labels[index])), func(): pending[key] = values[index])
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = current == values[index]
		button.custom_minimum_size.y = 44
		button.add_theme_stylebox_override("pressed", ArcadeUI.style(Color("d6e7dd"), 12, Color("26765b")))
		row.add_child(button)

static func has_saved_round(game: Control, id: String) -> bool:
	if game is ArcadeGame and game.round_over: return false
	if GameSessions.identity(game) == "memory" and game.matched.size() == game.deck.size(): return false
	if game.get_meta("session_restored", false) or game.get_meta("native_restored", false): return true
	match id:
		"memory": return not game.journey.saved_round().is_empty() or game.started or game.moves > 0 or game.elapsed > 0
		"tetris", "mole": return game.resumed
		"breakout": return game.resume_wait
		"mines": return game.awaiting_resume
		"link": return game.begun
		"bubble": return game.rules.shots_used > 0
		"sokoban": return not game.route.is_empty()
		"spot": return not game.rules.found.is_empty() or game.elapsed > 0
	return false

static func resume_game(game: Control, id: String) -> void:
	GameSessions.started(game)
	match id:
		"uno":
			game.choosing_difficulty = false
			game.page.show()
			game.refresh()
		"tap_match":
			if game.rules.ended and not game.rules.won: game._offer_rescue.call_deferred()
		"tetris", "snake", "mole":
			var active: bool = game.rules.running if id == "mole" else game.running
			if not active: game._start()
		"link": game._dismiss_resume()
		"mines": game._resume_session()
		"breakout":
			if game.resume_wait: game._start()

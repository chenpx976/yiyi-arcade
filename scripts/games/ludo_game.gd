class_name LudoGame
extends ArcadeGame

const CharacterStyle = preload("res://scripts/ui/game_character_style.gd")
const NAMES := ["红方", "黄方", "绿方", "蓝方"]
var rules := LudoRules.new()
var ai_enabled := true
var express := false
var busy := false
var ai_wait := 0.8
var roll_button: Button
var piece_buttons: Array[Button] = []
var roll_clock := 0.0
var roll_age := 0.0
var skip_wait := 0.0

func _ready() -> void:
	game_id = "ludo"
	game_title = LocaleText.text("枫林冒险飞行棋")
	tagline = LocaleText.text("READY FOR TAKEOFF / 四色航线，一起出发")
	instructions = LocaleText.text("四方各 4 只小怪物，掷 6 出发并奖励再掷一次。点击中央骰子或掷骰按钮开始。点击棋盘上的小怪物预览落点，再次点击确认；也可直接按编号移动。抵达同色航点可跳 4 格，专属飞跃点可跨越 12 格。落到对方小怪物的位置会把它送回基地，己方可叠放。\n绕外圈一周后进入同色终点航道，超出终点则反弹；4 只全部抵达即获胜。无棋可走自动换人。菜单提供极速航班：5 或 6 点可出发，先抵达 2 只即胜；经典航程为 6 点出发、4 只抵达。两种模式分开记录成绩。采用本合集休闲规则：没有连续三次 6 惩罚，飞跃只检查落点。")
	super._ready()

func make_board() -> BoardCanvas:
	var result := LudoBoard.new()
	result.rules = rules
	result.tapped.connect(_select_plane)
	return result

func configure_controls() -> void:
	roll_button = add_action(LocaleText.text("掷骰子"), _roll, true)
	roll_button.reparent(side)
	side.move_child(roll_button, 1)
	add_menu_action(LocaleText.text("切换对战"), _mode)
	add_menu_action(LocaleText.text("航程模式"), _journey_menu)
	for player in range(4):
		CharacterStyle.install(self, "side_%d" % player, LocaleText.text("%s角色") % LocaleText.text(NAMES[player]), [17, 74, 16, 86][player], func(id: int):
			board.character_textures[player] = MonsterCatalog.portrait(id) if id >= 0 else null
		, LocaleText.text("原版小怪物"))
	for i in range(4):
		piece_buttons.append(add_action(LocaleText.text("小怪物 %d") % (i + 1), _choose.bind(i)))

func new_round() -> void:
	game_id = "ludo_express" if express else "ludo"
	rules.launch_min = 5 if express else 6
	rules.finish_goal = 2 if express else 4
	super.new_round()
	rules.start()
	busy = false
	ai_wait = 0.8
	roll_age = 0
	skip_wait = 0
	board.reset_effects()
	_refresh()

func _roll() -> void:
	if busy or round_over or rules.die != 0 or (ai_enabled and rules.turn != 0):
		return
	_begin_roll()

func _begin_roll() -> void:
	busy = true
	roll_age = 0.55
	roll_clock = 0
	board.rolling = true
	sound("flip")
	_refresh()

func _process(delta: float) -> void:
	if not is_instance_valid(board) or round_over:
		return
	if skip_wait > 0:
		skip_wait = maxf(0, skip_wait - delta)
		if skip_wait == 0:
			rules.pass_turn()
			busy = false
			ai_wait = 0.8
			_refresh()
		return
	if roll_age > 0:
		roll_age -= delta
		roll_clock += delta
		if roll_clock > 0.065:
			roll_clock = 0
			board.dice_value = randi_range(1, 6)
			roll_button.text = LocaleText.text("掷骰中…")
		if roll_age <= 0:
			rules.roll()
			board.rolling = false
			board.dice_value = rules.die
			if rules.die == 6:
				sound("match", 1.2)
			busy = false
			_refresh()
			if rules.legal_pieces().is_empty():
				_skip()
			ai_wait = 0.65
		return
	if busy or board.animation < 1:
		return
	if ai_enabled and rules.turn != 0:
		ai_wait -= delta
		if ai_wait <= 0:
			if rules.die == 0:
				_begin_roll()
			else:
				_move(rules.best_piece())

func _choose(piece: int) -> void:
	if busy or round_over or board.animation < 1 or (ai_enabled and rules.turn != 0):
		return
	_move(piece)

func _move(piece: int) -> void:
	if piece < 0:
		return
	board.selected = -1
	var player := rules.turn
	var before: int = rules.planes[player][piece]
	var previous: Array = rules.planes.duplicate(true)
	if not rules.play(piece):
		return
	board.captured.clear()
	for opponent in range(4):
		if opponent == player:
			continue
		for aircraft in range(4):
			if previous[opponent][aircraft] >= 0 and rules.planes[opponent][aircraft] == -1:
				board.captured.append({"player": opponent, "piece": aircraft, "origin": board.position_for(opponent, aircraft, previous[opponent][aircraft]) / board.size})
	board.animate_move(player, piece, before, rules.last_path)
	busy = true
	sound("match", 0.9)
	ai_wait = 0.7
	_refresh()
	var serial := round_serial
	await get_tree().create_timer(maxf(0.35, (rules.last_path.size() + 1) * 0.085) + (0.45 if not board.captured.is_empty() else 0.0) + 0.04, false).timeout
	if not is_inside_tree() or serial != round_serial:
		return
	busy = false
	_refresh()
	if rules.winner >= 0:
		finish(LocaleText.text("%s航程完成！") % LocaleText.text(NAMES[rules.winner]), LocaleText.text("%d 只小怪物平安到达，航程圆满完成。") % rules.finish_goal, rules.finish_goal * 100 if rules.winner == 0 else rules.planes[0].count(57) * 100, rules.winner == 0 or not ai_enabled)

func _skip() -> void:
	busy = true
	skip_wait = 0.8

func _refresh() -> void:
	var display_turn: int = rules.last_player if busy and (board.animation < 1 or board.return_progress < 1) else rules.turn
	board.view_turn = display_turn
	score_label.text = LocaleText.text("%s · 抵达 %d / %d") % [LocaleText.text(NAMES[display_turn]), rules.planes[display_turn].count(57), rules.finish_goal]
	score_label.add_theme_color_override("font_color", LudoBoard.COLORS[display_turn])
	status_label.text = rules.status.replace(LocaleText.text("架飞机"), LocaleText.text("只小怪物")).replace(LocaleText.text("起飞"), LocaleText.text("出发"))
	roll_button.text = LocaleText.text("掷骰子") if rules.die == 0 else LocaleText.text("骰子 · %d") % rules.die
	var human := not ai_enabled or rules.turn == 0
	if not human:
		roll_button.text = LocaleText.text("%s行动中") % LocaleText.text(NAMES[rules.turn])
	elif rules.die > 0 and not rules.legal_pieces().is_empty():
		roll_button.text = LocaleText.text("%d 点 · 选择下方编号前进") % rules.die
	board.interactive = human and not busy and not round_over and rules.die > 0
	board.can_roll = human and not busy and not round_over and rules.die == 0
	if rules.die > 0:
		board.dice_value = rules.die
	roll_button.disabled = not human or busy or rules.die != 0 or round_over
	for i in range(4):
		piece_buttons[i].disabled = not human or busy or i not in rules.legal_pieces() or round_over
		var progress: int = rules.planes[rules.turn][i]
		piece_buttons[i].text = LocaleText.text("%d 号 · %s") % [i + 1, LocaleText.text("基地") if progress < 0 else (LocaleText.text("抵达") if progress == 57 else LocaleText.text("前进"))]
	board.queue_redraw()

func _mode() -> void:
	var menu := GameMenu.open(self, LocaleText.text("选择对战"), LocaleText.text("切换会重开。单人模式由你执红，其他三方为电脑；四人同屏依次轮流操作。"), new_round, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	col.add_child(ArcadeUI.button(LocaleText.text("切换到") + (LocaleText.text("四人同屏") if ai_enabled else LocaleText.text("单人对战")), func():
		ai_enabled = not ai_enabled
		menu.close()
		new_round()
	))

func _select_plane(point: Vector2) -> void:
	if board.can_roll and board.dice_rect().grow(maxf(0, (44 - board.dice_rect().size.x) / 2)).has_point(point * board.size):
		_roll()
		return
	if not board.interactive or board.animation < 1:
		return
	var piece: int = board.piece_at(point)
	if piece < 0:
		return
	if board.selected == piece:
		_choose(piece)
		return
	board.selected = piece
	var target: int = rules.destination(rules.planes[rules.turn][piece])
	var outcome := LocaleText.text("直达终点") if target == 57 else (LocaleText.text("进入安全航道") if target >= 52 else LocaleText.text("金圈为预计落点"))
	if target < 52:
		var captures := 0
		for opponent in range(4):
			if opponent == rules.turn:
				continue
			for progress in rules.planes[opponent]:
				if progress >= 0 and progress < 52 and LudoRules.track_index(opponent, progress) == LudoRules.track_index(rules.turn, target):
					captures += 1
		if captures > 0:
			outcome = LocaleText.text("可撞回 %d 只小怪物") % captures
	status_label.text = LocaleText.text("%d 号：%s · 再点一次小怪物确认") % [piece + 1, outcome]
	board.queue_redraw()

func _journey_menu() -> void:
	var menu := GameMenu.open(self, LocaleText.text("选择航程"), LocaleText.text("经典：6 点出发，4 只抵达获胜。极速：5 或 6 点出发，先抵达 2 只获胜。两种模式均只有 6 点奖励再掷；选择后重新开局。"), new_round, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	for quick in [false, true]:
		col.add_child(ArcadeUI.button(LocaleText.text("极速航班 · 2 只抵达") if quick else LocaleText.text("经典航程 · 4 只抵达"), func():
			express = quick
			menu.close()
			new_round()
		))

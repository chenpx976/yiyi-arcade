class_name LudoGame
extends ArcadeGame

const NAMES := ["红方", "黄方", "绿方", "蓝方"]
var rules := LudoRules.new()
var ai_enabled := true
var busy := false
var ai_wait := 0.8
var roll_button: Button
var piece_buttons: Array[Button] = []
var roll_clock := 0.0
var roll_age := 0.0

func _ready() -> void:
	game_id = "ludo"
	game_title = "飞行棋"
	tagline = "READY FOR TAKEOFF / 四色航线，一起出发"
	instructions = "四方各 4 架飞机，掷 6 起飞并奖励再掷一次。点击棋盘上的飞机预览落点，再次点击确认；也可直接按编号移动。抵达同色航点可跳 4 格，专属飞跃点可跨越 12 格。落到对方飞机的位置会把它送回基地，己方可叠放。\n绕外圈一周后进入同色终点航道，超出终点则反弹；4 架全部抵达即获胜。无棋可走自动换人。采用本合集休闲规则：没有连续三次 6 惩罚，飞跃只检查落点。"
	super._ready()

func make_board() -> BoardCanvas:
	var result := LudoBoard.new()
	result.rules = rules
	result.tapped.connect(_select_plane)
	return result

func configure_controls() -> void:
	roll_button = add_action("掷骰子", _roll, true)
	add_menu_action("切换对战", _mode)
	for i in range(4):
		piece_buttons.append(add_action("飞机 %d" % (i + 1), _choose.bind(i)))

func new_round() -> void:
	super.new_round()
	rules.start()
	busy = false
	ai_wait = 0.8
	roll_age = 0
	board.animation = 1
	board.selected = -1
	_refresh()

func _roll() -> void:
	if busy or round_over or rules.die != 0 or (ai_enabled and rules.turn != 0):
		return
	_begin_roll()

func _begin_roll() -> void:
	busy = true
	roll_age = 0.55
	roll_clock = 0
	sound("flip")
	_refresh()

func _process(delta: float) -> void:
	if not is_instance_valid(board) or round_over:
		return
	if roll_age > 0:
		roll_age -= delta
		roll_clock += delta
		if roll_clock > 0.065:
			roll_clock = 0
			roll_button.text = "骰子 · %d" % randi_range(1, 6)
		if roll_age <= 0:
			rules.roll()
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
	if not rules.play(piece):
		return
	board.animate_move(player, piece, before, rules.last_path)
	busy = true
	sound("match", 0.9)
	ai_wait = 0.7
	_refresh()
	var serial := round_serial
	await get_tree().create_timer(maxf(0.35, (rules.last_path.size() + 1) * 0.085) + 0.04, false).timeout
	if not is_inside_tree() or serial != round_serial:
		return
	busy = false
	_refresh()
	if rules.winner >= 0:
		finish(NAMES[rules.winner] + "全部抵达！", "四架飞机平安到达，航程圆满完成。", 400 if rules.winner == 0 else rules.planes[0].count(57) * 100, rules.winner == 0 or not ai_enabled)

func _skip() -> void:
	busy = true
	var serial := round_serial
	await get_tree().create_timer(0.8, false).timeout
	if is_inside_tree() and serial == round_serial:
		rules.pass_turn()
		busy = false
		ai_wait = 0.8
		_refresh()

func _refresh() -> void:
	score_label.text = "%s · 终点 %d / 4" % [NAMES[rules.turn], rules.planes[rules.turn].count(57)]
	score_label.add_theme_color_override("font_color", LudoBoard.COLORS[rules.turn])
	status_label.text = rules.status
	roll_button.text = "掷骰子" if rules.die == 0 else "骰子 · %d" % rules.die
	var human := not ai_enabled or rules.turn == 0
	board.interactive = human and not busy and not round_over and rules.die > 0
	roll_button.disabled = not human or busy or rules.die != 0 or round_over
	for i in range(4):
		piece_buttons[i].disabled = not human or busy or i not in rules.legal_pieces() or round_over
		var progress: int = rules.planes[rules.turn][i]
		piece_buttons[i].text = "%d 号 · %s" % [i + 1, "基地" if progress < 0 else ("抵达" if progress == 57 else "前进")]
	board.queue_redraw()

func _mode() -> void:
	var menu := GameMenu.open(self, "选择对战", "切换会重开。单人模式由你执红，其他三方为电脑；四人同屏依次轮流操作。", new_round, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	col.add_child(ArcadeUI.button("切换到" + ("四人同屏" if ai_enabled else "单人对战"), func():
		ai_enabled = not ai_enabled
		menu.close()
		new_round()
	))

func _select_plane(point: Vector2) -> void:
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
	var outcome := "直达终点" if target == 57 else ("进入安全航道" if target >= 52 else "金圈为预计落点")
	if target < 52:
		var captures := 0
		for opponent in range(4):
			if opponent == rules.turn:
				continue
			for progress in rules.planes[opponent]:
				if progress >= 0 and progress < 52 and LudoRules.track_index(opponent, progress) == LudoRules.track_index(rules.turn, target):
					captures += 1
		if captures > 0:
			outcome = "可撞回 %d 架飞机" % captures
	status_label.text = "%d 号：%s · 再点一次飞机确认" % [piece + 1, outcome]
	board.queue_redraw()

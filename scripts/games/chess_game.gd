class_name ChessGame
extends ArcadeGame

var reversi := false
var rules: Variant
var ai_enabled := true
var ai_delay := 0.0
var selected := -1
var confirm_button: Button
var undo_button: Button
var mode_button: Button
var locked := false
var difficulty := 2

func _ready() -> void:
	game_id = "reversi" if reversi else "gomoku"
	game_title = "翻转棋" if reversi else "五子棋"
	tagline = "TURN THE TIDE / 黑白之间，步步有趣" if reversi else "FIVE IN A ROW / 落子有声，连成一线"
	instructions = "黑棋先行。落子必须在任意方向夹住对方棋子，夹住的全部翻转。无合法位置会自动让行；双方都无法落子时，棋子多的一方获胜。圆点标出可落子处。" if reversi else "15 × 15 自由五子棋，黑棋先行。横、竖或斜向连续至少五子即胜；不设禁手。点选位置后再按落子，避免小屏误触。"
	instructions += "\n可切换电脑对战或双人同屏。悔棋会回到你上一次落子之前；已结算的棋局不能悔棋。"
	rules = ReversiRules.new() if reversi else GomokuRules.new()
	super._ready()

func make_board() -> BoardCanvas:
	var result := ChessBoard.new()
	result.reversi = reversi
	result.tapped.connect(_select)
	result.dragged.connect(_select)
	return result

func configure_controls() -> void:
	confirm_button = add_action("落子", _confirm, true)
	undo_button = add_action("悔棋", _undo)
	mode_button = add_menu_action("电脑对战", _choose_mode)
	add_action("提示一步", _hint)
	add_menu_action("电脑难度", _difficulty_menu)

func new_round() -> void:
	super.new_round()
	rules.start()
	selected = -1
	locked = false
	ai_delay = 0
	_refresh()

func _select(point: Vector2) -> void:
	if locked or round_over or (ai_enabled and rules.turn == 2):
		return
	var index: int = board.cell_at(point)
	if index < 0 or rules.cells[index] != 0:
		return
	if reversi and rules.captures(index, rules.turn).is_empty():
		status_label.text = "这里无法夹住对方棋子，请选择圆点位置。"
		return
	selected = index
	_refresh()
	sound("flip", 1.2)

func _confirm() -> void:
	if selected < 0 or locked or round_over or (ai_enabled and rules.turn == 2):
		return
	_play(selected)

func _play(index: int) -> void:
	if not rules.play(index):
		return
	selected = -1
	var changed: Array[int] = [index]
	if reversi:
		changed.append_array(rules.flipped)
	board.animate(changed)
	sound("match", 0.9)
	ai_delay = 0.65
	_refresh()
	if rules.winner != -1:
		locked = true
		var serial := round_serial
		await get_tree().create_timer(0.55, false).timeout
		if is_inside_tree() and serial == round_serial:
			var won: bool = rules.winner == 1 or (not ai_enabled and rules.winner != 0)
			var title := "双方平局" if rules.winner == 0 else ("黑棋获胜" if rules.winner == 1 else "白棋获胜")
			var detail := "黑棋 %d · 白棋 %d" % [rules.count(1), rules.count(2)] if reversi else "共落下 %d 子，五子连线完成！" % rules.history.size()
			finish(title, detail, rules.count(1) if reversi else (1000 - rules.history.size() if won else 0), won)

func _process(delta: float) -> void:
	if not is_instance_valid(board) or locked or round_over or not ai_enabled or rules.turn != 2:
		return
	ai_delay -= delta
	if ai_delay <= 0:
		var choice: int = _computer_move()
		if choice >= 0:
			_play(choice)

func _refresh() -> void:
	board.cells = rules.cells
	board.selected = selected
	board.preview_flips.assign(rules.captures(selected, rules.turn) if reversi and selected >= 0 else [])
	board.last_move = rules.last_move if reversi else (-1 if rules.history.is_empty() else rules.history.back())
	board.legal.assign(rules.legal_moves(rules.turn) if reversi else [])
	board.winning.assign([] if reversi else rules.winning_line)
	board.queue_redraw()
	score_label.text = "黑 %d  /  白 %d" % [rules.count(1), rules.count(2)] if reversi else "第 %d 手" % (rules.history.size() + 1)
	status_label.text = "白棋正在思考…" if ai_enabled and rules.turn == 2 else ("黑棋回合" if rules.turn == 1 else "白棋回合")
	if reversi and rules.passed != 0:
		status_label.text += " · 对方无棋可下，自动让行"
	if selected >= 0:
		var n := 8 if reversi else 15
		status_label.text = "已选第 %d 行、第 %d 列，确认后落子。" % [selected / n + 1, selected % n + 1]
	if reversi and selected >= 0:
		status_label.text = "此处将翻转 %d 枚棋子，确认后落子。" % board.preview_flips.size()
	confirm_button.text = "先选落点"
	if selected >= 0:
		confirm_button.text = "翻转 %d 子" % board.preview_flips.size() if reversi else "落子 · %s%d" % [String.chr(65 + selected % 15), selected / 15 + 1]
	elif not locked and not round_over and (not ai_enabled or rules.turn == 1):
		status_label.text = "可落 %d 处 · 点亮点预览翻转" % board.legal.size() if reversi else "点选或拖动定位，再按下方确认落子"
	confirm_button.disabled = selected < 0 or locked or round_over
	undo_button.disabled = rules.history.is_empty() or round_over or locked
	mode_button.text = "电脑对战" if ai_enabled else "双人同屏"

func _undo() -> void:
	if round_over or locked or rules.history.is_empty():
		return
	# Reversi can pass, so undo until the human is actually to move again.
	rules.undo()
	while ai_enabled and rules.turn != 1 and not rules.history.is_empty():
		rules.undo()
	selected = -1
	_refresh()

func _hint() -> void:
	if round_over or locked or (ai_enabled and rules.turn == 2):
		return
	selected = rules.best_move()
	_refresh()
	status_label.text = "金色圈是建议位置，是否落子由你决定。"

func _choose_mode() -> void:
	var menu := GameMenu.open(self, "切换对战", "切换会重新开局。电脑执白，双人模式双方轮流在同一台设备落子。", new_round, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	col.add_child(ArcadeUI.button("切换到" + ("双人同屏" if ai_enabled else "电脑对战"), func():
		ai_enabled = not ai_enabled
		menu.close()
		new_round()
	))

func _computer_move() -> int:
	return rules.best_move(difficulty)

func _difficulty_menu() -> void:
	var menu := GameMenu.open(self, "电脑难度", "入门便于练习；标准兼顾攻防；挑战会进一步推演。选择后重新开局。", new_round, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	for n in range(1, 4):
		col.add_child(ArcadeUI.button(["入门", "标准", "挑战"][n - 1], func():
			difficulty = n
			ai_enabled = true
			menu.close()
			new_round()
		))

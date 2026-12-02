class_name Merge2048Game
extends ArcadeGame

var rules := Merge2048Rules.new()
var undo_button: Button
var goal_announced := false
var pending_moves: Array[Vector2i] = []
var end_button: Button

func _ready() -> void:
	game_id = "2048"
	game_title = "2048"
	tagline = LocaleText.text("SMALL MOVES, BIG NUMBERS / 一步一步，合到 2048")
	instructions = LocaleText.text("滑动棋盘或按方向键，让所有数字向同一方向移动。相同数字碰撞后合并，每个方块一回合只能合并一次。有效移动后随机出现 2 或 4。\n合出 2048 后可继续挑战；没有空位且不能合并时结束。可以撤销上一步，旋转设备不会重开。")
	super._ready()

func make_board() -> BoardCanvas:
	var result := Merge2048Board.new()
	result.rules = rules
	result.swiped.connect(_move)
	return result

func configure_controls() -> void:
	undo_button = add_action(LocaleText.text("撤销一步"), _undo)
	end_button = add_action(LocaleText.text("结算本局"), _settle)

func new_round() -> void:
	super.new_round()
	rules.start()
	goal_announced = false
	pending_moves.clear()
	board.progress = 1
	_refresh()

func _move(direction: Vector2i) -> void:
	if round_over or rules.ended:
		return
	if board.progress < 1:
		if pending_moves.size() < 2:
			pending_moves.append(direction)
		return
	var old_score := rules.score
	if not rules.move(direction):
		status_label.text = LocaleText.text("这个方向移不动，试试另一个方向。")
		return
	board.progress = 0
	sound("match" if rules.score > old_score else "flip")
	_refresh()
	if rules.reached_goal and not goal_announced:
		goal_announced = true
		status_label.text = LocaleText.text("2048 达成！继续向 4096 挑战吧。")
		sound("win")
	if rules.ended:
		pending_moves.clear()

func _process(_delta: float) -> void:
	if is_instance_valid(board) and board.progress >= 1 and not pending_moves.is_empty():
		_move(pending_moves.pop_front())

func _settle() -> void:
	if rules.ended:
		finish(LocaleText.text("棋盘装满啦"), LocaleText.text("得分 %d · 最大方块 %d") % [rules.score, rules.cells.max()], rules.score, rules.reached_goal)

func _undo() -> void:
	if round_over or board.progress < 1:
		return
	if rules.undo():
		pending_moves.clear()
		board.progress = 1
		_refresh()

func _refresh() -> void:
	score_label.text = LocaleText.text("得分 %d · 最大 %d") % [rules.score, rules.cells.max()]
	status_label.text = LocaleText.text("滑动棋盘合并数字，试着把大数字留在角落。")
	if rules.ended:
		status_label.text = LocaleText.text("无路可走：撤销一步补救，或结算本局。")
	elif rules.cells.count(0) <= 2:
		status_label.text = LocaleText.text("空间紧张，先观察哪一行还能合并。")
	end_button.disabled = not rules.ended
	end_button.visible = rules.ended
	_layout.call_deferred()
	undo_button.disabled = rules.previous.is_empty() or round_over
	board.queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var keys := {KEY_LEFT: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT, KEY_UP: Vector2i.UP, KEY_DOWN: Vector2i.DOWN}
		if event.keycode in keys:
			_move(keys[event.keycode])
			get_viewport().set_input_as_handled()

func pause_game() -> void:
	pending_moves.clear()
	super.pause_game()

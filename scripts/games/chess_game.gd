class_name ChessGame
extends ArcadeGame

const CharacterPicker = preload("res://scripts/ui/monster_picker.gd")

static var settings_path := "user://chess_settings.cfg"

var confirm_moves := true
var placement_button: Button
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
var character_ids: Array[int] = [-1, -1]

func _ready() -> void:
	game_id = "reversi" if reversi else "gomoku"
	game_title = LocaleText.text("翻转棋") if reversi else LocaleText.text("五子棋")
	tagline = LocaleText.text("TURN THE TIDE / 黑白之间，步步有趣") if reversi else LocaleText.text("FIVE IN A ROW / 落子有声，连成一线")
	instructions = LocaleText.text("黑棋先行。落子必须在任意方向夹住对方棋子，夹住的全部翻转。无合法位置会自动让行；双方都无法落子时，棋子多的一方获胜。圆点标出可落子处。") if reversi else LocaleText.text("15 × 15 自由五子棋，黑棋先行。横、竖或斜向连续至少五子即胜；不设禁手。")
	instructions += LocaleText.text("\n点击落子：轻点即下；确认落子：先预览，再点同一位置或按确认落子。拖动只定位，不落子。可在菜单切换落子方式。")
	instructions += LocaleText.text("\n可切换电脑对战或双人同屏。悔棋会回到你上一次落子之前；已结算的棋局不能悔棋。")
	_load_placement_mode()
	rules = ReversiRules.new() if reversi else GomokuRules.new()
	super._ready()

func make_board() -> BoardCanvas:
	var result := ChessBoard.new()
	result.reversi = reversi
	for side in range(2):
		if character_ids[side] >= 0:
			result.character_textures[side] = MonsterCatalog.portrait(character_ids[side])
	result.tapped.connect(_tap)
	result.dragged.connect(_select)
	return result

func configure_controls() -> void:
	confirm_button = add_action(LocaleText.text("确认落子"), _confirm, true)
	undo_button = add_action(LocaleText.text("悔棋"), _undo)
	mode_button = add_menu_action(LocaleText.text("电脑对战"), _choose_mode)
	add_action(LocaleText.text("提示一步"), _hint)
	add_menu_action(LocaleText.text("电脑难度"), _difficulty_menu)
	placement_button = add_menu_action(LocaleText.text("落子方式"), _placement_menu)
	add_menu_action(LocaleText.text("自选角色棋子"), _character_menu)

func new_round() -> void:
	super.new_round()
	rules.start()
	selected = -1
	locked = false
	ai_delay = 0
	_refresh()

func _tap(point: Vector2) -> void:
	if locked or round_over or (ai_enabled and rules.turn == 2):
		return
	var index: int = board.cell_at(point)
	if index < 0 or rules.cells[index] != 0:
		return
	if reversi and rules.captures(index, rules.turn).is_empty():
		status_label.text = LocaleText.text("这里无法夹住对方棋子，请选择圆点位置。")
		return
	if not confirm_moves or index == selected:
		_play(index)
	else:
		_select(point)

func _select(point: Vector2) -> void:
	if locked or round_over or (ai_enabled and rules.turn == 2):
		return
	var index: int = board.cell_at(point)
	if index < 0 or rules.cells[index] != 0:
		return
	if reversi and rules.captures(index, rules.turn).is_empty():
		status_label.text = LocaleText.text("这里无法夹住对方棋子，请选择圆点位置。")
		return
	if selected == index:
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
			var title := LocaleText.text("双方平局") if rules.winner == 0 else (LocaleText.text("黑棋获胜") if rules.winner == 1 else LocaleText.text("白棋获胜"))
			var detail := LocaleText.text("黑棋 %d · 白棋 %d") % [rules.count(1), rules.count(2)] if reversi else LocaleText.text("共落下 %d 子，五子连线完成！") % rules.history.size()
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
	board.preview_player = rules.turn
	board.preview_flips.assign(rules.captures(selected, rules.turn) if reversi and selected >= 0 else [])
	board.last_move = rules.last_move if reversi else (-1 if rules.history.is_empty() else rules.history.back())
	board.legal.assign(rules.legal_moves(rules.turn) if reversi else [])
	board.winning.assign([] if reversi else rules.winning_line)
	board.queue_redraw()
	score_label.text = LocaleText.text("黑 %d  /  白 %d") % [rules.count(1), rules.count(2)] if reversi else LocaleText.text("第 %d 手") % (rules.history.size() + 1)
	status_label.text = LocaleText.text("白棋正在思考…") if ai_enabled and rules.turn == 2 else (LocaleText.text("黑棋回合") if rules.turn == 1 else LocaleText.text("白棋回合"))
	if reversi and rules.passed != 0:
		status_label.text += LocaleText.text(" · 对方无棋可下，自动让行")
	if selected >= 0:
		var n := 8 if reversi else 15
		var coordinate := "%s%d" % [String.chr(65 + selected % n), selected / n + 1]
		status_label.text = LocaleText.text("%s · 再点此处或按确认落子") % coordinate
		if reversi:
			status_label.text = LocaleText.text("%s · 将翻转 %d 子 · 再点确认") % [coordinate, board.preview_flips.size()]
	elif not locked and not round_over and (not ai_enabled or rules.turn == 1):
		status_label.text = LocaleText.text("点选预览，再点同一位置落子") if confirm_moves else LocaleText.text("轻点落子 · 拖动只预览")
		if reversi:
			status_label.text = LocaleText.text("可落 %d 处 · ") % board.legal.size() + status_label.text
	confirm_button.text = LocaleText.text("确认落子")
	confirm_button.disabled = selected < 0 or locked or round_over or (ai_enabled and rules.turn == 2)
	placement_button.text = LocaleText.text("落子方式：") + (LocaleText.text("确认落子") if confirm_moves else LocaleText.text("点击落子"))
	undo_button.disabled = rules.history.is_empty() or round_over or locked
	mode_button.text = LocaleText.text("电脑对战") if ai_enabled else LocaleText.text("双人同屏")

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
	status_label.text = LocaleText.text("建议位置已预览 · 点棋子或按确认落子")

func _choose_mode() -> void:
	var menu := GameMenu.open(self, LocaleText.text("切换对战"), LocaleText.text("切换会重新开局。电脑执白，双人模式双方轮流在同一台设备落子。"), new_round, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	col.add_child(ArcadeUI.button(LocaleText.text("切换到") + (LocaleText.text("双人同屏") if ai_enabled else LocaleText.text("电脑对战")), func():
		ai_enabled = not ai_enabled
		menu.close()
		new_round()
	))

func _computer_move() -> int:
	return rules.best_move(difficulty)

func _difficulty_menu() -> void:
	var menu := GameMenu.open(self, LocaleText.text("电脑难度"), LocaleText.text("入门便于练习；标准兼顾攻防；挑战会进一步推演。选择后重新开局。"), new_round, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	for n in range(1, 4):
		col.add_child(ArcadeUI.button([LocaleText.text("入门"), LocaleText.text("标准"), LocaleText.text("挑战")][n - 1], func():
			difficulty = n
			ai_enabled = true
			menu.close()
			new_round()
		))

func _load_placement_mode() -> void:
	confirm_moves = not reversi and OS.has_feature("mobile")
	var config := ConfigFile.new()
	if config.load(settings_path) == OK:
		var saved: Variant = config.get_value(game_id, "confirm_moves", confirm_moves)
		if saved is bool:
			confirm_moves = saved
		for side in range(2):
			var id: Variant = config.get_value(game_id, "character_%d" % side, -1)
			if id is int and id >= -1 and id < MonsterCatalog.NAMES.size():
				character_ids[side] = id

func _set_placement_mode(require_confirmation: bool) -> void:
	confirm_moves = require_confirmation
	selected = -1
	board.cancel_gesture()
	var config := ConfigFile.new()
	config.load(settings_path)
	config.set_value(game_id, "confirm_moves", confirm_moves)
	var error := config.save(settings_path)
	_refresh()
	if error != OK:
		status_label.text = LocaleText.text("落子方式已切换，但未能保存偏好")

func _placement_menu() -> void:
	var menu := GameMenu.open(self, LocaleText.text("落子方式"), LocaleText.text("切换不重开棋局，分别记住五子棋和翻转棋的选择。"), new_round, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	for require_confirmation in [false, true]:
		var title := LocaleText.text("确认落子 · 预览后再点确认") if require_confirmation else LocaleText.text("点击落子 · 轻点直接下")
		if confirm_moves == require_confirmation:
			title = LocaleText.text("当前 · ") + title
		col.add_child(ArcadeUI.button(title, func():
			_set_placement_mode(require_confirmation)
			menu.close()
		))

func _set_character(side: int, id: int) -> void:
	if side < 0 or side > 1 or id < -1 or id >= MonsterCatalog.NAMES.size(): return
	character_ids[side] = id
	board.character_textures[side] = MonsterCatalog.portrait(id) if id >= 0 else null
	board.cancel_gesture()
	board.queue_redraw()
	var config := ConfigFile.new()
	config.load(settings_path)
	config.set_value(game_id, "character_%d" % side, id)
	if config.save(settings_path) != OK:
		status_label.text = LocaleText.text("棋子已更换，但未能保存偏好")

func _character_menu() -> void:
	var menu := GameMenu.open(self, LocaleText.text("自选角色棋子"), LocaleText.text("双方各选一位伙伴，黑白底座区分阵营。换棋子不重开对局。"), new_round, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	for index in range(col.get_child_count() - 1, 2, -1):
		col.get_child(index).free()
	for side in range(2):
		var id := character_ids[side]
		var label: String = (LocaleText.text("黑棋 · ") if side == 0 else LocaleText.text("白棋 · ")) + (LocaleText.text(MonsterCatalog.NAMES[id]) if id >= 0 else LocaleText.text("经典棋子"))
		var button := ArcadeUI.button(label, func():
			menu.close()
			CharacterPicker.choose(self, LocaleText.text("黑棋伙伴") if side == 0 else LocaleText.text("白棋伙伴"), character_ids[side], func(chosen: int): _set_character(side, chosen))
		)
		if id >= 0:
			button.icon = MonsterCatalog.portrait(id)
			button.expand_icon = true
			button.add_theme_constant_override("icon_max_width", 36)
		col.add_child(button)

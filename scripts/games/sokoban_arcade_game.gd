class_name SokobanArcadeGame
extends ClassicGame

const WarehouseBoard = preload("res://scripts/ui/sokoban_arcade_board.gd")
var save_path := ""
var journal := ConfigFile.new()
var route := ""
var motion := 0.0
var old_player := 0
var old_boxes: Array[int] = []
var facing := Vector2i.DOWN
var hint_direction := Vector2i.ZERO
var hint_job: Dictionary = {}
var hint_serial := -1
var hint_moves := -1
var hint_worker: ClassicSokobanRules
var completion_recorded := false
var next_button: Button
var undo_button: Button
var hint_button: Button
var orientation_paused := false
var orientation_label: Label

func _ready() -> void:
	game_id = "sokoban"
	if save_path.is_empty(): save_path = ArcadeProgress.storage_path.get_basename() + "_sokoban_v2.cfg"
	journal.load(save_path)
	level = clampi(int(journal.get_value("session", "level", 1)), 1, ClassicSokobanRules.MAPS.size())
	var saved_route: String = journal.get_value("session", "route", "")
	super._ready()
	instructions = "把每个木箱推入金色泊位，所有箱子亮起绿灯即可完成。箱子只能推、不能拉，一次只能推一个。\n\n滑动棋盘、点相邻格、方向按钮或方向键移动。撤销不限次数；提示只标出下一步，不代替你操作。红色角标表示已确认的死锁，撤销即可挽回。\n\n12 个固定关卡由浅入深。后四关加入绕柱路线和四箱调度。每关记录最少推箱次数；同次数时比较步数。Z 撤销，H 提示。"
	for digit in saved_route:
		if digit not in "0123" or not rules.move(ClassicSokobanRules.DIRS[int(digit)]): break
		route += digit
	old_player = rules.player
	old_boxes.assign(rules.boxes)
	_save()
	_refresh()
	center.draw.connect(func(): center.draw_style_box(ArcadeUI.style(Color("182f36"), 22), Rect2(Vector2.ZERO, center.size)))
	center.resized.connect(_fit_board.call_deferred)
	orientation_label = ArcadeUI.label("请转回竖屏 · 对局已暂停", 22, Color.WHITE)
	orientation_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	orientation_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	orientation_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	orientation_label.mouse_filter = Control.MOUSE_FILTER_STOP
	orientation_label.add_theme_stylebox_override("normal", ArcadeUI.style(Color("182f36"), 0))
	add_child(orientation_label)
	_layout()

func make_board() -> BoardCanvas:
	var result := WarehouseBoard.new()
	result.game = self
	result.swiped.connect(_direction)
	result.tapped.connect(_tap)
	return result

func configure_controls() -> void:
	controls.columns = 4
	undo_button = add_action("撤销", _undo)
	add_action("↑", _direction.bind(Vector2i.UP), true)
	hint_button = add_action("提示", _hint)
	add_action("重玩", new_round)
	add_action("←", _direction.bind(Vector2i.LEFT), true)
	add_action("↓", _direction.bind(Vector2i.DOWN), true)
	add_action("→", _direction.bind(Vector2i.RIGHT), true)
	next_button = add_action("关卡", _level_menu)
	for button in controls.get_children():
		button.custom_minimum_size = Vector2(44, 48)
		button.add_theme_font_size_override("font_size", 16)
		for state in ["normal", "hover", "pressed", "disabled", "focus"]:
			var style := button.get_theme_stylebox(state).duplicate() as StyleBox
			style.content_margin_left = 4
			style.content_margin_right = 4
			style.content_margin_top = 4
			style.content_margin_bottom = 4
			button.add_theme_stylebox_override(state, style)

func new_round() -> void:
	super.new_round()
	route = ""
	motion = 0
	hint_direction = Vector2i.ZERO
	hint_job = {}
	completion_recorded = false
	old_player = rules.player
	old_boxes.assign(rules.boxes)
	if is_instance_valid(board): board.cancel_gesture()
	_refresh()
	# The restored session is read before super._ready() calls this method.
	_save()

func _layout() -> void:
	# Keep a two-row, 44pt+ dock even on small phones.
	super._layout()
	controls.columns = 4
	status_label.show()
	status_label.add_theme_font_size_override("font_size", 14)
	score_label.add_theme_font_size_override("font_size", 17)
	orientation_paused = size.x > size.y
	if is_instance_valid(orientation_label): orientation_label.visible = orientation_paused
	_fit_board.call_deferred()

func _fit_board() -> void:
	if not is_instance_valid(board): return
	var margins := page.get_parent() as MarginContainer
	var available := size.y - margins.get_theme_constant("margin_top") - margins.get_theme_constant("margin_bottom")
	for child in page.get_children():
		if child is Control and child.visible and child != body: available -= child.size.y + 8
	if body.vertical: available -= side.get_combined_minimum_size().y + 8
	var width_available := size.x - 20.0 - (0.0 if body.vertical else side.get_combined_minimum_size().x + body.get_theme_constant("separation"))
	board.custom_minimum_size = Vector2(maxf(180, width_available), maxf(180, available - 8))

func _direction(direction: Vector2i) -> void:
	if orientation_paused or get_tree().paused or motion > 0 or rules.won: return
	old_player = rules.player
	old_boxes.assign(rules.boxes)
	facing = direction
	if rules.move(direction):
		route += str(ClassicSokobanRules.DIRS.find(direction))
		motion = 0.16 if old_boxes != rules.boxes else 0.12
		hint_direction = Vector2i.ZERO
		hint_job = {}
		sound("flip", 0.8 if old_boxes != rules.boxes else 1.1)
		feedback = "此处箱子无法送达，请撤销。" if rules.deadlocked() else ""
		_save()
	_refresh()

func _tap(point: Vector2) -> void:
	var cell: int = board.index_at(point)
	if cell < 0: return
	var d := Vector2i(cell % rules.width - rules.player % rules.width, cell / rules.width - rules.player / rules.width)
	if absi(d.x) + absi(d.y) == 1: _direction(d)

func _undo() -> void:
	if orientation_paused or get_tree().paused: return
	if rules.undo():
		route = route.left(-1)
		motion = 0
		round_over = false
		hint_direction = Vector2i.ZERO
		hint_job = {}
		feedback = "已撤销一步。"
		_save()
		_refresh()

func _hint() -> void:
	if rules.won or orientation_paused or not hint_job.is_empty(): return
	hint_worker = ClassicSokobanRules.new()
	hint_worker.start(level)
	hint_worker.player = rules.player
	hint_worker.boxes.assign(rules.boxes)
	hint_serial = round_serial
	hint_moves = rules.moves
	hint_job = hint_worker.begin_solve()
	feedback = "正在规划路线…"
	_refresh()

func _process(delta: float) -> void:
	if not is_instance_valid(board) or orientation_paused: return
	if not hint_job.is_empty():
		var result: Dictionary = hint_worker.step_solve(hint_job)
		if result.status == "searching":
			_animate(delta)
			return
		hint_job = {}
		if hint_serial == round_serial and hint_moves == rules.moves and hint_worker.boxes == rules.boxes and hint_worker.player == rules.player:
			if result.status == "solved" and not result.path.is_empty():
				hint_direction = ClassicSokobanRules.DIRS[int(result.path[0])]
				feedback = "沿金色箭头走一步，再想想下一步。"
			elif result.status == "impossible": feedback = "当前局面无解，撤销后再试。"
			else: feedback = "搜索尚未完成；可先撤销最近的推箱。"
		_refresh()
	_animate(delta)

func _animate(delta: float) -> void:
	if motion > 0:
		motion = maxf(0, motion - delta)
		board.queue_redraw()
		if motion == 0 and rules.won: _complete()

func _complete() -> void:
	round_over = true
	if not completion_recorded:
		completion_recorded = true
		var section := "level_%d" % level
		var best: int = journal.get_value(section, "pushes", 9999)
		var best_moves: int = journal.get_value(section, "moves", 9999)
		if rules.pushes < best or (rules.pushes == best and rules.moves < best_moves):
			journal.set_value(section, "pushes", rules.pushes)
			journal.set_value(section, "moves", rules.moves)
		profile.record(game_id, maxi(10, 1000 - rules.pushes * 10 - rules.moves), true, 0, rules.moves)
		sound("win")
		_save()
	_refresh()

func _refresh(_redraw: bool = true) -> void:
	if not is_instance_valid(score_label): return
	var occupied := 0
	for box in rules.boxes:
		if box in rules.goals: occupied += 1
	score_label.text = "%02d  %s   ·   %d / %d" % [level, ClassicSokobanRules.TITLES[level - 1], occupied, rules.goals.size()]
	status_label.text = "%d 步 · %d 推   %s" % [rules.moves, rules.pushes, "全部送达！" if rules.won else feedback]
	if feedback.is_empty() and not rules.won: status_label.text = "%d 步 · %d 推   %s" % [rules.moves, rules.pushes, ClassicSokobanRules.LESSONS[level - 1]]
	undo_button.disabled = rules.history.is_empty()
	hint_button.disabled = rules.won or not hint_job.is_empty()
	next_button.text = "下一关" if rules.won and level < ClassicSokobanRules.MAPS.size() else "关卡"
	board.queue_redraw()

func _level_menu() -> void:
	if rules.won and level < ClassicSokobanRules.MAPS.size():
		level += 1
		new_round()
		return
	var menu := GameMenu.open(self, "配送手册 · 12 关", "前八关练习站位与顺序；后四关挑战绕柱和多箱调度。", new_round, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	for chosen in range(1, ClassicSokobanRules.MAPS.size() + 1):
		var record: int = journal.get_value("level_%d" % chosen, "pushes", 0)
		col.add_child(ArcadeUI.button("%02d  %s%s" % [chosen, ClassicSokobanRules.TITLES[chosen - 1], " · %d 推 ✓" % record if record else ""], func():
			menu.close()
			level = chosen
			new_round()
		))

func _save() -> void:
	journal.set_value("session", "level", level)
	journal.set_value("session", "route", route)
	var temp := save_path + ".tmp"
	if journal.save(temp) == OK:
		DirAccess.rename_absolute(ProjectSettings.globalize_path(temp), ProjectSettings.globalize_path(save_path))

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_Z: _undo()
		elif event.keycode == KEY_H: _hint()
		else: super._unhandled_key_input(event)

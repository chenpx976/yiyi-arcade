class_name BreakoutArcadeGame
extends ArcadeGame

var rules := preload("res://scripts/rules/classic_breakout_rules.gd").new()
var level := 1
var start_button: Button

var effects: Array[Dictionary] = []
var trail: Array[Vector2] = []
var banner := "拖动球拍 · 点发球"
var banner_time := 2.0
var held_direction := 0.0
var end_clock := 0.0

func _ready() -> void:
	game_id = "breakout"
	game_title = "打砖块"
	super._ready()
	instructions = "左右拖动球场控制球拍；击球靠近两端时反弹更斜，中心更直。点发球或轻点球场发球。方向键或长按左右也可控制。\n\n装甲砖需击中两次；带星芒的爆破砖会伤及相邻砖；钢墙不可消除，也不计入过关。连续击砖提高分数，回到球拍后连击重置。\n\n每破坏七块砖掉落一个道具：加宽14秒、慢球12秒、护盾挡一次失球。共八个独立布局，每局三球。右上角可暂停、重开或选关。"
	center.draw.connect(func(): center.draw_style_box(ArcadeUI.style(Color("101c31"), 18), Rect2(Vector2.ZERO, center.size)))
	center.resized.connect(_fit_board.call_deferred)

func make_board() -> BoardCanvas:
	var result := preload("res://scripts/ui/breakout_arcade_board.gd").new()
	result.game = self
	result.tapped.connect(_tap)
	result.dragged.connect(_drag)
	return result

func configure_controls() -> void:
	controls.columns = 3
	for direction in [-1, 1]:
		var button := add_action("◀" if direction < 0 else "▶", func(): pass)
		button.button_down.connect(func(): held_direction = direction)
		button.button_up.connect(func(): held_direction = 0)
		button.mouse_exited.connect(func(): held_direction = 0)
	start_button = add_action("发球", _start, true)
	controls.move_child(start_button, 1)
	add_menu_action("选择航道 · 8 关", _level_menu)

func new_round() -> void:
	effects.clear(); trail.clear(); held_direction = 0; end_clock = 0
	banner = "拖动球拍 · 点发球"; banner_time = 2
	super.new_round()
	rules.start(level)
	_refresh()

func _layout() -> void:
	super._layout()
	status_label.hide()
	_fit_board.call_deferred()
	held_direction = 0

func _start() -> void:
	if round_over: return
	if rules.flying:
		pause_game()
	else:
		banner_time = 0
		rules.launch()
		_collect_events()
	_refresh()

func _tap(point: Vector2) -> void:
	if round_over: return
	_drag(point)
	if not rules.flying: _start()

func _drag(point: Vector2) -> void:
	if not round_over: rules.aim(point.x * 400)

func pause_game() -> void:
	held_direction = 0
	super.pause_game()

func _physics_process(delta: float) -> void:
	if round_over: return
	if held_direction != 0: rules.aim(rules.target + held_direction * delta * 380)
	rules.step(delta)
	_collect_events()
	if rules.ended:
		end_clock += delta
		if end_clock >= 0.65: _check_end()

func _process(delta: float) -> void:
	if not is_instance_valid(board): return
	banner_time = maxf(0, banner_time - delta)
	for i in range(effects.size() - 1, -1, -1):
		effects[i].age += delta
		if effects[i].age > effects[i].life: effects.remove_at(i)
	if rules.flying:
		trail.push_front(rules.ball)
		if trail.size() > 12: trail.pop_back()
	else: trail.clear()
	_refresh()

func _collect_events() -> void:
	for event in rules.events:
		event.age = 0.0
		event.life = 0.65 if event.type in ["break", "blast", "lost"] else 0.32
		effects.append(event)
		match event.type:
			"break": sound("match", minf(1.5, 1 + rules.combo * 0.03))
			"paddle", "launch": sound("flip", 1.15)
			"lost":
				banner = "还有 %d 球 · 调整位置再发球" % rules.lives
				banner_time = 2.5
				sound("miss")
			"power":
				banner = ["加宽球拍 · 14 秒", "慢球 · 12 秒", "护盾就绪 · 抵挡一次"][event.kind]
				banner_time = 2
	rules.events.clear()

func _refresh(_redraw: bool = true) -> void:
	if not is_instance_valid(score_label): return
	score_label.text = "%02d  %s    %d 分" % [level, ClassicBreakoutRules.NAMES[level - 1], rules.score]
	score_label.add_theme_font_size_override("font_size", 16)
	start_button.text = "暂停" if rules.flying else "发球"
	start_button.disabled = round_over
	board.queue_redraw()

func _check_end() -> void:
	if not rules.ended or round_over: return
	finish("航道清空" if rules.won else "本次航行结束", "击碎 %d 块 · 得分 %d" % [rules.destroyed, rules.score], rules.score, rules.won)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is not InputEventKey: return
	if event.keycode in [KEY_LEFT, KEY_RIGHT]:
		held_direction = (-1 if event.keycode == KEY_LEFT else 1) if event.pressed else 0
	elif event.keycode == KEY_SPACE and event.pressed and not event.echo: _start()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_PAUSED]: held_direction = 0

func _fit_board() -> void:
	if not is_instance_valid(board): return
	var margins := page.get_parent() as MarginContainer
	var available := size.y - margins.get_theme_constant("margin_top") - margins.get_theme_constant("margin_bottom")
	var visible_count := 0
	for child in page.get_children():
		if child is Control and child.visible:
			visible_count += 1
			if child != body: available -= child.size.y
	available -= maxf(0, visible_count - 1) * page.get_theme_constant("separation")
	if body.vertical: available -= side.get_combined_minimum_size().y + body.get_theme_constant("separation")
	var width := size.x - 16 - (0.0 if body.vertical else side.get_combined_minimum_size().x + 12)
	board.custom_minimum_size = Vector2(minf(width, available * 0.95), maxf(220, available))

func _level_menu() -> void:
	var menu := GameMenu.open(self, "选择航道", "八种布局 · 每关三球", new_round, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	for chosen in range(1, 9):
		col.add_child(ArcadeUI.button("%02d · %s" % [chosen, ClassicBreakoutRules.NAMES[chosen - 1]], func():
			level = chosen
			menu.close()
			new_round()
		))

func show_finish(title: String, detail: String, serial: int) -> void:
	if serial != round_serial or not round_over or not is_inside_tree(): return
	var next: bool = rules.won and level < 8
	var menu := GameMenu.result(self, title, detail, func():
		if next: level += 1
		new_round()
	, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	col.get_child(3).text = "下一航道" if next else "重新挑战"

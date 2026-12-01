class_name BubbleArcadeGame
extends ClassicGame

const BubbleBoard = preload("res://scripts/ui/bubble_arcade_board.gd")
var phase := "aim"
var phase_clock := 0.0
var impact_color := 1
var seen_serial := 0
var last_message := "拖动瞄准 · 松手发射"
var swap_button: Button

func _ready() -> void:
	game_id = "bubble"
	super._ready()
	instructions = "拖动瞄准，松手发射；点按也可发射。虚线显示真实反弹路线，空心圈标记吸附位置。\n\n三个及以上同色相连消除，失去顶部连接的泡泡会掉落。金环是救援信标，消除或掉落都能救出。每关弹药有限；交换当前与下一颗不消耗弹药。\n\n前两关清空泡泡，之后交替挑战清空与救援。所有关卡可在更多菜单中选择。拖到发射器下方松手可取消。"
	center.resized.connect(_fit_board.call_deferred)
	side.resized.connect(_fit_board.call_deferred)
	center.draw.connect(func(): center.draw_style_box(ArcadeUI.style(Color("102a3d"), 22), Rect2(Vector2.ZERO, center.size)))
	_fit_board.call_deferred()

func make_board() -> BoardCanvas:
	var result := BubbleBoard.new()
	result.game = self
	result.tapped.connect(_tap)
	result.dragged.connect(_drag)
	result.released.connect(_release)
	return result

func configure_controls() -> void:
	controls.columns = 1
	swap_button = add_action("交换当前 / 下一颗", _swap, true)
	add_menu_action("潮汐航线 · 选择关卡", _level_menu)

func new_round() -> void:
	phase = "aim"
	phase_clock = 0
	seen_serial = 0
	last_message = "拖动瞄准 · 松手发射"
	if rules != null: rules.campaign = true
	super.new_round()
	if is_instance_valid(board): board.cancel_gesture()
	_refresh()

func _layout() -> void:
	super._layout()
	if is_instance_valid(status_label): status_label.hide()
	_fit_board.call_deferred()

func _fit_board() -> void:
	super._fit_board()
	if is_instance_valid(board):
		board.custom_minimum_size.x = minf(board.custom_minimum_size.x, board.custom_minimum_size.y * 400.0 / 480.0)

func _tap(point: Vector2) -> void:
	_fire(board.to_world(point * board.size))

func _drag(point: Vector2) -> void:
	aim_point = board.to_world(point * board.size)
	board.queue_redraw()

func _release(point: Vector2) -> void:
	if board.moving: _fire(board.to_world(point * board.size))

func _fire(point: Vector2) -> void:
	if round_over or phase != "aim" or get_tree().paused or point.y > rules.launch.y - 33: return
	aim_point = point
	impact_color = rules.current
	if rules.shoot(point):
		phase = "flight"
		sound("flip", 0.9)
	_refresh()

func _swap() -> void:
	if round_over or phase != "aim" or get_tree().paused: return
	super._swap()
	sound("flip", 1.15)

func _process(delta: float) -> void:
	if not is_instance_valid(board) or round_over or phase == "aim": return
	var dt := minf(delta, 0.05)
	match phase:
		"flight":
			rules.step(dt)
			if not rules.flying:
				phase = "snap"
				phase_clock = 0
		"snap", "pop", "fall":
			phase_clock += dt
			var duration := 0.14 if phase == "snap" else (0.28 if phase == "pop" else 0.56)
			if phase_clock >= duration:
				phase_clock = 0
				if phase == "snap" and not rules.last_pop.is_empty():
					phase = "pop"
					sound("match", 1.0 + minf(0.4, rules.last_pop.size() * 0.025))
				elif phase == "pop" and not rules.last_drop.is_empty():
					phase = "fall"
					last_message = "连锁掉落 %d 颗！" % rules.last_drop.size()
				else:
					phase = "aim"
					if rules.last_drop.is_empty(): last_message = "漂亮！继续寻找连接点" if not rules.last_pop.is_empty() else "试试交换颜色或借墙反弹"
					_check_end()
	_refresh()

func _refresh(_redraw: bool = true) -> void:
	if not is_instance_valid(score_label): return
	var objective := "清空 %d 颗" % (rules.cells.size() - rules.cells.count(0))
	if rules.target_total > 0: objective = "信标 %d / %d" % [rules.rescued, rules.target_total]
	score_label.text = "%02d  %s\n%s  ·  剩余 %d 发" % [level, rules.LEVELS[level - 1][0], objective, rules.shots_left]
	score_label.add_theme_font_size_override("font_size", 16)
	status_label.text = ""
	if is_instance_valid(swap_button): swap_button.disabled = phase != "aim" or round_over
	board.queue_redraw()

func _check_end() -> void:
	if round_over or phase != "aim" or not rules.ended: return
	var stars := 1 + int(rules.shots_left >= 2) + int(rules.shots_left >= 4)
	finish("航线完成 · " + "★".repeat(stars) if rules.won else ("弹药用尽，再试一次" if rules.shots_left <= 0 else "触及警戒线，再试一次"), "%s\n用了 %d 发 · %d 分\n%s" % [rules.LEVELS[level - 1][0], rules.shots_used, rules.score, "下一站有新的连接结构。" if rules.won else "先观察同色连接点，切断桥梁能省下很多弹药。"], rules.score, rules.won)

func _level_menu() -> void:
	var menu := GameMenu.open(self, "潮汐航线", "八个手工布局。清空与信标救援交替；切换后重新开局。", new_round, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	for chosen in range(1, 9):
		col.add_child(ArcadeUI.button("%02d  %s" % [chosen, rules.LEVELS[chosen - 1][0]], func():
			level = chosen
			menu.close()
			new_round()
		))

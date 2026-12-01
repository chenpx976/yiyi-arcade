class_name BubbleArcadeGame
extends ClassicGame

const CharacterStyle = preload("res://scripts/ui/game_character_style.gd")
const BubbleBoard = preload("res://scripts/ui/bubble_arcade_board.gd")
const Store = preload("res://scripts/core/bubble_campaign_store.gd")
var journey: RefCounted
var booting := true
var route_button: Button
var lesson: Label
var phase := "aim"
var phase_clock := 0.0
var impact_color := 1
var seen_serial := 0
var last_message := "拖动瞄准 · 松手发射"
var swap_button: Button

func _ready() -> void:
	game_id = "bubble"
	journey = Store.new()
	super._ready()
	booting = false
	if journey.restore(rules):
		level = rules.level
		last_message = "已恢复 · 继续这次航行"
		if rules.ended:
			round_over = true
			show_finish.call_deferred("", "", round_serial)
	else: journey.snapshot(rules)
	_refresh()
	instructions = "拖动瞄准，松手发射；点按也可发射。虚线显示真实反弹路线，空心圈标记吸附位置。\n\n同色泡泡对应同一种伙伴，三个及以上同色相连消除，失去顶部连接的泡泡会掉落。金环是救援信标，消除或掉落都能救出。每关弹药有限；交换当前与下一颗不消耗弹药。\n\n前两关清空泡泡，之后交替挑战清空与救援。所有关卡可在更多菜单中选择。拖到发射器下方松手可取消。"
	center.resized.connect(_fit_board.call_deferred)
	side.resized.connect(_fit_board.call_deferred)
	center.draw.connect(_draw_route_frame)
	board.item_rect_changed.connect(center.queue_redraw)
	_fit_board.call_deferred()

func make_board() -> BoardCanvas:
	var result := BubbleBoard.new()
	result.game = self
	result.tapped.connect(_tap)
	result.dragged.connect(_drag)
	result.released.connect(_release)
	return result

func configure_controls() -> void:
	CharacterStyle.install_theme(self, func(enabled: bool): board.character_theme = enabled)
	controls.columns = 2
	lesson = ArcadeUI.wrapped("", 14)
	page.add_child(lesson)
	page.move_child(lesson, 2)
	route_button = add_action("航线", _level_menu)
	swap_button = add_action("交换弹药", _swap, true)
	add_menu_action("潮汐航线 · 选择关卡", _level_menu)
	add_menu_action("观察一个同色连接点", _preview_connection)

func new_round() -> void:
	phase = "aim"
	phase_clock = 0
	seen_serial = 0
	last_message = "拖动瞄准 · 松手发射"
	if rules != null: rules.campaign = true
	super.new_round()
	if is_instance_valid(board): board.cancel_gesture()
	if level == 1: _preview_connection()
	if not booting: journey.snapshot(rules)
	_refresh()

func _layout() -> void:
	super._layout()
	if is_instance_valid(status_label): status_label.hide()
	controls.columns = 2
	_fit_board.call_deferred()

func _fit_board() -> void:
	if not is_instance_valid(board): return
	var margins := page.get_parent() as MarginContainer
	var available := size.y - margins.get_theme_constant("margin_top") - margins.get_theme_constant("margin_bottom")
	var visible_children := 0
	for child in page.get_children():
		if child is Control and child.visible:
			visible_children += 1
			if child != body: available -= child.size.y
	available -= maxi(0, visible_children - 1) * page.get_theme_constant("separation")
	if body.vertical: available -= side.get_combined_minimum_size().y + body.get_theme_constant("separation")
	var width := size.x - margins.get_theme_constant("margin_left") - margins.get_theme_constant("margin_right")
	if not body.vertical: width -= side.get_combined_minimum_size().x + body.get_theme_constant("separation")
	width = maxf(1, minf(width, available / 1.2))
	var fitted := Vector2(width, width * 1.2)
	if not board.custom_minimum_size.is_equal_approx(fitted): board.custom_minimum_size = fitted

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
	journey.snapshot(rules)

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
					journey.snapshot(rules)
	_refresh()

func _refresh(_redraw: bool = true) -> void:
	if not is_instance_valid(score_label): return
	var objective := "清空 %d 颗" % (rules.cells.size() - rules.cells.count(0))
	if rules.target_total > 0: objective = "信标 %d / %d" % [rules.rescued, rules.target_total]
	score_label.text = "%02d  %s\n%s  ·  剩余 %d 发" % [level, rules.LEVELS[level - 1][0], objective, rules.shots_left]
	score_label.add_theme_font_size_override("font_size", 16)
	status_label.text = ""
	if is_instance_valid(lesson): lesson.text = rules.LEVELS[level - 1][1] + (" · 三颗相连就消除" if level == 1 else "")
	if is_instance_valid(route_button): route_button.text = "航线  ★ %d/24" % journey.total()
	if is_instance_valid(swap_button): swap_button.disabled = phase != "aim" or round_over
	board.queue_redraw()
	center.queue_redraw()

func _check_end() -> void:
	if round_over or phase != "aim" or not rules.ended: return
	var stars := 1 + int(rules.shots_left >= 2) + int(rules.shots_left >= 4)
	if rules.won: journey.record(level, stars, rules.shots_used)
	journey.snapshot(rules)
	finish("航线完成" if rules.won else "再调整一次航向", "", rules.score, rules.won)

func show_finish(_title: String, _detail: String, serial: int) -> void:
	if not is_inside_tree() or serial != round_serial or not round_over: return
	var stars := 1 + int(rules.shots_left >= 2) + int(rules.shots_left >= 4)
	var danger := false
	for index in range(72, 88): danger = danger or rules.cells[index] > 0
	var title := "★".repeat(stars) + "☆".repeat(3 - stars) if rules.won else "弹药用尽" if rules.shots_left == 0 else "触及警戒线" if danger else "发射通道已堵住"
	var detail: String = rules.LEVELS[level - 1][0] + "\n"
	if rules.won:
		detail += "用了 %d 发 · 最少 %d 发\n收集 %d / 24 颗航线星\n" % [rules.shots_used, journey.data.records.get(str(level), {}).get("shots", rules.shots_used), journey.total()]
		detail += "保留 4 发获三星，保留 2 发获二星。"
	else:
		detail += ("还差 %d 颗信标。" % rules.targets.size() if rules.target_total > 0 else "还剩 %d 颗泡泡。" % (88 - rules.cells.count(0)))
		detail += "\n先交换到连接点的颜色，再沿虚线瞄准。消除上方支点，可让整串掉落。"
	var menu := GameMenu.result(self, title, detail, new_round, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	col.get_child(0).add_theme_font_size_override("font_size", 30 if rules.won else 24)
	col.get_child(0).add_theme_color_override("font_color", Color("a87925") if rules.won else ArcadeUI.GREEN)
	col.get_child(3).text = "再试本关 · 挑战更少发" if rules.won else "重试本关"
	col.get_child(4).text = "返回游廊"
	if rules.won:
		var next := ArcadeUI.button("下一站 →" if level < 8 else "终站完成 · 查看记录", func():
			menu.close()
			if level < 8:
				level += 1
				new_round()
			else: _level_menu()
		, true)
		col.add_child(next)
		col.move_child(next, 2)

func _level_menu() -> void:
	var menu := GameMenu.open(self, "潮汐航线 · ★ %d/24" % journey.total(), "同色连接 → 切断支点 → 信标救援 → 侧墙反弹。\n每关保留 4 发获三星，2 发获二星；重试不会降低记录。切换关卡会替换当前续局。", new_round, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	col.get_child(0).text = "潮汐航线 · ★ %d/24" % journey.total()
	if round_over:
		col.get_child(2).text = "返回结果"
		col.get_child(2).pressed.connect(func(): show_finish.call_deferred("", "", round_serial))
	for chosen in range(1, 9):
		var stars: int = journey.stars(chosen)
		var record: Dictionary = journey.data.records.get(str(chosen), {})
		col.add_child(ArcadeUI.button("%02d %s\n%s%s" % [chosen, rules.LEVELS[chosen - 1][0], "★".repeat(stars) + "☆".repeat(3 - stars), " · %d发" % record.shots if not record.is_empty() else ""], func():
			level = chosen
			menu.close()
			new_round()
		))

# Suggest a reachable match using the same trace used by the actual projectile.
# This only aims; the player still decides whether and when to shoot.
func _preview_connection() -> void:
	if phase != "aim" or round_over: return
	var best := 0.0
	for degrees in range(-75, 76, 2):
		var target: Vector2 = rules.launch + Vector2(sin(deg_to_rad(degrees)), -cos(deg_to_rad(degrees))) * 170
		var route: Dictionary = rules.trace(target)
		if route.slot < 0: continue
		var simulation := ClassicBubbleRules.new()
		simulation.start(level)
		simulation.cells.assign(rules.cells)
		simulation.targets.assign(rules.targets)
		simulation.current = rules.current
		simulation.place(route.slot)
		var value: float = simulation.last_pop.size() + simulation.last_drop.size() * 2 - route.banks * 0.1
		if value > best:
			best = value
			aim_point = target
	last_message = "沿虚线试一发 · 同色连接会掉落" if best > 0 else "试试交换弹药，再找连接点"
	board.queue_redraw()

func _draw_route_frame() -> void:
	if board.position.y < 70: return
	var font: Font = board.font
	var caption := "潮汐航线  ·  %02d / 08" % level
	var width := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	center.draw_string(font, Vector2((center.size.x - width) * 0.5, board.position.y * 0.5), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ArcadeUI.GREEN)
	var y := board.position.y + board.size.y + (center.size.y - board.position.y - board.size.y) * 0.5
	var start := (center.size.x - 280) * 0.5
	for id in range(1, 9):
		var x := start + (id - 1) * 40
		center.draw_circle(Vector2(x, y), 12, Color("b9d7c2") if journey.stars(id) > 0 else Color("dce5d6"))
		center.draw_string(font, Vector2(x - 4, y + 5), str(id), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ArcadeUI.GREEN)
		if id == level: center.draw_arc(Vector2(x, y), 16, 0, TAU, 32, ArcadeUI.GREEN, 2, true)

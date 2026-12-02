class_name BubbleArcadeGame
extends ClassicGame

const CharacterStyle = preload("res://scripts/ui/game_character_style.gd")
const BubbleBoard = preload("res://scripts/ui/bubble_arcade_board.gd")
const Store = preload("res://scripts/core/bubble_campaign_store.gd")
var journey: RefCounted
var booting := true
var immersive_ready := false
var sea_clock := 0.0
var route_button: Button
var lesson: Label
var phase := "aim"
var phase_clock := 0.0
var impact_color := 1
var seen_serial := 0
var last_message := LocaleText.text("拖动瞄准 · 松手发射")
var swap_button: Button

func _ready() -> void:
	game_id = "bubble"
	journey = Store.new()
	super._ready()
	booting = false
	if journey.restore(rules):
		set_meta("native_restored", true)
		if rules.flying: phase = "flight"
		level = rules.level
		last_message = LocaleText.text("已恢复 · 继续这次航行")
		if rules.ended:
			round_over = true
			show_finish.call_deferred("", "", round_serial)
	elif not get_meta("session_entry_pending", false): journey.snapshot(rules)
	_refresh()
	instructions = LocaleText.text("拖动瞄准，松手发射；点按也可发射。虚线显示真实反弹路线，空心圈标记吸附位置。\n\n同色泡泡对应同一种伙伴，三个及以上同色相连消除，失去顶部连接的泡泡会掉落。金环是救援信标，消除或掉落都能救出。每关弹药有限；交换当前与下一颗不消耗弹药。\n\n前两关清空泡泡，之后交替挑战清空与救援。所有关卡可在更多菜单中选择。拖到发射器下方松手可取消。")
	center.resized.connect(_fit_board.call_deferred)
	side.resized.connect(_fit_board.call_deferred)
	_install_scene()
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
	route_button = add_action(LocaleText.text("航线"), _level_menu)
	swap_button = add_action(LocaleText.text("交换弹药"), _swap, true)
	add_menu_action(LocaleText.text("潮汐航线 · 选择关卡"), _level_menu)
	add_menu_action(LocaleText.text("观察一个同色连接点"), _preview_connection)

func new_round() -> void:
	phase = "aim"
	phase_clock = 0
	seen_serial = 0
	last_message = LocaleText.text("拖动瞄准 · 松手发射")
	if rules != null: rules.campaign = true
	super.new_round()
	if is_instance_valid(board): board.cancel_gesture()
	if level == 1: _preview_connection()
	if not booting: journey.snapshot(rules)
	_refresh()

func _install_scene() -> void:
	# Keep shared navigation and menu interfaces; the play surface is one scene.
	board.reparent(self)
	controls.reparent(self)
	score_label.reparent(self)
	get_node("PageScroll").hide()
	route_button.hide()
	for child in controls.get_children():
		if child != swap_button: child.hide()
	controls.columns = 1
	swap_button.text = ""
	swap_button.accessibility_name = LocaleText.text("交换当前与下一颗泡泡")
	swap_button.custom_minimum_size = Vector2(60, 60)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.5, 0.95, 0.85, 0.1) if state in ["hover", "pressed", "focus"] else Color.TRANSPARENT
		style.set_corner_radius_all(30)
		swap_button.add_theme_stylebox_override(state, style)
	var nav := get_node("NavigationSurface") as PanelContainer
	var style := nav.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	style.bg_color = Color.TRANSPARENT
	style.border_width_bottom = 0
	nav.add_theme_stylebox_override("panel", style)
	get_node("NavigationSurface/NavigationBar/NavigationTitle").add_theme_color_override("font_color", Color("d4e7dd"))
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_label.add_theme_color_override("font_color", Color("e5f3e8"))
	score_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	child_entered_tree.connect(func(child: Node):
		if child is GameMenu: _skin_menu.call_deferred(child)
	)
	immersive_ready = true
	_fit_board()

func _layout() -> void:
	if not immersive_ready:
		super._layout()
		return
	board.cancel_gesture()
	_fit_board.call_deferred()

func _fit_board() -> void:
	if not immersive_ready or not is_instance_valid(board): return
	var width := maxf(1, minf(size.x - 24, (size.y - 132) / 1.2))
	var fitted := Vector2(width, width * 1.2)
	board.custom_minimum_size = Vector2.ZERO
	board.size = fitted
	board.position = Vector2((size.x - width) * 0.5, 108 + maxf(0, size.y - 132 - fitted.y) * 0.52)
	score_label.position = Vector2(12, board.position.y - 52)
	score_label.size = Vector2(size.x - 24, 44)
	controls.size = Vector2(60, 60)
	controls.position = board.position + board.offset() + Vector2(310, 441) * board.factor() - Vector2(30, 30)
	queue_redraw()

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
	if round_over or phase != "aim" or get_tree().paused or board.touch_id != -1: return
	super._swap()
	sound("flip", 1.15)
	journey.snapshot(rules)

func _process(delta: float) -> void:
	sea_clock += minf(delta, 0.05)
	queue_redraw()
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
					last_message = LocaleText.text("连锁掉落 %d 颗！") % rules.last_drop.size()
				else:
					phase = "aim"
					if rules.last_drop.is_empty(): last_message = LocaleText.text("漂亮！继续寻找连接点") if not rules.last_pop.is_empty() else LocaleText.text("试试交换颜色或借墙反弹")
					_check_end()
					journey.snapshot(rules)
	_refresh()

func _refresh(_redraw: bool = true) -> void:
	if not is_instance_valid(score_label): return
	var objective := LocaleText.text("清空 %d 颗") % (rules.cells.size() - rules.cells.count(0))
	if rules.target_total > 0: objective = LocaleText.text("信标 %d / %d") % [rules.rescued, rules.target_total]
	score_label.text = "%s  ·  %02d\n%s" % [LocaleText.text(rules.LEVELS[level - 1][0]).split(" · ")[0], level, objective]
	score_label.add_theme_font_size_override("font_size", 16)
	status_label.text = ""
	if is_instance_valid(lesson): lesson.text = LocaleText.text(rules.LEVELS[level - 1][1]) + (LocaleText.text(" · 三颗相连就消除") if level == 1 else "")
	if is_instance_valid(route_button): route_button.text = LocaleText.text("航线  ★ %d/24") % journey.total()
	if is_instance_valid(swap_button): swap_button.disabled = phase != "aim" or round_over
	board.queue_redraw()
	center.queue_redraw()

func _check_end() -> void:
	if round_over or phase != "aim" or not rules.ended: return
	var stars := 1 + int(rules.shots_left >= 2) + int(rules.shots_left >= 4)
	if rules.won: journey.record(level, stars, rules.shots_used)
	journey.snapshot(rules)
	finish(LocaleText.text("航线完成") if rules.won else LocaleText.text("再调整一次航向"), "", rules.score, rules.won)

func show_finish(_title: String, _detail: String, serial: int) -> void:
	if get_meta("session_entry_pending", false): return
	if not is_inside_tree() or serial != round_serial or not round_over: return
	var stars := 1 + int(rules.shots_left >= 2) + int(rules.shots_left >= 4)
	var danger := false
	for index in range(72, 88): danger = danger or rules.cells[index] > 0
	var title := "★".repeat(stars) + "☆".repeat(3 - stars) if rules.won else LocaleText.text("弹药用尽") if rules.shots_left == 0 else LocaleText.text("触及警戒线") if danger else LocaleText.text("发射通道已堵住")
	var detail: String = LocaleText.text(rules.LEVELS[level - 1][0]) + "\n"
	if rules.won:
		detail += LocaleText.text("用了 %d 发 · 最少 %d 发\n收集 %d / 24 颗航线星\n") % [rules.shots_used, journey.data.records.get(str(level), {}).get("shots", rules.shots_used), journey.total()]
		detail += LocaleText.text("保留 4 发获三星，保留 2 发获二星。")
	else:
		detail += (LocaleText.text("还差 %d 颗信标。") % rules.targets.size() if rules.target_total > 0 else LocaleText.text("还剩 %d 颗泡泡。") % (88 - rules.cells.count(0)))
		detail += LocaleText.text("\n先交换到连接点的颜色，再沿虚线瞄准。消除上方支点，可让整串掉落。")
	var menu := GameMenu.result(self, title, detail, new_round, back_requested.emit)
	_skin_menu.call_deferred(menu)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	col.get_child(0).add_theme_font_size_override("font_size", 30 if rules.won else 24)
	col.get_child(0).add_theme_color_override("font_color", Color("a87925") if rules.won else ArcadeUI.GREEN)
	col.get_child(3).text = LocaleText.text("再试本关 · 挑战更少发") if rules.won else LocaleText.text("重试本关")
	col.get_child(4).text = LocaleText.text("返回游廊")
	if rules.won:
		var next := ArcadeUI.button(LocaleText.text("下一站 →") if level < 8 else LocaleText.text("终站完成 · 查看记录"), func():
			menu.close()
			if level < 8:
				level += 1
				new_round()
			else: _level_menu()
		, true)
		col.add_child(next)
		col.move_child(next, 2)

func _level_menu() -> void:
	var menu := GameMenu.open(self, LocaleText.text("潮汐航线 · ★ %d/24") % journey.total(), LocaleText.text("同色连接 → 切断支点 → 信标救援 → 侧墙反弹。\n每关保留 4 发获三星，2 发获二星；重试不会降低记录。切换关卡会替换当前续局。"), new_round, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	_skin_menu.call_deferred(menu)
	col.get_child(0).text = LocaleText.text("潮汐航线 · ★ %d/24") % journey.total()
	if round_over:
		col.get_child(2).text = LocaleText.text("返回结果")
		col.get_child(2).pressed.connect(func(): show_finish.call_deferred("", "", round_serial))
	for chosen in range(1, 9):
		var stars: int = journey.stars(chosen)
		var record: Dictionary = journey.data.records.get(str(chosen), {})
		col.add_child(ArcadeUI.button("%02d %s\n%s%s" % [chosen, LocaleText.text(rules.LEVELS[chosen - 1][0]), "★".repeat(stars) + "☆".repeat(3 - stars), LocaleText.text(" · %d发") % record.shots if not record.is_empty() else ""], func():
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
	last_message = LocaleText.text("沿虚线试一发 · 同色连接会掉落") if best > 0 else LocaleText.text("试试交换弹药，再找连接点")
	board.queue_redraw()

func _draw() -> void:
	# Depth, light and sea plants continue behind the board rather than framing it.
	draw_rect(Rect2(Vector2(-128, -128), size + Vector2(256, 256)), Color("092b36"))
	var top := Color("092b36")
	var bottom := Color("164b50")
	for strip in range(48):
		var y := size.y * strip / 48.0
		draw_rect(Rect2(0, y, size.x, size.y / 48.0 + 1), top.lerp(bottom, strip / 47.0))
	for i in range(4):
		var x := size.x * (0.15 + i * 0.25)
		var sway := sin(sea_clock * 0.12 + i) * 12
		draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + 25, 0), Vector2(x + 150 + sway, size.y), Vector2(x - 90 + sway, size.y)]), Color(0.5, 0.9, 0.78, 0.025))
	for i in range(24):
		var x := fmod(i * 73.7 + 19, maxf(1, size.x))
		var y := fposmod(i * 91.3 - sea_clock * (3 + i % 3), maxf(1, size.y))
		draw_circle(Vector2(x, y), 1.0 + (i % 3) * 0.6, Color(0.65, 0.9, 0.8, 0.12), false, 1, true)
	for side_index in [0, 1]:
		var base_x := 0.0 if side_index == 0 else size.x
		var direction := 1.0 if side_index == 0 else -1.0
		for stalk in range(7):
			var points := PackedVector2Array()
			var height := 40 + fmod(stalk * 41.3, 100)
			for step in range(16):
				var t := step / 15.0
				points.append(Vector2(base_x + direction * (stalk * 12 + sin(t * 4 + sea_clock * 0.35 + stalk) * t * 9), size.y - t * height))
			draw_polyline(points, Color("103b43"), 6, true)

func pause_game() -> void:
	super.pause_game()
	for child in get_children():
		if child is GameMenu: _skin_menu.call_deferred(child)

func _skin_menu(menu: GameMenu) -> void:
	if not is_instance_valid(menu): return
	var panel := menu.get_child(1).get_child(0).get_child(0) as PanelContainer
	panel.add_theme_stylebox_override("panel", ArcadeUI.style(Color("133e47"), 24, Color("417375")))
	for node in menu.find_children("*", "Label", true, false):
		node.add_theme_color_override("font_color", Color("d4e8dc"))
	for node in menu.find_children("*", "Button", true, false):
		ArcadeUI.paint_button(node, Color("245963"), Color("e5f3e8"))
	var col := panel.get_child(0)
	col.get_child(0).add_theme_color_override("font_color", Color("eed49d"))
	if rules.won and round_over and col.get_child_count() > 2 and col.get_child(2) is Button:
		ArcadeUI.paint_button(col.get_child(2), Color("e7ce96"), Color("173f46"))

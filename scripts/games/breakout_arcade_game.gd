class_name BreakoutArcadeGame
extends ArcadeGame

var rules := preload("res://scripts/rules/classic_breakout_rules.gd").new()
var level := 1
var start_button: Button
var recall_button: Button
var journey: RefCounted
var resume_wait := false
var save_clock := 0.0
var loading := true

var effects: Array[Dictionary] = []
var trail: Array[Vector2] = []
var banner := LocaleText.text("拖动球拍 · 点发球")
var banner_time := 2.0
var held_direction := 0.0
var end_clock := 0.0

func _ready() -> void:
	game_id = "breakout"
	game_title = LocaleText.text("打砖块")
	journey = preload("res://scripts/core/breakout_campaign_store.gd").new()
	var saved: Dictionary = journey.saved_round().duplicate(true)
	super._ready()
	loading = false
	if not saved.is_empty() and rules.restore(saved):
		level = rules.level
		resume_wait = true
		banner = LocaleText.text("已恢复进度 · 点继续后球才会动")
		banner_time = 4
	_refresh()
	_save_round()
	instructions = LocaleText.text("左右拖动球场控制球拍；击球靠近两端时反弹更斜，中心更直。点发球或轻点球场发球。方向键或长按左右也可控制。\n\n装甲砖需击中两次；带星芒的爆破砖会伤及相邻砖；钢墙不可消除，也不计入过关。连续击砖提高分数，回到球拍后连击重置。\n\n每破坏七块砖掉落一个道具：加宽14秒、慢球12秒、护盾挡一次失球。共八个独立布局，每局三球。失球后慢球5秒；剩余不超过三砖且8秒未击中时，可免费收球瞄准一次。通关保留三球/两球/一球分别获得三星/二星/一星。自动保存进度，续玩需点继续。右上角可暂停、重开或选关。")
	center.draw.connect(func():
		if has_meta("scene_palette"): return
		center.draw_style_box(ArcadeUI.style(Color("101c31"), 18), Rect2(Vector2.ZERO, center.size)))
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
	start_button = add_action(LocaleText.text("发球"), _start, true)
	controls.move_child(start_button, 1)
	recall_button = add_action(LocaleText.text("收球瞄准"), _recall)
	recall_button.hide()
	recall_button.reparent(side)
	add_menu_action(LocaleText.text("选择航道 · 8 关"), _level_menu)

func new_round() -> void:
	resume_wait = false; save_clock = 0
	if is_instance_valid(board): board.cancel_gesture()
	effects.clear(); trail.clear(); held_direction = 0; end_clock = 0
	banner = LocaleText.text(ClassicBreakoutRules.LESSONS[level - 1]); banner_time = 5
	super.new_round()
	rules.start(level)
	_refresh()
	if not loading: _save_round()

func _layout() -> void:
	super._layout()
	status_label.hide()
	_fit_board.call_deferred()
	held_direction = 0

func _start() -> void:
	if round_over: return
	if resume_wait:
		resume_wait = false
		banner_time = 0
	elif rules.flying:
		pause_game()
	else:
		banner_time = 0
		rules.launch()
		_collect_events()
	_refresh()

func _tap(point: Vector2) -> void:
	if round_over or resume_wait: return
	_drag(point)
	if not rules.flying: _start()

func _drag(point: Vector2) -> void:
	if not round_over and not resume_wait: rules.aim(point.x * 400)

func pause_game() -> void:
	held_direction = 0
	_save_round()
	super.pause_game()

func _physics_process(delta: float) -> void:
	if round_over or resume_wait: return
	if held_direction != 0: rules.aim(rules.target + held_direction * delta * 380)
	rules.step(delta)
	_collect_events()
	save_clock += delta
	if save_clock >= 3:
		save_clock = 0
		_save_round()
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
				banner = LocaleText.text("还有 %d 球 · 慢球护航5秒") % rules.lives
				banner_time = 2.5
				sound("miss")
			"power":
				banner = [LocaleText.text("加宽球拍 · 14 秒"), LocaleText.text("慢球 · 12 秒"), LocaleText.text("护盾就绪 · 抵挡一次")][event.kind]
				banner_time = 2
	rules.events.clear()

func _refresh(_redraw: bool = true) -> void:
	if not is_instance_valid(score_label): return
	score_label.text = LocaleText.text("%02d  %s    %d 分") % [level, LocaleText.text(ClassicBreakoutRules.NAMES[level - 1]), rules.score]
	score_label.add_theme_font_size_override("font_size", 16)
	start_button.text = LocaleText.text("继续") if resume_wait else (LocaleText.text("暂停") if rules.flying else LocaleText.text("发球"))
	var can_recall: bool = rules.can_recall() and not resume_wait
	if recall_button.visible != can_recall:
		recall_button.visible = can_recall
		_fit_board.call_deferred()
	start_button.disabled = round_over
	board.queue_redraw()

func _check_end() -> void:
	if not rules.ended or round_over: return
	journey.record(level, rules.lives if rules.won else 0, rules.score)
	var rating := "★".repeat(rules.lives) + "☆".repeat(3 - rules.lives) if rules.won else LocaleText.text("再试一次")
	var detail := LocaleText.text("%s\n击碎 %d 块 · %d 分\n本关最佳 %d 分\n%s") % [rating, rules.destroyed, rules.score, journey.best(level), LocaleText.text("三球通关，完美航行！") if rules.won and rules.lives == 3 else LocaleText.text("保留三球通关得三星 · 两球得二星")]
	finish(LocaleText.text("航道清空") if rules.won else LocaleText.text("本次航行结束"), detail, rules.score, rules.won)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is not InputEventKey: return
	if event.keycode in [KEY_LEFT, KEY_RIGHT]:
		held_direction = (-1 if event.keycode == KEY_LEFT else 1) if event.pressed else 0
	elif event.keycode == KEY_SPACE and event.pressed and not event.echo: _start()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_PAUSED]:
		held_direction = 0
		if is_instance_valid(board): board.cancel_gesture()
		if what != NOTIFICATION_PAUSED and rules.flying and not round_over:
			resume_wait = true
		_save_round()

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
	var menu := GameMenu.open(self, LocaleText.text("选择航道"), LocaleText.text("通关得星 · 保留三球得三星 · 进度自动保存"), new_round, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	for chosen in range(1, 9):
		col.add_child(ArcadeUI.button("%02d · %s  %s" % [chosen, LocaleText.text(ClassicBreakoutRules.NAMES[chosen - 1]), "★".repeat(journey.stars(chosen))], func():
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
	col.get_child(3).text = LocaleText.text("下一航道") if next else LocaleText.text("重新挑战")
	col.get_child(4).text = LocaleText.text("返回列表 · 成绩已保存") if journey.last_error == OK else LocaleText.text("返回列表 · 本次保存失败")
	var rating := ArcadeUI.label("★".repeat(rules.lives) + "☆".repeat(3 - rules.lives) if rules.won else LocaleText.text("再接一球，再进一步"), 34 if rules.won else 20, Color("ba873b"))
	rating.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(rating)
	col.move_child(rating, 1)
	var summary: Label = col.get_child(2)
	summary.text = LocaleText.text("%d 分   ·   击碎 %d 块\n本关最佳 %d 分   ·   已获 %d 星\n%s") % [rules.score, rules.destroyed, journey.best(level), journey.stars(level), LocaleText.text("三球通关，完美航行！") if rules.won and rules.lives == 3 else LocaleText.text("下次目标：保留三球通关，点亮三星")]
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if next:
		col.add_child(ArcadeUI.button(LocaleText.text("再练本关"), func():
			menu.close()
			new_round()
		))

func _recall() -> void:
	if not rules.recall(): return
	trail.clear()
	banner = LocaleText.text("移动球拍调整虚线 · 点发球")
	banner_time = 5
	_save_round()
	_refresh()

func _save_round() -> void:
	if get_meta("session_entry_pending", false): return
	if journey == null or loading: return
	journey.save_round({} if rules.ended or round_over else rules.snapshot())

func _exit_tree() -> void:
	_save_round()

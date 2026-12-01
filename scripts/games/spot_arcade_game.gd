class_name SpotArcadeGame
extends ArcadeGame

static var save_path := ""
var persistence_path := ""
var rules := ClassicSpotRules.new()
var level := 1
var elapsed := 0.0
var orientation_blocked := false
var feedback := "在任意一幅图中点出不同"
var feedback_clock := 0.0
var cooldown := 0.0
var hint_button: Button
var view_button: Button
var next_button: Button
var saved_found: Array[int] = []
var saved_misses := 0
var saved_hints := 0
var saved_time := 0.0
var restoring := false

func _ready() -> void:
	game_id = "spot"
	persistence_path = save_path if not save_path.is_empty() else ArcadeProgress.storage_path.get_basename() + "_spot_scene_v1.cfg"
	game_title = "找不同 · 画中漫游"
	instructions = "比较 A 与 B，点击任意一幅中的变化。茶屋与星夜书房共六轮，从 3 处递进到 6 处，变化都属于场景物件。\n\n点错不扣分，但会影响本轮观察星级。提示只圈出范围，不替你完成；重复点击已找到物件不会处罚。\n\n小屏可点「放大」全幅查看，左右拖动看细节，再点「看 A/B 图」比较。拖动、取消和多指不会误点。没有倒计时，随时暂停。"
	_load_progress()
	restoring = true
	super._ready()
	restoring = false
	for index in saved_found: rules.select(index)
	rules.misses = saved_misses
	rules.hints_used = saved_hints
	elapsed = saved_time
	round_over = rules.won
	if round_over: feedback = "观察完成 · " + "★".repeat(rules.rating())
	_refresh()
	page.resized.connect(_fit_board.call_deferred)
	center.resized.connect(_fit_board.call_deferred)
	_fit_board.call_deferred()

func make_board() -> BoardCanvas:
	var result := SpotArcadeBoard.new()
	result.game = self
	result.tapped.connect(_tap)
	return result

func configure_controls() -> void:
	controls.columns = 3
	hint_button = add_action("提示", _hint)
	view_button = add_action("放大", _toggle_view)
	next_button = add_action("切换 A/B", _next, true)
	add_menu_action("返回第 1 轮", func():
		level = 1
		new_round()
	)
	for button in controls.get_children():
		button.add_theme_font_size_override("font_size", 14)
		for state in ["normal", "hover", "pressed", "disabled"]:
			var style := button.get_theme_stylebox(state).duplicate() as StyleBox
			style.content_margin_left = 7
			style.content_margin_right = 7
			button.add_theme_stylebox_override(state, style)

func new_round() -> void:
	super.new_round()
	rules.start(level)
	elapsed = 0
	cooldown = 0
	feedback_clock = 0
	feedback = "在任意一幅图中点出不同"
	if is_instance_valid(board):
		board.reset_effects()
		board.showing_b = false
		board.arrange()
	_refresh()
	if not restoring: _save_progress()

func _layout() -> void:
	super._layout()
	if not is_instance_valid(board): return
	body.vertical = true
	best_label.hide()
	status_label.show()
	side.custom_minimum_size.x = 0
	controls.columns = 3
	orientation_blocked = size.x > size.y
	board.visible = not orientation_blocked
	_refresh()
	_fit_board.call_deferred()

func _fit_board() -> void:
	if not is_instance_valid(board): return
	var margins := page.get_parent() as MarginContainer
	var available := size.y - margins.get_theme_constant("margin_top") - margins.get_theme_constant("margin_bottom")
	for child in page.get_children():
		if child is Control and child.visible and child != body: available -= child.size.y + 8
	available -= side.get_combined_minimum_size().y + 12
	board.custom_minimum_size = Vector2(maxf(100, size.x - 16), maxf(120, available))

func _tap(normalized: Vector2) -> void:
	if round_over or orientation_blocked or get_tree().paused or cooldown > 0: return
	var point := normalized * board.size
	var side_index: int = board.panel_at(point)
	if side_index < 0: return
	var rect: Rect2 = board.rects[side_index]
	var index := rules.hit((point - rect.position) / rect.size, rect.size)
	if index in rules.found:
		_notice("这里已经找到啦", 1.2)
	elif rules.select(index):
		board.marked = index
		board.pulse = 0.65
		board.hint_clock = 0
		_notice("发现了 · " + rules.detail_name(index), 1.8)
		sound("match", 1.0 + rules.found.size() * 0.06)
		if rules.won:
			round_over = true
			profile.record(game_id, rules.rating() * 100 + rules.differences.size() * 20, true, int(elapsed))
			sound("win")
			feedback = "观察完成 · " + "★".repeat(rules.rating()) + "☆".repeat(3 - rules.rating())
			feedback_clock = 0
	else:
		rules.misses += 1
		cooldown = 0.65
		board.miss_point = point
		board.miss_clock = 0.55
		_notice("这一处相同，慢慢观察就好", 1.5)
	_refresh()
	_save_progress()

func _hint() -> void:
	if round_over or orientation_blocked: return
	var index := rules.hint()
	if index < 0: return
	if board.hint_clock <= 0: rules.hints_used += 1
	board.hint_index = index
	board.hint_clock = 3.5
	board.focus_detail(index)
	_notice("看看金色圆圈里的细节", 3.5)
	_refresh()
	_save_progress()

func _toggle_view() -> void:
	board.zoomed = not board.zoomed
	board.view_offset = Vector2.ZERO
	board.drag_last = Vector2.INF
	board.arrange()
	_refresh()

func _next() -> void:
	if round_over:
		level = level % ClassicSpotRules.CHAPTERS.size() + 1
		new_round()
	elif board.zoomed:
		board.showing_b = not board.showing_b
		board.arrange()
		_refresh()

func _notice(text: String, seconds: float) -> void:
	feedback = text
	feedback_clock = seconds

func _process(delta: float) -> void:
	if orientation_blocked: return
	if not round_over: elapsed += delta
	cooldown = maxf(0, cooldown - delta)
	if feedback_clock > 0:
		feedback_clock = maxf(0, feedback_clock - delta)
		if feedback_clock == 0:
			feedback = "在任意一幅图中点出不同"
			_refresh()

func _refresh() -> void:
	if not is_instance_valid(score_label): return
	score_label.text = "%s  %02d / 06     已找到 %d / %d" % [rules.scene_title(), level, rules.found.size(), rules.differences.size()]
	score_label.add_theme_font_size_override("font_size", 15)
	status_label.text = "请转回竖屏 · 对局已暂停" if orientation_blocked else feedback
	status_label.add_theme_font_size_override("font_size", 14)
	hint_button.disabled = round_over or orientation_blocked
	view_button.text = "双图" if board.zoomed else "放大"
	next_button.text = ("再游画境" if level == 6 else "下一轮") if round_over else ("看 A 图" if board.showing_b else "看 B 图")
	next_button.disabled = not round_over and not board.zoomed
	board.queue_redraw()

func pause_game() -> void:
	_save_progress()
	super.pause_game()

func _save_progress() -> void:
	var data := ConfigFile.new()
	data.set_value("scene", "level", level)
	data.set_value("scene", "found", rules.found)
	data.set_value("scene", "misses", rules.misses)
	data.set_value("scene", "hints", rules.hints_used)
	data.set_value("scene", "elapsed", elapsed)
	if data.save(persistence_path + ".tmp") != OK: return
	var destination := ProjectSettings.globalize_path(persistence_path)
	if FileAccess.file_exists(persistence_path): DirAccess.copy_absolute(destination, destination + ".bak")
	DirAccess.rename_absolute(ProjectSettings.globalize_path(persistence_path + ".tmp"), destination)

func _load_progress() -> void:
	var data := ConfigFile.new()
	if data.load(persistence_path) != OK and data.load(persistence_path + ".bak") != OK: return
	level = clampi(int(data.get_value("scene", "level", 1)), 1, 6)
	var hits: Variant = data.get_value("scene", "found", [])
	if hits is Array:
		for index in hits:
			if index is int and index in ClassicSpotRules.CHAPTERS[level - 1] and index not in saved_found: saved_found.append(index)
	saved_misses = maxi(0, int(data.get_value("scene", "misses", 0)))
	saved_hints = maxi(0, int(data.get_value("scene", "hints", 0)))
	saved_time = maxf(0, float(data.get_value("scene", "elapsed", 0)))

func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED] and is_instance_valid(board):
		board.cancel_gesture()
		_save_progress()

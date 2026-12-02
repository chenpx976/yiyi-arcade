class_name MinesArcadeGame
extends ArcadeGame

var rules := ClassicMinesRules.new()
var field: MinesArcadeBoard
var mode := 1
var elapsed := 0.0
var flag_mode := false
var assisted := false
var flag_button: Button
var displayed_second := -1
var explanation := LocaleText.text("点任意格开始 · 首击周围九格安全")
var last_chord := false
const SessionStore = preload("res://scripts/rules/mines_session_store.gd")
var session_ready := false
var awaiting_resume := false
var practice := false
var records := ConfigFile.new()
# Capture once: deferred teardown must not follow a later global test-path reset.
var captured_session_path := ArcadeProgress.storage_path + ".mines-session"

func _ready() -> void:
	game_id = "mines"
	game_title = LocaleText.text("扫雷 · 海岸勘探")
	instructions = LocaleText.text("数字表示周围八格的雷数。点按翻开，长按 0.45 秒或右键插旗；也可使用底部插旗模式。\n\n点已翻开的数字：旗数匹配时连开，错误旗帜可能触雷。首击及周围八格安全。拖动平移棋盘，＋／− 调整格子大小。\n\n辅助直接揭示一个安全格，明确标记辅助局，不计最佳成绩。")
	super._ready()
	center.resized.connect(_fit_board)
	_fit_board()
	records.load(_session_path() + ".records")
	var saved := SessionStore.read_data(_session_path())
	if not saved.is_empty():
		mode = saved.mode
		rules.start(mode)
		rules.mines.assign(saved.mines)
		rules.opened.assign(saved.opened)
		rules.flags.assign(saved.flags)
		rules.started = saved.started
		elapsed = saved.elapsed
		assisted = saved.assisted
		flag_mode = saved.flag_mode
		awaiting_resume = true
		field.blocked = true
		flag_button.text = LocaleText.text("继续")
		explanation = LocaleText.text("原局已恢复 · 点继续开始计时")
		_refresh()
	session_ready = true

func _session_path() -> String:
	return captured_session_path

func _save_session() -> void:
	if get_meta("session_entry_pending", false): return
	if not session_ready or practice: return
	if rules.ended:
		SessionStore.clear(_session_path())
		return
	SessionStore.write_data(_session_path(), {"mode": mode, "elapsed": elapsed, "started": rules.started, "assisted": assisted, "flag_mode": flag_mode, "mines": rules.mines, "opened": rules.opened, "flags": rules.flags})

func _exit_tree() -> void:
	_save_session()

func make_board() -> BoardCanvas:
	field = MinesArcadeBoard.new()
	field.rules = rules
	field.chosen.connect(play)
	return field

func configure_controls() -> void:
	controls.columns = 3
	flag_button = add_action(LocaleText.text("翻开"), func():
		if awaiting_resume:
			_resume_session()
			return
		flag_mode = not flag_mode
		flag_button.text = LocaleText.text("插旗") if flag_mode else LocaleText.text("翻开")
		_save_session()
	)
	add_action("−", zoom.bind(-8))
	add_action("＋", zoom.bind(8))
	add_menu_action(LocaleText.text("初级 · 9×9 / 10 雷"), _select_mode.bind(1))
	add_menu_action(LocaleText.text("中级 · 16×16 / 40 雷"), _select_mode.bind(2))
	add_menu_action(LocaleText.text("揭示安全格（辅助）"), _hint)
	add_menu_action(LocaleText.text("数字与旗帜练习"), _start_practice)
	add_menu_action(LocaleText.text("分难度记录"), _show_records)

func _select_mode(value: int) -> void:
	mode = value
	new_round()

func new_round() -> void:
	super.new_round()
	practice = false
	awaiting_resume = false
	field.blocked = false
	if session_ready: SessionStore.clear(_session_path())
	rules.start(mode)
	elapsed = 0
	assisted = false
	flag_mode = false
	explanation = LocaleText.text("点任意格开始 · 首击周围九格安全")
	last_chord = false
	flag_button.text = LocaleText.text("翻开")
	field.ages.clear()
	field.offset = Vector2(12, 12)
	field.cancel_gesture()
	_refresh()

func _layout() -> void:
	super._layout()
	_fit_board.call_deferred()

func _fit_board() -> void:
	if not is_instance_valid(field): return
	var margins := page.get_parent() as MarginContainer
	var available := size.y - margins.get_theme_constant("margin_top") - margins.get_theme_constant("margin_bottom")
	var count := 0
	for child in page.get_children():
		if child is Control and child.visible:
			count += 1
			if child != body: available -= child.size.y
	available -= maxi(0, count - 1) * page.get_theme_constant("separation")
	if body.vertical: available -= side.get_combined_minimum_size().y + body.get_theme_constant("separation")
	field.custom_minimum_size = Vector2(minf(size.x - 16 - (0.0 if body.vertical else 232.0), 780), maxf(180, available))

func zoom(delta: float) -> void:
	field.cancel_gesture()
	var old := field.cell
	field.cell = clampf(old + delta, 44, 76)
	field.offset = field.size / 2 - (field.size / 2 - field.offset) * field.cell / old
	field.constrain()
	field.queue_redraw()

func play(index: int, flag: bool) -> void:
	if awaiting_resume or get_tree().paused or rules.ended: return
	last_chord = false
	if flag or flag_mode:
		rules.flag(index)
		explanation = LocaleText.text("已插旗：现在点旁边数字 1，观察连开") if practice and 0 in rules.flags else LocaleText.text("旗帜是你的判断，不代表已验证有雷")
	elif index in rules.opened:
		last_chord = true
		explanation = rules.explain_number(index)
		rules.chord(index)
	else:
		rules.reveal(index)
		explanation = LocaleText.text("数字 = 周围八格雷数 · 长按标旗")
	if rules.ended and not rules.won:
		explanation = LocaleText.text("旗数相等不等于位置正确：错误旗帜使连开触雷。") if last_chord else LocaleText.text("这格藏着雷。数字只说明周围雷数，不能保证未翻格安全。")
	_refresh()
	_check_result()
	_save_session()

func _hint() -> void:
	if awaiting_resume or rules.ended: return
	assisted = true
	var index := rules.hint()
	if index >= 0:
		rules.reveal(index)
		field.offset = field.size / 2 - (Vector2(index % rules.width, index / rules.width) + Vector2.ONE * 0.5) * field.cell
		field.constrain()
	_refresh()
	_check_result()
	_save_session()

func _check_result() -> void:
	if not rules.ended or round_over: return
	field.cancel_gesture()
	if rules.won and not assisted and not practice:
		var key := str(mode)
		var best := SessionStore.record_seconds(records.get_value(key, "seconds", -1.0))
		if best < 0 or elapsed < best: records.set_value(key, "seconds", elapsed)
		records.save(_session_path() + ".records")
	var result_score := maxi(1, 10000 * mode - int(elapsed) * 10) if rules.won and not assisted else 0
	finish(LocaleText.text("勘探完成") if rules.won else LocaleText.text("触雷了"), LocaleText.text("%s · 用时 %02d:%02d%s") % [LocaleText.text("初级") if mode == 1 else LocaleText.text("中级"), int(elapsed) / 60, int(elapsed) % 60, LocaleText.text("\n辅助局 · 不计最佳成绩") if assisted else ""], result_score, rules.won)

func _process(dt: float) -> void:
	if rules.started and not rules.ended and not awaiting_resume: elapsed += dt
	if int(elapsed) != displayed_second:
		_refresh()
		_save_session()

func _refresh() -> void:
	if not is_instance_valid(score_label): return
	displayed_second = int(elapsed)
	score_label.text = LocaleText.text("%d 雷待标记  ·  %02d:%02d") % [rules.mine_count - rules.flags.size(), int(elapsed) / 60, int(elapsed) % 60]
	status_label.text = explanation + (LocaleText.text(" · 辅助局") if assisted else "")
	field.queue_redraw()

func show_finish(title: String, detail: String, serial: int) -> void:
	if not is_inside_tree() or serial != round_serial or not round_over: return
	var safe_opened := 0
	for i in rules.opened:
		if i not in rules.mines: safe_opened += 1
	var summary := LocaleText.text("\n安全格 %d / %d") % [safe_opened, rules.width * rules.height - rules.mine_count]
	if not rules.won: summary += "\n" + explanation + LocaleText.text("\n复盘：红框为触雷格，叉号为错误旗帜。")
	var menu := GameMenu.result(self, title, detail + summary, new_round, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	col.add_child(ArcadeUI.button(LocaleText.text("查看原局复盘"), menu.close))

func _show_records() -> void:
	var lines := LocaleText.text("纯净经典局最快用时（辅助与练习不计入）")
	for level in [1, 2]:
		var best := SessionStore.record_seconds(records.get_value(str(level), "seconds", -1.0))
		lines += "\n%s：%s" % [LocaleText.text("初级") if level == 1 else LocaleText.text("中级"), LocaleText.text("暂无") if best < 0 else LocaleText.text("%.1f 秒") % best]
	GameMenu.open(self, LocaleText.text("勘探记录"), lines, new_round, back_requested.emit)

func _start_practice() -> void:
	_save_session()
	new_round()
	practice = true
	mode = 1
	assisted = true
	rules.start(1)
	rules.started = true
	rules.mines.assign([0, 8, 72, 80, 40, 42, 44, 60, 62, 64])
	rules.reveal(1)
	rules.reveal(9)
	rules.reveal(10)
	explanation = LocaleText.text("练习：左上角有雷。长按左上格插旗，再点数字 1 连开")
	_refresh()

func _resume_session() -> void:
	if not awaiting_resume: return
	awaiting_resume = false
	field.blocked = false
	field.cancel_gesture()
	flag_button.text = LocaleText.text("插旗") if flag_mode else LocaleText.text("翻开")
	explanation = LocaleText.text("数字 = 周围八格雷数 · 长按标旗")
	_refresh()

class_name LinkArcadeGame
extends ArcadeGame

const Rules = preload("res://scripts/rules/classic_link_rules.gd")
const Store = preload("res://scripts/games/link_session_store.gd")
const Board = preload("res://scripts/ui/link_arcade_board.gd")
const MODES := ["静谧花园", "潮汐下落", "90 秒连消"]
const LAYOUTS := ["满庭", "回廊", "双岛"]
var session: RefCounted
var records := {}
var restoring := true
var helps := 0
var best_combo := 0
var pairs_total := 18
var cleared := 0
var save_clock := 0.0
var rules := Rules.new()
# Rule kinds stay 1-based; this roster is fixed until the next board.
var character_ids: Array[int] = []
var portraits: Array[AtlasTexture] = []
var mode := 0
var level := 1
var score := 0
var combo := 0
var combo_clock := 0.0
var elapsed := 0.0
var effect_clock := 0.0
var hint_clock := 0.0
var hints: Array[int] = []
var removed: Array[int] = []
var removed_kind := 0
var route: Array[Vector2i] = []
var message := LocaleText.text("寻找相同的森林伙伴")
var message_clock := 0.0
var begun := false
var pending_settle := false
var fall_clock := 0.0
var fall_origins := {}
var resume_waiting := false
var resume_overlay: Control
var resume_fit: Callable
var hint_button: Button

func _ready() -> void:
	game_id = "link"
	game_title = LocaleText.text("连连看 · 森林伙伴")
	instructions = LocaleText.text("点选两个相同角色，用最多两次转弯的空路径连接。路径可以绕到棋盘外侧。\n\n静谧花园没有时限；潮汐模式每次消除后角色向下滑落；90 秒挑战清空后自动续盘。满庭、回廊、双岛三种布局轮换，后期增加图案种类。\n\n4 秒内连续消除可累积连消，最高 8 层；基础 100 分，每层连消再加 25 分，每次转弯加 20 分。提示与手动洗牌会中断连消，无解自动洗牌不扣分。")
	session = Store.new()
	var saved: Dictionary = session.data.get("round", {})
	var stored_records: Variant = session.data.get("records", {})
	if stored_records is Dictionary: records = stored_records
	var saved_mode: Variant = records.get("last_mode", 0)
	var saved_level: Variant = records.get("next_level", 1)
	if saved_mode is int: mode = clampi(saved_mode, 0, 2)
	if saved_level is int: level = clampi(saved_level, 1, 1000000)
	super._ready()
	if not saved.is_empty():
		_restore(saved)
		set_meta("native_restored", true)
	restoring = false
	_save_session()
	back_requested.connect(_save_session)
	center.resized.connect(_fit_board)
	_fit_board()
	if not saved.is_empty() and begun: _show_resume_notice()

func _show_resume_notice() -> void:
	resume_waiting = true
	board.cancel_gesture()
	board.set_process_input(false)
	resume_overlay = CenterContainer.new()
	resume_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resume_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	board.add_child(resume_overlay)
	var panel := ArcadeUI.panel(Color("fbfcf8"), 20)
	resume_overlay.add_child(panel)
	var col := ArcadeUI.column(12)
	panel.add_child(col)
	col.add_child(ArcadeUI.label(LocaleText.text("上次花园已恢复"), 20, ArcadeUI.GREEN))
	col.add_child(ArcadeUI.wrapped(LocaleText.text("计时与连消已停住\n准备好后继续，或直接返回列表"), 14))
	var button := ArcadeUI.button(LocaleText.text("继续游戏"), _dismiss_resume, true)
	button.name = "LinkResumeButton"
	col.add_child(button)
	resume_fit = func():
		if is_instance_valid(panel): panel.custom_minimum_size.x = maxf(240, minf(360, board.size.x - 32))
	board.resized.connect(resume_fit)
	resume_fit.call()

func _dismiss_resume() -> void:
	if is_instance_valid(board):
		board.cancel_gesture()
		board.set_process_input(true)
	if is_instance_valid(board) and resume_fit.is_valid() and board.resized.is_connected(resume_fit):
		board.resized.disconnect(resume_fit)
	resume_fit = Callable()
	resume_waiting = false
	if is_instance_valid(resume_overlay): resume_overlay.queue_free()
	resume_overlay = null

func make_board() -> BoardCanvas:
	var result := Board.new()
	result.game = self
	result.tapped.connect(_tap)
	return result

func configure_controls() -> void:
	controls.columns = 2
	hint_button = add_action(LocaleText.text("寻路提示"), _hint, true)
	add_action(LocaleText.text("重新排列"), _shuffle)
	add_menu_action(LocaleText.text("玩法与布局"), _mode_menu)

func new_round() -> void:
	_dismiss_resume()
	super.new_round()
	if mode == 2: level = 1
	helps = 0
	best_combo = 0
	cleared = 0
	score = 0
	combo = 0
	combo_clock = 0
	elapsed = 0
	begun = false
	_load_board()
	_save_session()

func _load_board() -> void:
	rules.start_mode(mode, level)
	pairs_total = (36 - rules.cells.count(0)) / 2
	character_ids = MonsterCatalog.sample(rules.cells.max())
	portraits.clear()
	for id in character_ids:
		portraits.append(MonsterCatalog.portrait(id))
	effect_clock = 0
	hint_clock = 0
	hints.clear()
	removed.clear()
	route.clear()
	pending_settle = false
	fall_clock = 0
	fall_origins.clear()
	message = [LocaleText.text("同角色相连 · 路径最多转两次弯"), LocaleText.text("消除后向下落 · 每次重新观察"), LocaleText.text("首次点牌开始计时 · 90秒冲3000分")][mode]
	message_clock = 6
	if is_instance_valid(board): board.cancel_gesture()
	_refresh()

func _layout() -> void:
	super._layout()
	status_label.hide()
	score_label.visible = size.y >= 500
	_fit_board.call_deferred()

func _fit_board() -> void:
	if not is_instance_valid(board): return
	var margins := page.get_parent() as MarginContainer
	var available := size.y - margins.get_theme_constant("margin_top") - margins.get_theme_constant("margin_bottom")
	var count := 0
	for child in page.get_children():
		if child is Control and child.visible:
			count += 1
			if child != body: available -= child.size.y
	available -= maxi(0, count - 1) * page.get_theme_constant("separation")
	if body.vertical: available -= side.get_combined_minimum_size().y + body.get_theme_constant("separation")
	var width := maxf(292, minf(size.x - 16 - (0.0 if body.vertical else 232.0), 660))
	board.custom_minimum_size = Vector2(width, maxf(330, minf(available, width * 1.4 + 38)))

func _tap(at: Vector2) -> void:
	if resume_waiting or round_over or fall_clock > 0 or pending_settle or get_tree().paused: return
	var index: int = board.index_at(at)
	if index < 0 or rules.cells[index] == 0: return
	begun = true
	var previous := rules.selected
	removed_kind = rules.cells[index]
	if rules.select(index):
		removed.assign([previous, index])
		route.assign(rules.path)
		combo = mini(8, combo + 1) if combo_clock > 0 else 1
		best_combo = maxi(best_combo, combo)
		combo_clock = 4
		var turns := 0
		for j in range(1, route.size() - 1):
			if route[j] - route[j - 1] != route[j + 1] - route[j]: turns += 1
		var bonus := 100 + (combo - 1) * 25 + turns * 20
		score += bonus
		message = LocaleText.text("%d 连消  +%d") % [combo, bonus]
		message_clock = 2
		effect_clock = 0.52
		pending_settle = true
		hints.clear()
		sound("match", 0.95 + combo * 0.055)
	elif previous >= 0 and previous != index:
		message = LocaleText.text("要找相同的伙伴，再试一对") if rules.cells[previous] != rules.cells[index] else LocaleText.text("路径被挡住了，试试绕外侧")
		message_clock = 2
		sound("flip", 0.8)
	_save_session()
	_refresh()

func _hint() -> void:
	if resume_waiting or round_over or fall_clock > 0 or pending_settle: return
	helps += 1
	hints.assign(rules.hint())
	hint_clock = 3
	combo = 0
	combo_clock = 0
	message = LocaleText.text("金色描边的两个角色可以相连")
	message_clock = 3
	_save_session()
	_refresh()

func _shuffle() -> void:
	if resume_waiting or round_over or fall_clock > 0 or pending_settle: return
	helps += 1
	rules.shuffle_remaining()
	hints.clear()
	combo = 0
	combo_clock = 0
	message = LocaleText.text("重新排列完成 · 数量保持不变")
	message_clock = 3
	_save_session()
	_refresh()

func _process(delta: float) -> void:
	if resume_waiting or not is_instance_valid(board) or round_over or get_tree().paused: return
	var dt := minf(delta, 0.1)
	if begun: elapsed += dt
	save_clock += dt
	if save_clock >= 2:
		save_clock = 0
		_save_session()
	combo_clock = maxf(0, combo_clock - dt)
	hint_clock = maxf(0, hint_clock - dt)
	message_clock = maxf(0, message_clock - dt)
	if hint_clock == 0: hints.clear()
	fall_clock = maxf(0, fall_clock - dt)
	effect_clock = maxf(0, effect_clock - dt)
	if pending_settle and effect_clock == 0:
		pending_settle = false
		fall_origins.clear()
		if mode == 1:
			for x in range(6):
				var slots: Array[int] = []
				for y in range(6):
					if rules.cells[y * 6 + x] != 0: slots.append(y * 6 + x)
				for j in range(slots.size()):
					fall_origins[(6 - slots.size() + j) * 6 + x] = slots[j]
			fall_clock = 0.24
		var old_rescues := rules.rescues
		rules.settle()
		if rules.rescues > old_rescues:
			fall_clock = 0
			message = LocaleText.text("发现死局，已自动重新排列")
			message_clock = 3
		if rules.won:
			if mode == 2:
				cleared += 1
				level += 1
				_load_board()
			else:
				_complete()
		_save_session()
	if mode == 2 and begun and elapsed >= 90:
		_complete()
	_refresh()

func _refresh() -> void:
	if not is_instance_valid(score_label): return
	score_label.text = LocaleText.text("%s · %d 分%s") % [LocaleText.text(MODES[mode]), score, " · %ds" % maxi(0, ceili(90 - elapsed)) if mode == 2 else ""]
	score_label.add_theme_font_size_override("font_size", 16)
	hint_button.disabled = pending_settle or round_over
	board.queue_redraw()

func show_finish(title: String, detail: String, serial: int) -> void:
	if serial != round_serial or not round_over or not is_inside_tree(): return
	var menu := GameMenu.result(self, title, detail, func():
		if mode != 2: level += 1
		new_round()
	, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	col.get_child(3).text = LocaleText.text("下一庭") if mode != 2 else LocaleText.text("再挑战一次")
	ArcadeUI.paint_button(col.get_child(3), Color("327773"))
	col.get_child(4).text = LocaleText.text("返回游戏列表")
	var medal := ArcadeUI.label(LocaleText.text("花园徽章 · ") + chapter_name() if mode != 2 else LocaleText.text("90 秒 · 连消奖章"), 22, Color("a77a2a"))
	medal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(medal)
	col.move_child(medal, 1)

func _mode_menu() -> void:
	var menu := GameMenu.open(self, LocaleText.text("玩法与布局"), LocaleText.text("选择玩法从第一庭开始；布局依次轮换。"), new_round, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	for m in range(3):
		col.add_child(ArcadeUI.button(LocaleText.text(MODES[m]) + [LocaleText.text(" · 从容清空"), LocaleText.text(" · 观察下落"), LocaleText.text(" · 限时冲分")][m], func():
			mode = m
			level = 1
			menu.close()
			new_round()
		))
	for l in range(3):
		col.add_child(ArcadeUI.button(LocaleText.text("布局 · ") + LocaleText.text(LAYOUTS[l]), func():
			level = l + 1
			menu.close()
			new_round()
		))

func chapter_name() -> String:
	return [LocaleText.text("林口寻路"), LocaleText.text("回廊探索"), LocaleText.text("繁花挑战")][mini(2, (level - 1) / 3)]

func goal_text() -> String:
	if mode == 2: return LocaleText.text("目标 3000 分 · 清空自动续庭")
	return LocaleText.text("清空全部 · 二星≤3次帮助 · 三星零帮助")

func _complete() -> void:
	var stars := (3 if score >= 3000 else (2 if score >= 1500 else 1)) if mode == 2 else (3 if helps == 0 else (2 if helps <= 3 else 1))
	var key := str(mode) + ":" + ("sprint" if mode == 2 else str(level))
	var previous: Variant = records.get(key, 0)
	var best: int = previous if previous is int else 0
	records[key] = maxi(best, stars)
	var detail := LocaleText.text("%s · 第 %d 庭\n%s\n%d 分 · %d 秒 · 最高 %d 连消\n帮助 %d 次 · 自动救援 %d 次") % [LocaleText.text(MODES[mode]), level, "★".repeat(stars) + "☆".repeat(3 - stars), score, ceili(elapsed), best_combo, helps, rules.rescues]
	detail += "\n" + (LocaleText.text("已清空 %d 庭 · 二星1500 / 三星3000分") % cleared if mode == 2 else LocaleText.text("一星：清空 · 二星：帮助≤3次\n三星：零帮助清空（不限时）"))
	detail += LocaleText.text("\n本模式本庭最佳 %d 星") % records[key]
	if mode != 2: detail += LocaleText.text("\n下一庭：%s · %d种伙伴") % [LocaleText.text(LAYOUTS[level % 3]), mini(12, 6 + level)]
	finish(LocaleText.text("连消挑战完成") if mode == 2 else LocaleText.text("花园已点亮"), detail, score, true)
	_save_session()

func _save_session() -> void:
	if get_meta("session_entry_pending", false): return
	if restoring or session == null: return
	records["last_mode"] = mode
	records["next_level"] = level + (1 if round_over and mode != 2 else 0)
	var snapshot := {}
	if not round_over:
		snapshot = {"mode": mode, "level": level, "score": score, "elapsed": elapsed, "begun": begun,
			"cells": rules.cells.duplicate(), "characters": character_ids.duplicate(), "moves": rules.moves,
			"rescues": rules.rescues, "pending": pending_settle, "helps": helps, "best_combo": best_combo,
			"pairs_total": pairs_total, "cleared": cleared, "combo": combo, "combo_clock": combo_clock}
	session.write(snapshot, records)
	if session.last_error != OK:
		message = LocaleText.text("进度未保存，请检查存储空间")
		message_clock = 5

func _restore(saved: Dictionary) -> void:
	mode = saved.mode
	level = saved.level
	rules.mode = mode
	rules.layout_id = (level - 1) % 3
	rules.cells.assign(saved.cells)
	rules.moves = saved.moves
	rules.rescues = saved.rescues
	rules.selected = -1
	rules.won = rules.cells.count(0) == 36
	character_ids.assign(saved.characters)
	portraits.clear()
	for id in character_ids: portraits.append(MonsterCatalog.portrait(id))
	score = saved.score
	elapsed = saved.elapsed
	begun = saved.begun
	helps = saved.helps
	best_combo = saved.best_combo
	pairs_total = saved.pairs_total
	cleared = saved.cleared
	combo = saved.get("combo", 0)
	combo_clock = saved.get("combo_clock", 0.0)
	pending_settle = saved.pending or rules.won
	message = LocaleText.text("已续接上次花园 · 角色与位置保持不变")
	message_clock = 4
	_refresh()

func pause_game() -> void:
	_save_session()
	super.pause_game()
	for child in get_children():
		if child is GameMenu and is_instance_valid(child.leave_button):
			child.leave_button.text = LocaleText.text("保存并返回列表")

func _exit_tree() -> void:
	_save_session()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED: _save_session()

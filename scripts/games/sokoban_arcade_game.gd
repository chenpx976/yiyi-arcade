class_name SokobanArcadeGame
extends ClassicGame

const CharacterStyle = preload("res://scripts/ui/game_character_style.gd")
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
var teaching: Dictionary = {}
var reward: GameMenu
var record_improved := false
var teaching_path := ""
var save_error := OK
var profile_recorded := false
var backup_source_valid := false

func _ready() -> void:
	game_id = "sokoban"
	if save_path.is_empty(): save_path = ArcadeProgress.storage_path.get_basename() + "_sokoban_v2.cfg"
	_load_journal()
	set_meta("native_restored", journal.has_section("session"))
	level = clampi(int(journal.get_value("session", "level", 1)), 1, ClassicSokobanRules.MAPS.size())
	var saved_route: String = journal.get_value("session", "route", "")
	var saved_completed: bool = journal.get_value("session", "completed", false)
	super._ready()
	instructions = LocaleText.text("把每个木箱推入金色泊位，所有箱子亮起绿灯即可完成。箱子只能推、不能拉，一次只能推一个。\n\n滑动棋盘、点相邻格、方向按钮或方向键移动。撤销不限次数；提示只标出下一步，不代替你操作。红色角标表示已确认的死锁，撤销即可挽回。\n\n12 个固定关卡由浅入深。后四关加入绕柱路线和四箱调度。每关记录最少推箱次数；同次数时比较步数。Z 撤销，H 提示。")
	for digit in saved_route:
		if digit not in "0123" or not rules.move(ClassicSokobanRules.DIRS[int(digit)]): break
		route += digit
	old_player = rules.player
	old_boxes.assign(rules.boxes)
	completion_recorded = rules.won and saved_completed
	profile_recorded = completion_recorded
	round_over = rules.won
	if rules.won: _complete.call_deferred()
	_save()
	_refresh()
	center.draw.connect(func():
		if has_meta("scene_palette"): return
		center.draw_style_box(ArcadeUI.style(Color("182f36"), 22), Rect2(Vector2.ZERO, center.size)))
	center.resized.connect(_fit_board.call_deferred)
	orientation_label = ArcadeUI.label(LocaleText.text("请转回竖屏 · 对局已暂停"), 22, Color.WHITE)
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
	CharacterStyle.install(self, "worker", LocaleText.text("搬运伙伴"), 8, func(id: int):
		board.character_texture = MonsterCatalog.portrait(id) if id >= 0 else null
	, LocaleText.text("原版搬运工"))
	controls.columns = 4
	undo_button = add_action(LocaleText.text("撤销"), _undo)
	add_action("↑", _direction.bind(Vector2i.UP), true)
	hint_button = add_action(LocaleText.text("提示"), _hint)
	add_action(LocaleText.text("重玩"), new_round)
	add_action("←", _direction.bind(Vector2i.LEFT), true)
	add_action("↓", _direction.bind(Vector2i.DOWN), true)
	add_action("→", _direction.bind(Vector2i.RIGHT), true)
	next_button = add_action(LocaleText.text("关卡"), _level_menu)
	add_menu_action(LocaleText.text("配送手册 · 选择关卡"), _level_menu)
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
	_close_reward()
	teaching = {}
	teaching_path = ""
	super.new_round()
	route = ""
	motion = 0
	hint_direction = Vector2i.ZERO
	hint_job = {}
	completion_recorded = false
	profile_recorded = false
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
		if not teaching_path.is_empty() and direction == hint_direction and old_boxes == rules.boxes:
			teaching_path = teaching_path.substr(1)
			hint_direction = ClassicSokobanRules.DIRS[int(teaching_path[0])] if not teaching_path.is_empty() else Vector2i.ZERO
			teaching = rules.teaching_hint(teaching_path)
		else:
			hint_direction = Vector2i.ZERO
			teaching = {}
			teaching_path = ""
		hint_job = {}
		sound("flip", 0.8 if old_boxes != rules.boxes else 1.1)
		feedback = LocaleText.text("此处箱子无法送达，请撤销。") if rules.deadlocked() else teaching.get("text", "")
		_save()
	_refresh()

func _tap(point: Vector2) -> void:
	var cell: int = board.index_at(point)
	if cell < 0: return
	var d := Vector2i(cell % rules.width - rules.player % rules.width, cell / rules.width - rules.player / rules.width)
	if absi(d.x) + absi(d.y) == 1: _direction(d)

func _undo() -> void:
	_close_reward()
	if orientation_paused or get_tree().paused: return
	if rules.undo():
		completion_recorded = false
		route = route.left(-1)
		motion = 0
		round_over = false
		hint_direction = Vector2i.ZERO
		teaching = {}
		teaching_path = ""
		hint_job = {}
		feedback = LocaleText.text("已撤销一步。")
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
	feedback = LocaleText.text("正在规划路线…")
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
				teaching_path = result.path
				teaching = rules.teaching_hint(result.path)
				feedback = teaching.get("text", LocaleText.text("沿金色箭头走一步。"))
			elif result.status == "impossible": feedback = LocaleText.text("当前局面无解，撤销后再试。")
			else: feedback = LocaleText.text("搜索尚未完成；可先撤销最近的推箱。")
		_refresh()
	_animate(delta)

func _animate(delta: float) -> void:
	if motion > 0:
		motion = maxf(0, motion - delta)
		board.queue_redraw()
		if motion == 0 and rules.won: _complete()

func _complete() -> void:
	if get_meta("session_entry_pending", false): return
	round_over = true
	if not completion_recorded:
		completion_recorded = true
		var section := "level_%d" % level
		var best: int = journal.get_value(section, "pushes", 9999)
		var best_moves: int = journal.get_value(section, "moves", 9999)
		record_improved = rules.pushes < best or (rules.pushes == best and rules.moves < best_moves)
		if record_improved:
			journal.set_value(section, "pushes", rules.pushes)
			journal.set_value(section, "moves", rules.moves)
		if not profile_recorded:
			profile.record(game_id, maxi(10, 1000 - rules.pushes * 10 - rules.moves), true, 0, rules.moves)
			profile_recorded = true
		sound("win")
		_save()
	_refresh()
	_show_reward()

func _refresh(_redraw: bool = true) -> void:
	if not is_instance_valid(score_label): return
	var occupied := 0
	for box in rules.boxes:
		if box in rules.goals: occupied += 1
	score_label.text = "%02d  %s   ·   %d / %d" % [level, LocaleText.text(ClassicSokobanRules.TITLES[level - 1]), occupied, rules.goals.size()]
	status_label.text = LocaleText.text("%d 步 · %d 推   %s") % [rules.moves, rules.pushes, LocaleText.text("全部送达！") if rules.won else feedback]
	if feedback.is_empty() and not rules.won: status_label.text = LocaleText.text("%d 步 · %d 推   %s") % [rules.moves, rules.pushes, LocaleText.text(ClassicSokobanRules.LESSONS[level - 1])]
	if save_error != OK: status_label.text += LocaleText.text(" · 保存失败，请检查存储空间")
	undo_button.disabled = rules.history.is_empty()
	hint_button.disabled = rules.won or not hint_job.is_empty()
	next_button.text = LocaleText.text("下一关") if rules.won and level < ClassicSokobanRules.MAPS.size() else LocaleText.text("关卡")
	board.queue_redraw()

func _close_reward() -> void:
	if is_instance_valid(reward):
		reward.close()
		reward = null

func _advance() -> void:
	level = mini(ClassicSokobanRules.MAPS.size(), level + 1)
	new_round()

func _show_reward() -> void:
	if get_meta("session_entry_pending", false): return
	if is_instance_valid(reward): return
	var stars := ClassicSokobanRules.rating(level, rules.pushes)
	var title := LocaleText.text("第一份订单，送达！") if level == 1 else LocaleText.text("配送完成！")
	if level % 4 == 0: title = LocaleText.text(ClassicSokobanRules.CHAPTERS[(level - 1) / 4]) + LocaleText.text(" · 阶段挑战完成")
	var detail := "★".repeat(stars) + "☆".repeat(3 - stars)
	detail += LocaleText.text("\n%d 推 · %d 步  |  %s") % [rules.pushes, rules.moves, LocaleText.text("刷新个人最佳") if record_improved else LocaleText.text("稳稳送达")]
	detail += LocaleText.text("\n三星 %d 推 · 二星 %d 推内\n撤销与提示不扣星。") % [ClassicSokobanRules.OPTIMAL_PUSHES[level - 1], ClassicSokobanRules.OPTIMAL_PUSHES[level - 1] + maxi(2, ClassicSokobanRules.OPTIMAL_PUSHES[level - 1] / 2)]
	detail += "\n" + (LocaleText.text("下一站 · ") + LocaleText.text(ClassicSokobanRules.TITLES[level]) + "\n" + LocaleText.text(ClassicSokobanRules.LESSONS[level]) if level < 12 else LocaleText.text("最后一站送达！去手册收集更多配送之星。"))
	reward = GameMenu.result(self, title, detail, _advance if level < 12 else _browse_levels, back_requested.emit)
	var col := reward.get_child(1).get_child(0).get_child(0).get_child(0)
	var badge := ArcadeUI.label("★".repeat(stars) + "☆".repeat(3 - stars), 42, Color("b58234"))
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(badge)
	col.move_child(badge, 1)
	col.get_child(2).text = detail.substr(detail.find("\n") + 1)
	col.get_child(4).text = LocaleText.text("下一关 →") if level < 12 else LocaleText.text("查看配送手册")
	ArcadeUI.paint_button(col.get_child(4), Color("267e69"))
	col.add_child(ArcadeUI.button(LocaleText.text("撤销最后一步"), _undo))
	col.add_child(ArcadeUI.button(LocaleText.text("重玩这一关"), new_round))
	col.add_child(ArcadeUI.button(LocaleText.text("配送手册"), func():
		_close_reward()
		_browse_levels()
	))

	col.add_theme_constant_override("separation", 8)
	for child in col.get_children():
		if child is Button:
			child.custom_minimum_size.y = 44
			for state in ["normal", "hover", "pressed", "focus"]:
				var style := child.get_theme_stylebox(state).duplicate() as StyleBox
				style.content_margin_top = 6
				style.content_margin_bottom = 6
				child.add_theme_stylebox_override(state, style)

func _level_menu() -> void:
	if rules.won and level < 12: _advance()
	else: _browse_levels()

func _browse_levels() -> void:
	_close_reward()
	var completed := 0
	for id in range(1, 13):
		if int(journal.get_value("level_%d" % id, "pushes", 0)) > 0: completed += 1
	var menu := GameMenu.open(self, LocaleText.text("配送手册 · %d / 12 完成") % completed, LocaleText.text("★ 送达全部箱子  ·  ★★★ 最少推数\n撤销、提示不扣星；随时自由选关。"), new_round, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	col.get_child(0).text = LocaleText.text("配送手册 · %d / 12 完成") % completed
	col.get_child(2).text = LocaleText.text("回到当前棋盘")
	col.get_child(2).custom_minimum_size.y = 44
	col.get_child(3).hide()
	var leave := col.get_child(4)
	col.add_theme_constant_override("separation", 8)
	for chosen in range(1, 13):
		if (chosen - 1) % 4 == 0:
			col.add_child(ArcadeUI.label(LocaleText.text(ClassicSokobanRules.CHAPTERS[(chosen - 1) / 4]), 20, ArcadeUI.GREEN))
		var record: int = journal.get_value("level_%d" % chosen, "pushes", 0)
		var rating := LocaleText.text("未完成") if record == 0 else "★".repeat(ClassicSokobanRules.rating(chosen, record)) + LocaleText.text(" · %d 推") % record
		var button := ArcadeUI.button(LocaleText.text("%02d %s · %s\n目标 %d 推%s") % [chosen, LocaleText.text(ClassicSokobanRules.TITLES[chosen - 1]), rating, ClassicSokobanRules.OPTIMAL_PUSHES[chosen - 1], LocaleText.text(" · 当前") if chosen == level else ""], func():
			menu.close()
			level = chosen
			new_round()
		)
		button.add_theme_font_size_override("font_size", 14)
		col.add_child(button)
	col.move_child(leave, col.get_child_count() - 1)

# Accept legacy route files; validate the whole route before mutating live state.
func _valid_journal(candidate: ConfigFile) -> bool:
	var saved_level: Variant = candidate.get_value("session", "level", 1)
	var saved_route: Variant = candidate.get_value("session", "route", "")
	if not saved_level is int or saved_level < 1 or saved_level > 12: return false
	if not saved_route is String or saved_route.length() > 100000: return false
	if not candidate.get_value("session", "completed", false) is bool: return false
	var replay := ClassicSokobanRules.new()
	replay.start(saved_level)
	for digit in saved_route:
		if digit not in "0123" or not replay.move(ClassicSokobanRules.DIRS[int(digit)]): return false
	for id in range(1, 13):
		for key in ["pushes", "moves"]:
			var value: Variant = candidate.get_value("level_%d" % id, key, 0)
			if not value is int or value < 0: return false
	return true

func _load_journal() -> void:
	for path in [save_path, save_path + ".bak"]:
		var candidate := ConfigFile.new()
		if candidate.load(path) == OK and _valid_journal(candidate):
			journal = candidate
			backup_source_valid = path == save_path
			return
	journal = ConfigFile.new()

func _save() -> void:
	if get_meta("session_entry_pending", false): return
	journal.set_value("session", "level", level)
	journal.set_value("session", "route", route)
	journal.set_value("session", "completed", completion_recorded)
	var temp := save_path + ".tmp"
	save_error = journal.save(temp)
	if save_error == OK:
		if backup_source_valid and FileAccess.file_exists(save_path):
			DirAccess.copy_absolute(ProjectSettings.globalize_path(save_path), ProjectSettings.globalize_path(save_path + ".bak"))
		save_error = DirAccess.rename_absolute(ProjectSettings.globalize_path(temp), ProjectSettings.globalize_path(save_path))
		if save_error == OK: backup_source_valid = true

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_Z: _undo()
		elif event.keycode == KEY_H: _hint()
		else: super._unhandled_key_input(event)

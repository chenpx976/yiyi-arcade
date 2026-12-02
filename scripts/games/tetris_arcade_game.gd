class_name TetrisArcadeGame
extends ClassicGame

const MODES := ["马拉松", "40 行竞速", "两分钟挑战"]
var session = preload("res://scripts/games/tetris_session.gd").new()
var session_ready := false
var resumed := false
var save_clock := 0.0
var mode := 0
var elapsed := 0.0
var ground_clock := 0.0
var lock_resets := 0
var clear_clock := 0.0
var effect_clock := 0.0
var effect_duration := 0.0
var effect_title := ""
var effect_detail := ""
var drop_from := Vector2i.ZERO
var drop_to := Vector2i.ZERO
var drop_shape: Array[Vector2i] = []
var drop_kind := 0
var drop_clock := 0.0
var impact_clock := 0.0
var last_lock := 0
var last_spawn := 0
var repeat_direction := Vector2i.ZERO
var repeat_clock := 0.0
var repeat_button: Button
var hold_button: Button

func _ready() -> void:
	game_id = "tetris"
	super._ready()
	resumed = session.restore(self)
	session_ready = true
	_refresh()
	center.resized.connect(_fit_board.call_deferred)
	side.resized.connect(_fit_board.call_deferred)
	score_label.resized.connect(_fit_board.call_deferred)
	_fit_board.call_deferred()
	center.draw.connect(func():
		if has_meta("scene_palette"): return
		center.draw_style_box(ArcadeUI.style(Color("101c2c"), 20), Rect2(Vector2.ZERO, center.size)))
	instructions = LocaleText.text("填满横行即可消除。长按左右连续移动；旋转允许贴墙与贴地修正。落地后有 0.45 秒调整时间，每块最多重置 15 次。\n\n暂存每块可用一次，右侧预览接下来三块。慢落每格 1 分，落下每格 2 分；一次消除 1 / 2 / 3 / 4 行得 100 / 300 / 500 / 800 分，随速度等级倍增，连续消行和连续四行另有加分。\n\n屏幕按钮支持长按；键盘方向键移动、上键旋转、空格落下、C 暂存。手势：左右滑动移动，上滑旋转，下滑落下。")

func make_board() -> BoardCanvas:
	var result := TetrisArcadeBoard.new()
	result.game = self
	result.swiped.connect(_swipe)
	return result

func configure_controls() -> void:
	controls.columns = 4
	for item in [["←", Vector2i.LEFT], [LocaleText.text("慢落"), Vector2i.DOWN], ["→", Vector2i.RIGHT]]:
		var button := add_action(item[0], func(): pass)
		button.button_down.connect(_begin_repeat.bind(item[1], button))
		button.button_up.connect(_stop_repeat)
		button.mouse_exited.connect(func():
			if repeat_button == button: _stop_repeat()
		)
	add_action(LocaleText.text("旋转 ↻"), _rotate, true)
	hold_button = add_action(LocaleText.text("暂存"), _hold)
	start_button = add_action(LocaleText.text("开始"), _start)
	add_menu_action(LocaleText.text("挑战模式"), _mode_menu)
	add_action(LocaleText.text("落下 ↓"), _drop, true)
	for button in controls.get_children():
		button.custom_minimum_size.y = 48
		button.add_theme_font_size_override("font_size", 16)
		for state in ["normal", "hover", "pressed", "disabled"]:
			var style := button.get_theme_stylebox(state).duplicate() as StyleBox
			style.content_margin_left = 5
			style.content_margin_right = 5
			button.add_theme_stylebox_override(state, style)

func new_round() -> void:
	super.new_round()
	elapsed = 0
	ground_clock = 0
	lock_resets = 0
	clear_clock = 0
	effect_clock = 0
	drop_clock = 0
	impact_clock = 0
	last_lock = rules.lock_serial
	last_spawn = rules.spawn_serial
	_stop_repeat()
	resumed = false
	if session_ready: session.checkpoint(self)
	_refresh()

func _layout() -> void:
	super._layout()
	if is_instance_valid(status_label): status_label.hide()
	_stop_repeat()

func _fit_board() -> void:
	super._fit_board()
	if not is_instance_valid(board): return
	# The 10 x 20 well dictates width; wide tablets must not stretch cells.
	var extent := board.custom_minimum_size
	board.custom_minimum_size.x = minf(extent.x, maxf(220, extent.y * 0.76))

func speed_level() -> int:
	return 1 + rules.lines / 10

func _start() -> void:
	if round_over: return
	if running:
		pause_game()
		return
	running = true
	resumed = false
	_effect("READY", LocaleText.text(MODES[mode]), 0.75)
	_refresh()

func pause_game() -> void:
	_stop_repeat()
	session.checkpoint(self)
	super.pause_game()

func _can_act() -> bool:
	return not round_over and clear_clock <= 0 and not get_tree().paused

func _begin_repeat(direction: Vector2i, button: Button = null) -> void:
	_stop_repeat()
	repeat_direction = direction
	repeat_button = button
	repeat_clock = 0.24
	_direction(direction)

func _stop_repeat() -> void:
	repeat_direction = Vector2i.ZERO
	repeat_button = null
	repeat_clock = 0

func _direction(direction: Vector2i) -> void:
	if not _can_act(): return
	if not running: _start()
	var grounded: bool = not rules.fits(rules.piece, rules.origin + Vector2i.DOWN)
	if rules.move(direction):
		if direction == Vector2i.DOWN: rules.score += 1
		elif grounded and lock_resets < 15:
			ground_clock = 0
			lock_resets += 1
	_refresh()

func _rotate() -> void:
	if not _can_act(): return
	if not running: _start()
	var grounded: bool = not rules.fits(rules.piece, rules.origin + Vector2i.DOWN)
	if rules.rotate():
		if grounded and lock_resets < 15:
			ground_clock = 0
			lock_resets += 1
		sound("flip", 1.25)
	_refresh()

func _hold() -> void:
	if not _can_act(): return
	if not running: _start()
	if rules.hold():
		sound("flip", 0.85)
		_spawn_changed()
	_refresh()
	_check_end()

func _drop() -> void:
	if not _can_act(): return
	if not running: _start()
	drop_from = rules.origin
	drop_to = rules.ghost()
	drop_shape.assign(rules.piece)
	drop_kind = rules.kind
	drop_clock = 0.22
	rules.drop()
	_after_lock()
	_refresh()

func _spawn_changed() -> void:
	if last_spawn == rules.spawn_serial: return
	last_spawn = rules.spawn_serial
	fall_clock = 0
	ground_clock = 0
	lock_resets = 0

func _after_lock() -> void:
	if rules.lock_serial == last_lock: return
	last_lock = rules.lock_serial
	_spawn_changed()
	impact_clock = 0.16
	if rules.last_clear > 0:
		clear_clock = 0.38
		var titles := ["", LocaleText.text("单行消除"), LocaleText.text("双行消除"), LocaleText.text("三行消除"), LocaleText.text("四行全消")]
		_effect(titles[rules.last_clear], "+%d%s" % [rules.last_bonus, LocaleText.text(" · 连消 %d") % rules.combo if rules.combo > 0 else ""], 1.15)
		sound("match", minf(1.4, 1.0 + rules.combo * 0.06))
	else:
		sound("flip", 0.75)
	_refresh()

func _effect(title: String, detail: String, duration: float) -> void:
	effect_title = title
	effect_detail = detail
	effect_clock = duration
	effect_duration = duration

func _process(delta: float) -> void:
	if not is_instance_valid(board) or round_over: return
	var dt := minf(delta, 0.1)
	var animated := effect_clock > 0 or drop_clock > 0 or clear_clock > 0 or impact_clock > 0
	effect_clock = maxf(0, effect_clock - dt)
	drop_clock = maxf(0, drop_clock - dt)
	impact_clock = maxf(0, impact_clock - dt)
	if running:
		elapsed += dt
		save_clock += dt
		if save_clock >= 2.0:
			save_clock = 0
			session.checkpoint(self)
		if clear_clock > 0:
			clear_clock = maxf(0, clear_clock - dt)
		else:
			if repeat_direction != Vector2i.ZERO:
				repeat_clock -= dt
				if repeat_clock <= 0:
					_direction(repeat_direction)
					repeat_clock = 0.055
			_spawn_changed()
			fall_clock += dt
			var interval := maxf(0.075, 0.8 * pow(0.78, speed_level() - 1))
			if fall_clock >= interval:
				animated = true
				fall_clock -= interval
				rules.move(Vector2i.DOWN)
			if not rules.fits(rules.piece, rules.origin + Vector2i.DOWN):
				animated = true
				ground_clock += dt
				if ground_clock >= 0.45:
					rules._lock()
					_after_lock()
			elif lock_resets < 15: ground_clock = 0
	ui_clock += dt
	if ui_clock >= 0.1:
		animated = animated or running
		ui_clock = 0
		_refresh(false)
		_check_end()
	if animated: board.queue_redraw()

func _refresh(redraw: bool = true) -> void:
	if not is_instance_valid(score_label): return
	score_label.text = LocaleText.text("%s · %d 分 · %d 行") % [LocaleText.text(MODES[mode]), rules.score, rules.lines]
	if effect_clock > 0 and effect_title != "READY":
		score_label.text = effect_title + " · " + effect_detail
	score_label.add_theme_font_size_override("font_size", 16)
	status_label.text = ""
	start_button.text = LocaleText.text("暂停") if running else (LocaleText.text("继续") if resumed else LocaleText.text("开始"))
	hold_button.disabled = rules.hold_used or round_over
	if has_meta("scene_palette"): start_button.visible = not running and not round_over
	if redraw: board.queue_redraw()

func _check_end() -> void:
	if round_over or clear_clock > 0: return
	if (mode == 1 and rules.lines >= 40) or (mode == 2 and elapsed >= 120):
		rules.won = true
		rules.ended = true
	if not rules.ended: return
	_stop_repeat()
	session.record(self)
	finish(LocaleText.text("挑战完成") if rules.won else LocaleText.text("本局结束"), LocaleText.text("%s · 用时 %s\n%d 行 · 速度等级 %d") % [LocaleText.text(MODES[mode]), time_text(elapsed), rules.lines, speed_level()], rules.score, rules.won)

func show_finish(title: String, detail: String, serial: int) -> void:
	if serial != round_serial or not round_over or not is_inside_tree(): return
	GameMenu.result(self, title, detail + LocaleText.text("\n得分 %d\n%s") % [rules.score, session.record_text(mode)], new_round, back_requested.emit)

static func time_text(seconds: float) -> String:
	return "%02d:%02d" % [int(seconds) / 60, int(seconds) % 60]

func _mode_menu() -> void:
	_stop_repeat()
	var menu := GameMenu.open(self, LocaleText.text("选择模式"), LocaleText.text("切换模式会开始新的一局。"), new_round, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	# Mode selection needs only a way back and the three choices.
	for index in range(col.get_child_count() - 1, 2, -1): col.get_child(index).free()
	col.add_theme_constant_override("separation", 8)
	for selected_mode in range(3):
		var details := [LocaleText.text("每 10 行提速，挑战最高分"), LocaleText.text("用最短时间消除 40 行"), LocaleText.text("120 秒内争取更多分数")]
		col.add_child(ArcadeUI.button(LocaleText.text(MODES[selected_mode]) + "\n" + details[selected_mode] + "\n" + session.record_text(selected_mode), func():
			mode = selected_mode
			menu.close()
			new_round()
		))

func _unhandled_key_input(event: InputEvent) -> void:
	if event is not InputEventKey or event.echo: return
	var directions := {KEY_LEFT: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT, KEY_DOWN: Vector2i.DOWN}
	if event.keycode in directions:
		if event.pressed: _begin_repeat(directions[event.keycode])
		elif repeat_direction == directions[event.keycode]: _stop_repeat()
	elif event.pressed:
		match event.keycode:
			KEY_UP, KEY_X: _rotate()
			KEY_SPACE: _drop()
			KEY_C, KEY_SHIFT: _hold()
			_: return
	else: return
	get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_stop_repeat()
		if session_ready: session.checkpoint(self)

func _exit_tree() -> void:
	if session_ready: session.checkpoint(self)

func install_scene_actions() -> void:
	# The actual held-piece well is the touch target, including keyboard focus.
	hold_button.reparent(board)
	hold_button.text = ""
	hold_button.accessibility_name = LocaleText.text("暂存方块")
	hold_button.set_meta("scene_hotspot", true)
	for state in ["normal", "hover", "pressed", "disabled"]:
		hold_button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	board.scene_actions.append(hold_button)
	start_button.reparent(board)
	board.scene_actions.append(start_button)
	start_button.custom_minimum_size = Vector2(100,44)
	# Five frequent controls become a four-key row and a full-width hard drop.
	for button in controls.get_children():
		if button is Button and button.text == LocaleText.text("落下 ↓"): button.reparent(side)
	board.resized.connect(_fit_scene_actions.call_deferred)
	_fit_scene_actions.call_deferred()
	_refresh()

func _fit_scene_actions() -> void:
	if not has_meta("scene_palette") or board.size.x < 1 or board.size.y < 1: return
	var bounds: Vector2 = board.logical_size()
	var scale_factor := board.size / bounds
	var well: Rect2 = board.well()
	var sidebar := Rect2(well.end.x+14,well.position.y,400-well.end.x-26,well.size.y)
	var hold_top := sidebar.position.y + (170 if sidebar.size.y < 460 else 210)
	hold_button.size = Vector2(maxf(44,sidebar.size.x*scale_factor.x),maxf(44,55*scale_factor.y))
	hold_button.position = Vector2(sidebar.get_center().x*scale_factor.x-hold_button.size.x/2,(hold_top+44.5)*scale_factor.y-hold_button.size.y/2)
	start_button.size = Vector2(minf(160,well.size.x*scale_factor.x-12),44)
	start_button.position = (well.get_center()+Vector2(0,88))*scale_factor-start_button.size/2

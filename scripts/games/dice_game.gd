class_name DiceGame
extends ArcadeGame

const KNOCK = preload("res://assets/dice/knock.wav")

var count := 1
var values: Array[int] = [1]
var history: Array[String] = []
var detector := ShakeDetector.new()
var motion_enabled := true
var motion_seen := false
var elapsed := 0.0
var rolling := false
var has_result := false
var motion_active := true
var roll_button: Button
var count_button: Button
var motion_button: Button

func _ready() -> void:
	game_id = "dice"
	game_title = "摇骰子"
	instructions = "点一下骰子或“摇一次”即可投掷，可选择 1–3 颗骰子。骰子在骰盘内真实滚动、碰撞和弹跳，稳定后按朝上的那一面计点。\n手机、iPad 可通过来回晃动触发；摇动结束后先保持静止，再进行下一次。普通转屏不算摇骰子，动画中重复点按或摇晃不会重复投掷。\n设备不提供传感器时仍可点按。最近五次结果仅保留在本次游玩中。"
	super._ready()

func make_board() -> BoardCanvas:
	var result := DiceBoard.new()
	result.tapped.connect(func(point: Vector2):
		if result.hit(point):
			roll()
	)
	result.settled.connect(_settled)
	result.invalid_roll.connect(_invalid_roll)
	result.impact.connect(_impact_sound)
	return result

func configure_controls() -> void:
	roll_button = add_action("摇一次", roll, true)
	count_button = add_action("骰子：1 颗", _change_count)
	add_menu_action("最近五次结果", _show_history)
	motion_button = add_menu_action("摇晃触发：开", _toggle_motion)

func new_round() -> void:
	super.new_round()
	rolling = false
	has_result = false
	board.reset_dice(count)
	values.assign([])
	values.resize(count)
	values.fill(1)
	history.clear()
	detector.reset()
	_refresh()

func roll() -> void:
	if rolling or get_tree().paused:
		return
	rolling = true
	elapsed = 0
	board.throw_dice()
	detector.reset()
	roll_button.disabled = true
	count_button.disabled = true
	score_label.text = "好运正在路上…"
	status_label.text = "等待骰子落定"
	sound("flip", 0.85)

func _process(delta: float) -> void:
	if not is_instance_valid(board):
		return
	if rolling:
		elapsed += delta
		return
	if OS.has_feature("mobile") and motion_enabled and motion_active:
		sample_motion(Input.get_accelerometer(), Input.get_gyroscope(), delta)

func _settled(faces: Array[int]) -> void:
	if not rolling:
		return
	values.assign(faces)
	has_result = true
	rolling = false
	var marks: PackedStringArray = []
	for value in values:
		marks.append(str(value))
	history.push_front("+".join(marks) + "=" + str(total()))
	history.resize(mini(5, history.size()))
	detector.reset()
	sound("match")
	_refresh()

func _invalid_roll(reason: String) -> void:
	rolling = false
	has_result = false
	detector.reset()
	_refresh()
	status_label.text = reason

func sample_motion(acceleration: Vector3, gyro: Vector3, delta: float) -> void:
	if rolling or not motion_enabled or not motion_active or get_tree().paused:
		return
	if not motion_seen and (acceleration.length() > 0.1 or gyro.length() > 0.01):
		motion_seen = true
		_refresh()
	if detector.sample(acceleration, gyro, delta):
		roll()

func total() -> int:
	var sum := 0
	for value in values:
		sum += value
	return sum

func _refresh() -> void:
	board.values = values.duplicate()
	board.queue_redraw()
	roll_button.disabled = rolling
	count_button.disabled = rolling
	count_button.text = "骰子：%d 颗" % count
	motion_button.text = "摇晃触发：" + ("开" if motion_enabled else "关")
	score_label.text = "点骰子，试试手气" if not has_result else ("朝上点数：%d" if count == 1 else "朝上合计：%d") % total()
	status_label.text = "轻晃设备或点击骰子" if motion_seen and motion_enabled else ("点击骰子即可投掷 · 摇晃触发已关闭" if not motion_enabled else "点击骰子即可投掷 · 支持的移动设备可摇晃")
	if has_result and not history.is_empty():
		status_label.text = history[0] + " · 再点一次继续投掷"
	elif OS.has_feature("web"):
		status_label.text = "点骰子或下方按钮投掷 · 右下切换数量"
	best_label.text = "最近记录\n" + "  ·  ".join(history) if not history.is_empty() else "真实物理投掷 · 朝上一面计点"
	best_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if rolling:
		score_label.text = "好运正在路上…"
		status_label.text = "等待骰子落定"

func _change_count() -> void:
	if rolling:
		return
	has_result = false
	count = count % 3 + 1
	board.reset_dice(count)
	values.resize(count)
	values.fill(1)
	detector.reset()
	_refresh()

func _toggle_motion() -> void:
	motion_enabled = not motion_enabled
	detector.reset()
	_refresh()

func pause_game() -> void:
	detector.reset()
	super.pause_game()

func _layout() -> void:
	detector.reset()
	super._layout()
	if not is_instance_valid(board):
		return
	var portrait := size.y >= size.x or size.x < 600
	# Dice have their own rectangular stage; square puzzle limits waste this space.
	var dock := 230.0
	side.custom_minimum_size.x = 0 if portrait else dock
	board.custom_minimum_size = Vector2(size.x - 16 - (0.0 if portrait else dock + 12), maxf(220, size.y - (214 if portrait else 80)))

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		motion_active = false
		detector.reset()
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		motion_active = true
		detector.reset()

func _show_history() -> void:
	detector.reset()
	GameMenu.open(self, "最近五次结果", "还没有投掷记录" if history.is_empty() else "最近一次在最上方\n\n" + "\n".join(history), new_round, back_requested.emit)

func _impact_sound(strength: float) -> void:
	if muted:
		return
	audio.stream = KNOCK
	audio.volume_db = lerpf(-30, -13, strength)
	audio.pitch_scale = lerpf(0.85, 1.15, strength)
	audio.play()

func sound(kind: String = "flip", pitch: float = 1.0) -> void:
	audio.volume_db = -17
	super.sound(kind, pitch)

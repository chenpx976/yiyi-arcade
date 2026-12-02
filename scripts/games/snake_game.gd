class_name SnakeGame
extends ArcadeGame

var rules := SnakeRules.new()
var running := false
var clock := 0.0
var speed := 0.16
var start_button: Button

func _ready() -> void:
	game_id = "snake"
	game_title = LocaleText.text("贪吃蛇")
	tagline = LocaleText.text("ONE MORE BITE / 吃一口，再长大一点")
	instructions = LocaleText.text("滑动棋盘、轻点方向按钮或使用方向键控制小蛇。吃到果子得 10 分并长一节；撞墙或碰到自己即结束。不能直接掉头，可提前排队两次转向。\n按开始后才会移动，暂停会冻结小蛇。越吃越快；切换速度会重新开局。")
	super._ready()

func make_board() -> BoardCanvas:
	var result := SnakeBoard.new()
	result.rules = rules
	result.swiped.connect(_steer)
	return result

func configure_controls() -> void:
	controls.columns = 3
	controls.add_child(Control.new())
	add_action("↑", _steer.bind(Vector2i.UP))
	start_button = add_action(LocaleText.text("开始"), _start, true)
	for entry in [["←", Vector2i.LEFT], ["↓", Vector2i.DOWN], ["→", Vector2i.RIGHT]]:
		add_action(entry[0], _steer.bind(entry[1]))
	for button in controls.get_children():
		if button is Button:
			button.custom_minimum_size.y = 56
			if button != start_button: button.add_theme_font_size_override("font_size", 26)
	add_menu_action(LocaleText.text("选择速度"), _speed_menu)
	add_menu_action(LocaleText.text("切换边界规则"), _boundary_menu)

func new_round() -> void:
	game_id = "snake_wrap" if rules.wrap_edges else "snake"
	super.new_round()
	rules.start()
	running = false
	board.running = false
	clock = 0
	start_button.disabled = false
	start_button.text = LocaleText.text("开始")
	_refresh()

func _start() -> void:
	if round_over:
		return
	if running:
		pause_game()
		return
	running = true
	board.running = true
	start_button.text = LocaleText.text("暂停")
	status_label.text = LocaleText.text("轻扫转向，吃果子，别碰到自己。")

func _steer(direction: Vector2i) -> void:
	if round_over:
		return
	rules.steer(direction)
	if not running:
		_start()

func _process(delta: float) -> void:
	if not running or round_over:
		return
	clock += minf(delta, 0.1)
	var interval := maxf(0.065, speed - rules.score * 0.0003)
	if clock >= interval:
		clock -= interval
		if rules.step():
			sound("match", 1 + minf(0.4, rules.score * 0.002))
		_refresh()
		if rules.ended:
			running = false
			finish(LocaleText.text("整片果园都是你的！") if rules.won else LocaleText.text("小蛇休息一下"), LocaleText.text("得分 %d · 长度 %d\n提前转弯，给自己留出回旋空间。") % [rules.score, rules.body.size()], rules.score, rules.won)

func _refresh() -> void:
	game_id = "snake_wrap" if rules.wrap_edges else "snake"
	board.running = running
	start_button.text = LocaleText.text("暂停") if running else LocaleText.text("开始")
	score_label.text = LocaleText.text("%s · %d 分 · 长度 %d") % [LocaleText.text("穿墙") if rules.wrap_edges else LocaleText.text("经典"), rules.score, rules.body.size()]
	if not running:
		status_label.text = LocaleText.text("滑动即可出发；提前连续转向可以排队。")
	else:
		status_label.text = LocaleText.text("%.1f 格 / 秒 · 已排队 %d 次转向") % [1.0 / maxf(0.065, speed - rules.score * 0.0003), rules.queued.size()]
	board.queue_redraw()

func _speed_menu() -> void:
	var menu := GameMenu.open(self, LocaleText.text("选择速度"), LocaleText.text("选择后重新开始。每吃到一颗果子，小蛇会稍微加快。"), new_round, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	for setting in [[LocaleText.text("悠闲"), 0.20], [LocaleText.text("标准"), 0.16], [LocaleText.text("敏捷"), 0.11]]:
		col.add_child(ArcadeUI.button(setting[0], func():
			speed = setting[1]
			menu.close()
			new_round()
		))

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var keys := {KEY_LEFT: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT, KEY_UP: Vector2i.UP, KEY_DOWN: Vector2i.DOWN}
		if event.keycode in keys:
			_steer(keys[event.keycode])
			get_viewport().set_input_as_handled()

func _boundary_menu() -> void:
	var menu := GameMenu.open(self, LocaleText.text("边界规则"), LocaleText.text("经典模式撞墙结束；穿墙模式从另一侧出现，仍要避开身体。两种模式分别记录成绩，切换后重新开局。"), new_round, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	col.add_child(ArcadeUI.button(LocaleText.text("切换到") + (LocaleText.text("经典模式") if rules.wrap_edges else LocaleText.text("穿墙模式")), func():
		rules.wrap_edges = not rules.wrap_edges
		menu.close()
		new_round()
	))

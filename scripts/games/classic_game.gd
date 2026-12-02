class_name ClassicGame
extends ArcadeGame

const CATALOG := {
	"tetris": ["俄罗斯方块", "左右移动，旋转方块；填满一行就会消除。", "用左右按钮移动，点旋转调整形状，点落下立即放置。虚线轮廓是落点，下一个方块显示在右侧。填满横行即可消除，堆到顶端结束。先点开始，暂停和旋转设备都不会丢失对局。"],
	"bubble": ["泡泡龙", "瞄准同色泡泡，三个相连就消除。", "点击棋盘向该方向发射；也可拖动瞄准，松手发射。三个及以上同色相连消除，失去顶部连接的泡泡也会掉落。可以借两侧墙反弹。连续五次没有消除会增加两排，碰到警戒线结束。右下角可交换下一颗。"],
	"mole": ["打地鼠", "等地鼠冒头再点它，30 秒抓住 15 只！", "先点开始，再点冒出洞口的地鼠。每只基础 10 分，连续命中有奖励。漏掉或点空会重置连击，但不会扣分。30 秒为一局，抓住 15 只即可过关。暂停时计时也暂停。"],
	"breakout": ["打砖块", "左右拖动挡板，接住球，把砖块打光。", "点发球开始；在棋盘任意位置左右拖动控制底部挡板，也可使用左右按钮。球碰到砖块会消除，挡板不同位置会改变反弹方向。每局三颗球，漏接后需要重新发球。清空所有砖块过关。"],
	"sokoban": ["推箱子", "把所有木箱推到圆形标记上。", "滑动、方向键或方向按钮移动小兔。木箱只能推，不能拉，也不能同时推两个箱子。把每个箱子推到圆形目标上过关。可以无限撤销；提示会指出下一步。如果箱子被推到死角，请先撤销。八个精选关卡由浅入深。"],
	"link": ["连连看", "点两个相同图案，连线最多拐两次弯。", "依次点击两个相同图案。如果能用不穿过其他图案、最多转两次弯的线连接，就会消除。连线可以经过棋盘外围。消完过关；没有可消组合时自动洗牌，也可随时使用提示或洗牌。没有时间限制。"],
	"spot": ["找不同", "比较上下两幅图，点出不一样的地方。", "上下两幅果园图有几处不同。点任意一幅图中的不同物体即可圈出，两幅图会同时标记。已找到的不会重复计数，点错不扣分。找齐全部不同就过关，可以使用提示。"],
	"mines": ["扫雷", "数字表示周围八格里藏了几颗雷。", "点击翻开格子；数字表示周围八格的雷数。第一次点击及周围格子一定安全，空白区域会自动展开。切换标记模式，再点格子插旗或取消旗帜。翻开所有安全格即获胜，踩雷结束。提示会直接指出一个安全格；旗帜不是通关条件。"]
}
var rules: RefCounted
var level := 1
var running := false
var fall_clock := 0.0
var ui_clock := 0.0
var flag_mode := false
var hints: Array[int] = []
var hint_time := 0.0
var aim_point := Vector2(200, 150)
var feedback := ""
var feedback_time := 0.0
var start_button: Button
var special_button: Button

func _ready() -> void:
	game_title = LocaleText.text(CATALOG[game_id][0])
	instructions = LocaleText.text(CATALOG[game_id][2])
	match game_id:
		"tetris": rules = ClassicTetrisRules.new()
		"bubble": rules = ClassicBubbleRules.new()
		"mole": rules = ClassicMoleRules.new()
		"breakout": rules = ClassicBreakoutRules.new()
		"sokoban": rules = ClassicSokobanRules.new()
		"link": rules = ClassicLinkRules.new()
		"spot": rules = ClassicSpotRules.new()
		"mines": rules = ClassicMinesRules.new()
	super._ready()
	page.resized.connect(_fit_board.call_deferred)
	_fit_board.call_deferred()

func make_board() -> BoardCanvas:
	var result := ClassicBoard.new()
	result.game = self
	result.tapped.connect(_tap)
	result.dragged.connect(_drag)
	result.released.connect(_release)
	result.swiped.connect(_swipe)
	return result

func configure_controls() -> void:
	match game_id:
		"tetris":
			controls.columns = 3
			add_action("←", _direction.bind(Vector2i.LEFT))
			add_action(LocaleText.text("旋转"), _rotate)
			add_action("→", _direction.bind(Vector2i.RIGHT))
			start_button = add_action(LocaleText.text("开始"), _start, true)
			add_action(LocaleText.text("慢落"), _direction.bind(Vector2i.DOWN))
			add_action(LocaleText.text("落下"), _drop)
		"sokoban":
			controls.columns = 3
			add_action(LocaleText.text("撤销"), _undo)
			add_action("↑", _direction.bind(Vector2i.UP))
			add_action(LocaleText.text("提示"), _hint)
			add_action("←", _direction.bind(Vector2i.LEFT))
			add_action("↓", _direction.bind(Vector2i.DOWN))
			add_action("→", _direction.bind(Vector2i.RIGHT))
		"breakout":
			controls.columns = 3
			add_action("←", _direction.bind(Vector2i.LEFT))
			start_button = add_action(LocaleText.text("发球"), _start, true)
			add_action("→", _direction.bind(Vector2i.RIGHT))
		"mole": start_button = add_action(LocaleText.text("开始 · 30 秒"), _start, true)
		"bubble": add_action(LocaleText.text("交换泡泡"), _swap)
		"link":
			add_action(LocaleText.text("提示"), _hint)
			add_action(LocaleText.text("洗牌"), _shuffle)
		"spot": add_action(LocaleText.text("提示"), _hint)
		"mines":
			special_button = add_action(LocaleText.text("模式：翻开"), _toggle_flag, true)
			add_action(LocaleText.text("安全提示"), _hint)
	add_menu_action(LocaleText.text("选择关卡 / 难度"), _level_menu)

func new_round() -> void:
	super.new_round()
	rules.start(level)
	running = false
	fall_clock = 0
	ui_clock = 0
	hints.clear()
	hint_time = 0
	flag_mode = false
	feedback = ""
	feedback_time = 0
	aim_point = Vector2(200, 150)
	if is_instance_valid(start_button):
		start_button.disabled = false
		start_button.text = LocaleText.text("发球") if game_id == "breakout" else LocaleText.text("开始")
	if is_instance_valid(special_button): special_button.text = LocaleText.text("模式：翻开")
	_refresh()

func _layout() -> void:
	super._layout()
	if not is_instance_valid(board): return
	# Measure the real header and dock, including wrapped text and safe-area size.
	status_label.visible = size.y >= 600
	controls.columns = 1 if game_id in ["bubble", "mole", "spot"] else controls.columns
	var compact_sokoban := game_id == "sokoban" and size.y < 600
	if game_id == "sokoban":
		controls.columns = 6 if compact_sokoban else 3
		controls.add_theme_constant_override("h_separation", 4 if compact_sokoban else 8)
		for button in controls.get_children():
			button.add_theme_font_size_override("font_size", 14 if compact_sokoban else 17)
			button.custom_minimum_size.x = 44
			for state in ["normal", "hover", "pressed", "disabled", "focus"]:
				var style := button.get_theme_stylebox(state).duplicate() as StyleBox
				style.content_margin_left = 4 if compact_sokoban else 12
				style.content_margin_right = 4 if compact_sokoban else 12
				button.add_theme_stylebox_override(state, style)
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
	available -= maxf(0, visible_children - 1) * page.get_theme_constant("separation")
	if body.vertical:
		available -= side.get_combined_minimum_size().y + body.get_theme_constant("separation")
	var width := size.x - 16.0 - (0.0 if body.vertical else side.get_combined_minimum_size().x + body.get_theme_constant("separation"))
	# Square puzzles retain full-width touch cells; tall games use the remaining height.
	var min_aspect := 1.0 if game_id in ["sokoban", "link", "mines"] else 0.65
	width = minf(width, maxf(220, available / min_aspect))
	board.custom_minimum_size = Vector2(width, maxf(220, available))

func _start() -> void:
	if round_over: return
	match game_id:
		"tetris":
			if running:
				pause_game()
				return
			running = true
			start_button.text = LocaleText.text("暂停")
		"mole":
			rules.running = true
			running = true
			start_button.disabled = true
		"breakout": rules.launch()
	_refresh()

func _direction(direction: Vector2i) -> void:
	if round_over: return
	match game_id:
		"tetris":
			if not running: _start()
			rules.move(direction)
		"sokoban":
			if rules.move(direction):
				hints.clear()
				sound("flip")
				if rules.deadlocked(): _notice(LocaleText.text("箱子进了角落，点「撤销」再试试。"))
		"breakout": rules.aim(rules.paddle + direction.x * 32)
	_refresh()
	_check_end()

func _rotate() -> void:
	if round_over: return
	if not running: _start()
	rules.rotate()
	_refresh()

func _drop() -> void:
	if round_over: return
	if not running: _start()
	rules.drop()
	fall_clock = 0
	sound("flip")
	_refresh()
	_check_end()

func _swap() -> void:
	if round_over or rules.flying: return
	var previous: int = rules.current
	rules.current = rules.upcoming
	rules.upcoming = previous
	_refresh()

func _tap(point: Vector2) -> void:
	if round_over: return
	var index: int = board.index_at(point)
	match game_id:
		"bubble": rules.shoot(point * Vector2(400, 480))
		"breakout":
			rules.aim(point.x * 400)
			rules.launch()
		"mole":
			if rules.hit(index): sound("match", 1.0 + mini(rules.combo, 5) * 0.05)
		"sokoban":
			if index < 0: return
			var direction := Vector2i(index % 6 - rules.player % 6, index / 6 - rules.player / 6)
			if absi(direction.x) + absi(direction.y) == 1: _direction(direction)
		"link":
			if rules.select(index):
				sound("match")
				hints.clear()
				hint_time = 0.45
				if not rules.won and rules.hint().is_empty():
					rules.shuffle_remaining()
					_notice(LocaleText.text("没有可连接的组合，已自动洗牌。"))
		"spot":
			if rules.select(index):
				sound("match")
				hints.clear()
			else: _notice(LocaleText.text("仔细比较上下两幅图，不着急。"))
		"mines":
			if flag_mode: rules.flag(index)
			else: rules.reveal(index)
			hints.clear()
	_refresh()
	_check_end()

func _drag(point: Vector2) -> void:
	if round_over: return
	if game_id == "breakout": rules.aim(point.x * 400)
	elif game_id == "bubble": aim_point = point * Vector2(400, 480)
	board.queue_redraw()

func _release(point: Vector2) -> void:
	if round_over: return
	# A tap is handled by tapped; only a real drag fires here, exactly once.
	if game_id == "bubble" and board.moving:
		rules.shoot(point * Vector2(400, 480))
		_refresh()

func _swipe(direction: Vector2i) -> void:
	if game_id == "sokoban": _direction(direction)
	elif game_id == "tetris":
		if direction == Vector2i.UP: _rotate()
		elif direction == Vector2i.DOWN: _drop()
		else: _direction(direction)

func _undo() -> void:
	if round_over: return
	if rules.undo():
		hints.clear()
		feedback_time = 0
		_refresh()

func _shuffle() -> void:
	if round_over: return
	rules.shuffle_remaining()
	hints.clear()
	_notice(LocaleText.text("已重新排列，图案数量不变。"))
	_refresh()

func _toggle_flag() -> void:
	if round_over: return
	flag_mode = not flag_mode
	special_button.text = LocaleText.text("模式：插旗") if flag_mode else LocaleText.text("模式：翻开")
	_refresh()

func _hint() -> void:
	if round_over: return
	hints.clear()
	match game_id:
		"link": hints.assign(rules.hint())
		"spot", "mines":
			var index: int = rules.hint()
			if index >= 0: hints.append(index)
			if game_id == "mines":
				flag_mode = false
				special_button.text = LocaleText.text("模式：翻开")
				_notice(LocaleText.text("金色圈中的格子是安全的。"))
		"sokoban":
			var direction: Vector2i = rules.hint()
			if direction != Vector2i.ZERO:
				hints.append(rules.neighbor(rules.player, direction))
				_notice(LocaleText.text("朝金色圈移动一步。"))
			else: _notice(LocaleText.text("这个位置暂时无解，请撤销或重新开始。"))
	hint_time = 3
	_refresh()

func _notice(message: String) -> void:
	feedback = message
	feedback_time = 3

func _process(delta: float) -> void:
	if not is_instance_valid(board) or round_over: return
	var dt := minf(delta, 0.1)
	var animate := false
	match game_id:
		"tetris":
			if running:
				fall_clock += dt
				if fall_clock >= maxf(0.15, 0.95 - level * 0.08 - rules.lines * 0.015):
					fall_clock = 0
					rules.step()
					animate = true
		"bubble", "breakout":
			animate = rules.flying
			rules.step(dt)
		"mole":
			animate = rules.running
			rules.step(dt)
	if hint_time > 0:
		hint_time -= dt
		if hint_time <= 0:
			hints.clear()
			if game_id == "link": rules.path.clear()
			board.queue_redraw()
	if feedback_time > 0: feedback_time -= dt
	ui_clock += dt
	if animate: board.queue_redraw()
	if ui_clock >= 0.1:
		ui_clock = 0
		_refresh(false)
		_check_end()

func _refresh(redraw: bool = true) -> void:
	var detail := ""
	match game_id:
		"tetris": detail = LocaleText.text("%d 分 · 消除 %d 行") % [rules.score, rules.lines]
		"bubble": detail = LocaleText.text("%d 分 · 再 %d 次未消除加行") % [rules.score, 5 - rules.misses]
		"mole": detail = LocaleText.text("%d 秒 · %d / 15 只 · 连击 %d") % [ceili(rules.remaining), rules.hits, rules.combo]
		"breakout":
			detail = LocaleText.text("%d 分 · 余球 %d · 剩余 %d 块") % [rules.score, rules.lives, rules.bricks.size()]
			start_button.text = LocaleText.text("飞行中") if rules.flying else LocaleText.text("发球")
			start_button.disabled = rules.flying
		"sokoban": detail = LocaleText.text("%d 步 · %d 个箱子") % [rules.moves, rules.boxes.size()]
		"link": detail = LocaleText.text("剩余 %d 对") % ((rules.cells.size() - rules.cells.count(0)) / 2)
		"spot": detail = LocaleText.text("已找到 %d / %d 处") % [rules.found.size(), rules.differences.size()]
		"mines": detail = LocaleText.text("旗帜 %d / %d · 安全格 %d / %d") % [rules.flags.size(), rules.mine_count, rules.opened.size(), rules.width * rules.height - rules.mine_count]
	score_label.text = LocaleText.text("第 %d 关 · %s") % [level, detail]
	status_label.text = feedback if feedback_time > 0 else LocaleText.text(CATALOG[game_id][1])
	if game_id == "mines" and flag_mode and feedback_time <= 0: status_label.text = LocaleText.text("插旗模式：点格子标记；再点一次取消。")
	if redraw: board.queue_redraw()

func _check_end() -> void:
	if round_over: return
	var ended: bool = rules.won
	if game_id in ["tetris", "bubble", "mole", "breakout", "mines"]: ended = rules.ended
	if not ended: return
	var score := 100
	if game_id in ["tetris", "bubble", "mole", "breakout"]: score = rules.score
	elif game_id == "sokoban": score = maxi(10, 500 - rules.moves * 5)
	else: score = 100 * level if rules.won else 0
	finish(LocaleText.text("完成啦！") if rules.won else LocaleText.text("再试一次吧"), LocaleText.text("每次尝试，都会更熟练一点。"), score, rules.won)

func show_finish(title: String, detail: String, serial: int) -> void:
	if not is_inside_tree() or serial != round_serial or not round_over: return
	var next: bool = rules.won and level < 8
	var menu := GameMenu.result(self, title, detail + "\n" + score_label.text, func():
		if next: level = mini(8, level + 1)
		new_round()
	, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	col.get_child(3).text = LocaleText.text("下一关") if next else LocaleText.text("再来一局")
	if next: col.add_child(ArcadeUI.button(LocaleText.text("重玩这一关"), func():
		menu.close()
		new_round()
	))

func _level_menu() -> void:
	var menu := GameMenu.open(self, LocaleText.text("选择关卡"), LocaleText.text("选择后重新开局。先从第一关慢慢熟悉。"), new_round, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	for chosen in range(1, 9):
		col.add_child(ArcadeUI.button(LocaleText.text("第 %d 关%s") % [chosen, LocaleText.text(" · 当前") if chosen == level else ""], func():
			level = chosen
			menu.close()
			new_round()
		))

func _unhandled_key_input(event: InputEvent) -> void:
	if event is not InputEventKey or not event.pressed or event.echo: return
	var directions := {KEY_LEFT: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT, KEY_UP: Vector2i.UP, KEY_DOWN: Vector2i.DOWN}
	if event.keycode in directions:
		if game_id == "tetris" and event.keycode == KEY_UP: _rotate()
		elif game_id in ["tetris", "sokoban", "breakout"]: _direction(directions[event.keycode])
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_SPACE:
		if game_id == "tetris": _drop()
		elif game_id in ["breakout", "mole"]: _start()
		get_viewport().set_input_as_handled()

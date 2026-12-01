class_name LinkArcadeGame
extends ArcadeGame

const Rules = preload("res://scripts/rules/classic_link_rules.gd")
const Board = preload("res://scripts/ui/link_arcade_board.gd")
const MODES := ["静谧花园", "潮汐下落", "90 秒连消"]
const LAYOUTS := ["满庭", "回廊", "双岛"]
var rules := Rules.new()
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
var message := "寻找相同的珐琅标本"
var message_clock := 0.0
var begun := false
var pending_settle := false
var fall_clock := 0.0
var fall_origins := {}
var hint_button: Button

func _ready() -> void:
	game_id = "link"
	game_title = "连连看 · 珐琅花园"
	instructions = "点选两个相同标本，用最多两次转弯的空路径连接。路径可以绕到棋盘外侧。\n\n静谧花园没有时限；潮汐模式每次消除后标本向下滑落；90 秒挑战清空后自动续盘。满庭、回廊、双岛三种布局轮换，后期增加图案种类。\n\n4 秒内连续消除可累积连消，最高 8 层；基础 100 分，每层连消再加 25 分，每次转弯加 20 分。提示与手动洗牌会中断连消，无解自动洗牌不扣分。"
	super._ready()
	center.resized.connect(_fit_board)
	_fit_board()

func make_board() -> BoardCanvas:
	var result := Board.new()
	result.game = self
	result.tapped.connect(_tap)
	return result

func configure_controls() -> void:
	controls.columns = 2
	hint_button = add_action("寻路提示", _hint, true)
	add_action("重新排列", _shuffle)
	add_menu_action("玩法与布局", _mode_menu)

func new_round() -> void:
	super.new_round()
	score = 0
	combo = 0
	combo_clock = 0
	elapsed = 0
	begun = false
	_load_board()

func _load_board() -> void:
	rules.start_mode(mode, level)
	effect_clock = 0
	hint_clock = 0
	hints.clear()
	removed.clear()
	route.clear()
	pending_settle = false
	fall_clock = 0
	fall_origins.clear()
	message = MODES[mode] + " · " + LAYOUTS[rules.layout_id]
	message_clock = 3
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
	if round_over or fall_clock > 0 or pending_settle or get_tree().paused: return
	var index: int = board.index_at(at)
	if index < 0 or rules.cells[index] == 0: return
	begun = true
	var previous := rules.selected
	removed_kind = rules.cells[index]
	if rules.select(index):
		removed.assign([previous, index])
		route.assign(rules.path)
		combo = mini(8, combo + 1) if combo_clock > 0 else 1
		combo_clock = 4
		var turns := 0
		for j in range(1, route.size() - 1):
			if route[j] - route[j - 1] != route[j + 1] - route[j]: turns += 1
		var bonus := 100 + (combo - 1) * 25 + turns * 20
		score += bonus
		message = "%d 连消  +%d" % [combo, bonus]
		message_clock = 2
		effect_clock = 0.52
		pending_settle = true
		hints.clear()
		sound("match", 0.95 + combo * 0.055)
	elif previous >= 0 and previous != index:
		message = "路径被挡住了，试试绕外侧"
		message_clock = 2
		sound("flip", 0.8)
	_refresh()

func _hint() -> void:
	if round_over or fall_clock > 0 or pending_settle: return
	hints.assign(rules.hint())
	hint_clock = 3
	combo = 0
	combo_clock = 0
	message = "金色描边的两个标本可以相连"
	message_clock = 3
	_refresh()

func _shuffle() -> void:
	if round_over or fall_clock > 0 or pending_settle: return
	rules.shuffle_remaining()
	hints.clear()
	combo = 0
	combo_clock = 0
	message = "重新排列完成 · 数量保持不变"
	message_clock = 3
	_refresh()

func _process(delta: float) -> void:
	if not is_instance_valid(board) or round_over: return
	var dt := minf(delta, 0.1)
	if begun: elapsed += dt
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
			message = "发现死局，已自动重新排列"
			message_clock = 3
		if rules.won:
			if mode == 2:
				level += 1
				_load_board()
			else:
				finish("花园已点亮", "%s · 第 %d 庭\n%d 分 · 用时 %d 秒" % [MODES[mode], level, score, int(elapsed)], score, true)
	if mode == 2 and begun and elapsed >= 90:
		finish("连消挑战完成", "%d 分 · 到达第 %d 庭" % [score, level], score, true)
	_refresh()

func _refresh() -> void:
	if not is_instance_valid(score_label): return
	score_label.text = "%s · %d 分%s" % [MODES[mode], score, " · %ds" % maxi(0, ceili(90 - elapsed)) if mode == 2 else ""]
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
	col.get_child(3).text = "下一庭" if mode != 2 else "再挑战一次"

func _mode_menu() -> void:
	var menu := GameMenu.open(self, "玩法与布局", "选择玩法从第一庭开始；布局依次轮换。", new_round, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	for m in range(3):
		col.add_child(ArcadeUI.button(MODES[m], func():
			mode = m
			level = 1
			menu.close()
			new_round()
		))
	for l in range(3):
		col.add_child(ArcadeUI.button("布局 · " + LAYOUTS[l], func():
			level = l + 1
			menu.close()
			new_round()
		))

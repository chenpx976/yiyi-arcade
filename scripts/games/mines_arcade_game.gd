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

func _ready() -> void:
	game_id = "mines"
	game_title = "扫雷 · 海岸勘探"
	instructions = "数字表示周围八格的雷数。点按翻开，长按 0.45 秒或右键插旗；也可使用底部插旗模式。\n\n点已翻开的数字：旗数匹配时连开，错误旗帜可能触雷。首击及周围八格安全。拖动平移棋盘，＋／− 调整格子大小。\n\n辅助直接揭示一个安全格，明确标记辅助局，不计最佳成绩。"
	super._ready()
	center.resized.connect(_fit_board)
	_fit_board()

func make_board() -> BoardCanvas:
	field = MinesArcadeBoard.new()
	field.rules = rules
	field.chosen.connect(play)
	return field

func configure_controls() -> void:
	controls.columns = 3
	flag_button = add_action("翻开", func():
		flag_mode = not flag_mode
		flag_button.text = "插旗" if flag_mode else "翻开"
	)
	add_action("−", zoom.bind(-8))
	add_action("＋", zoom.bind(8))
	add_menu_action("初级 · 9×9 / 10 雷", _select_mode.bind(1))
	add_menu_action("中级 · 16×16 / 40 雷", _select_mode.bind(2))
	add_menu_action("揭示安全格（辅助）", _hint)

func _select_mode(value: int) -> void:
	mode = value
	new_round()

func new_round() -> void:
	super.new_round()
	rules.start(mode)
	elapsed = 0
	assisted = false
	flag_mode = false
	flag_button.text = "翻开"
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
	if get_tree().paused or rules.ended: return
	if flag or flag_mode: rules.flag(index)
	elif index in rules.opened: rules.chord(index)
	else: rules.reveal(index)
	_refresh()
	_check_result()

func _hint() -> void:
	if rules.ended: return
	assisted = true
	var index := rules.hint()
	if index >= 0:
		rules.reveal(index)
		field.offset = field.size / 2 - (Vector2(index % rules.width, index / rules.width) + Vector2.ONE * 0.5) * field.cell
		field.constrain()
	_refresh()
	_check_result()

func _check_result() -> void:
	if not rules.ended or round_over: return
	field.cancel_gesture()
	var result_score := maxi(1, 10000 * mode - int(elapsed) * 10) if rules.won and not assisted else 0
	finish("勘探完成" if rules.won else "触雷了", "%s · 用时 %02d:%02d%s" % ["初级" if mode == 1 else "中级", int(elapsed) / 60, int(elapsed) % 60, "\n辅助局 · 不计最佳成绩" if assisted else ""], result_score, rules.won)

func _process(dt: float) -> void:
	if rules.started and not rules.ended: elapsed += dt
	if int(elapsed) != displayed_second: _refresh()

func _refresh() -> void:
	if not is_instance_valid(score_label): return
	displayed_second = int(elapsed)
	score_label.text = "%d 雷待标记  ·  %02d:%02d" % [rules.mine_count - rules.flags.size(), int(elapsed) / 60, int(elapsed) % 60]
	status_label.text = "拖动探索 · 长按插旗" + (" · 辅助局" if assisted else "")
	field.queue_redraw()

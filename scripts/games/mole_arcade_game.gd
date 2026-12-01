class_name MoleArcadeGame
extends ArcadeGame

const Rules = preload("res://scripts/rules/classic_mole_rules.gd")
const Board = preload("res://scripts/ui/mole_arcade_board.gd")
var rules := Rules.new()
var start_button: Button

func _ready() -> void:
	game_id = "mole"
	game_title = "打地鼠 · 果园守卫"
	instructions = "三轮果园守卫，每轮18秒。完成目标数量后进入下一轮；第三轮达标即获胜。\n\n等地鼠露头再点：棕色10分，金色30分。连续每5只提升倍率，最高4倍。漏掉地鼠或点空会断连。第三轮出现头盔地鼠，需要点两次。\n\n第二轮起，带长耳朵和绿色围巾的是兔子，请放过它！误点扣25分并断连。暂停、转屏和调整窗口不会消耗时间。"
	super._ready()
	page.resized.connect(_fit.call_deferred)
	center.resized.connect(_fit.call_deferred)
	_fit.call_deferred()

func make_board() -> BoardCanvas:
	var result := Board.new()
	result.game = self
	result.tapped.connect(_tap)
	return result

func configure_controls() -> void:
	controls.columns = 1
	start_button = add_action("开始守卫", _start, true)

func new_round() -> void:
	super.new_round()
	rules.start()
	if is_instance_valid(board): board.reset_effects()
	_refresh()

func _start() -> void:
	if rules.intermission: rules.next_wave()
	elif rules.running: pause_game()
	else: rules.running = true
	_refresh()

func _layout() -> void:
	super._layout()
	if is_instance_valid(status_label): status_label.hide()
	_fit.call_deferred()

func _fit() -> void:
	if not is_instance_valid(board): return
	var margins := page.get_parent() as MarginContainer
	var available := size.y - margins.get_theme_constant("margin_top") - margins.get_theme_constant("margin_bottom")
	var count := 0
	for child in page.get_children():
		if child is Control and child.visible:
			count += 1
			if child != body: available -= child.size.y
	available -= maxi(0,count-1) * page.get_theme_constant("separation")
	if body.vertical: available -= side.get_combined_minimum_size().y + body.get_theme_constant("separation")
	board.custom_minimum_size = Vector2(minf(size.x - 16 - (0.0 if body.vertical else side.get_combined_minimum_size().x + body.get_theme_constant("separation")),650),maxf(220,available))

func _process(delta: float) -> void:
	if not is_instance_valid(board): return
	rules.step(delta)
	board.tick(delta)
	_refresh()
	if rules.ended and not round_over:
		finish("果园守住了！" if rules.won else "再练一轮？", "得分 %d · 最长连击 %d\n第 %d 轮命中 %d / %d" % [rules.score, rules.best_combo, rules.wave, rules.wave_hits, rules.quota], rules.score, rules.won)

func _tap(point: Vector2) -> void:
	if not rules.running or round_over: return
	var index: int = board.index_at(point)
	if index < 0: return
	rules.hit(index)
	board.impact(index, rules.last_result, rules.last_points)
	if rules.last_result in ["hit", "armor"]: sound("match", 1.0 + mini(10, rules.combo) * 0.035)
	elif rules.last_result == "rabbit": sound("miss")
	_refresh()

func _refresh() -> void:
	if not is_instance_valid(score_label): return
	score_label.text = "%04d 分   ·   连击 %d   ·   第 %d / 3 轮" % [rules.score, rules.combo, rules.wave]
	start_button.text = "下一轮 · %s" % ("小心兔子" if rules.wave == 1 else "头盔需点两次") if rules.intermission else ("暂停" if rules.running else "开始守卫")
	board.queue_redraw()

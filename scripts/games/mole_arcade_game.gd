class_name MoleArcadeGame
extends ArcadeGame

const CharacterStyle = preload("res://scripts/ui/game_character_style.gd")
const Rules = preload("res://scripts/rules/classic_mole_rules.gd")
const Board = preload("res://scripts/ui/mole_arcade_board.gd")
var rules := Rules.new()
var start_button: Button
var difficulty_choices: HBoxContainer
var difficulty_buttons: Array[Button] = []
var store = preload("res://scripts/rules/mole_progress_store.gd").new()
var initialized := false
var resumed := false
var save_clock := 0.0
var reward_recorded := false

func _ready() -> void:
	game_id = "mole"
	game_title = LocaleText.text("打地鼠 · 果园守卫")
	instructions = LocaleText.text("三轮果园守卫，每轮18秒。完成目标数量后进入下一轮；第三轮达标即获胜。\n\n等伙伴露头再点：普通目标10分，戴金冠的目标30分。连续每5只提升倍率，最高4倍。漏掉目标或点空会断连。第三轮出现头盔目标，需要点两次。\n\n第二轮起，带长耳朵和绿色围巾的是兔子，请放过它！误点扣25分并断连。暂停、转屏和调整窗口不会消耗时间。")
	super._ready()
	initialized = true
	if not store.data.session.is_empty():
		rules.restore(store.data.session)
		resumed = true
	_refresh()
	page.resized.connect(_fit.call_deferred)
	center.resized.connect(_fit.call_deferred)
	_fit.call_deferred()

func make_board() -> BoardCanvas:
	var result := Board.new()
	result.game = self
	result.tapped.connect(_tap)
	return result

func configure_controls() -> void:
	CharacterStyle.install_theme(self, func(enabled: bool): board.character_theme = enabled)
	add_menu_action(LocaleText.text("守卫手册与个人纪录"), _records)
	controls.columns = 1
	start_button = add_action(LocaleText.text("开始守卫"), _start, true)
	difficulty_choices = ArcadeUI.row(6)
	side.add_child(difficulty_choices)
	for index in range(Rules.DIFFICULTIES.size()):
		var button := ArcadeUI.button(LocaleText.text(Rules.DIFFICULTIES[index].name), _choose_difficulty.bind(index))
		button.toggle_mode = true
		button.custom_minimum_size.y = 44
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		difficulty_choices.add_child(button)
		difficulty_buttons.append(button)

func new_round() -> void:
	super.new_round()
	rules.start(rules.difficulty)
	resumed = false
	reward_recorded = false
	if initialized:
		store.data.session = {}
		store.save()
	if is_instance_valid(board): board.reset_effects()
	_refresh()

func _choose_difficulty(index: int) -> void:
	if rules.running or resumed or rules.hits > 0 or rules.wave > 1: return
	rules.start(index)
	_refresh()

func _start() -> void:
	resumed = false
	if rules.intermission:
		rules.next_wave()
		reward_recorded = false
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
	if (rules.intermission or rules.ended) and not reward_recorded:
		store.record(rules)
		reward_recorded = true
		_save_session()
	save_clock += delta
	if rules.running and save_clock >= 1.0:
		save_clock = 0.0
		_save_session()
	board.tick(delta)
	_refresh()
	if rules.ended and not round_over:
		finish(LocaleText.text("果园守住了！") if rules.won else LocaleText.text("再练一轮？"), LocaleText.text("得分 %d · 最长连击 %d\n第 %d 轮命中 %d / %d · %d 星\n逐轮最佳 %d / %d / %d 星") % [rules.score, rules.best_combo, rules.wave, rules.wave_hits, rules.quota, rules.wave_stars(), store.data.stars[0], store.data.stars[1], store.data.stars[2]], rules.score, rules.won)

func _tap(point: Vector2) -> void:
	if not rules.running or round_over: return
	var index: int = board.index_at(point)
	if index < 0: return
	rules.hit(index)
	if rules.last_result != "wait":
		board.impact(index, rules.last_result, rules.last_points)
	if rules.last_result in ["hit", "armor"]: sound("match", 1.0 + mini(10, rules.combo) * 0.035)
	elif rules.last_result == "rabbit": sound("miss")
	_refresh()

func _refresh() -> void:
	if not is_instance_valid(score_label): return
	difficulty_choices.visible = not rules.running and not rules.ended and not resumed and rules.wave == 1 and rules.hits == 0
	for index in range(difficulty_buttons.size()):
		difficulty_buttons[index].set_pressed_no_signal(index == rules.difficulty)
	score_label.text = LocaleText.text(Rules.DIFFICULTIES[rules.difficulty].name) + " · " + LocaleText.text("%04d 分   ·   连击 %d   ·   第 %d / 3 轮") % [rules.score, rules.combo, rules.wave]
	if has_meta("scene_palette"): start_button.visible = not rules.running and not rules.ended
	start_button.text = LocaleText.text("下一轮 · %s") % (LocaleText.text("小心兔子") if rules.wave == 1 else LocaleText.text("头盔需点两次")) if rules.intermission else (LocaleText.text("暂停") if rules.running else (LocaleText.text("继续守卫 · 已恢复") if resumed else LocaleText.text("开始守卫")))
	board.queue_redraw()

func _save_session() -> void:
	if get_meta("session_entry_pending", false): return
	if not initialized: return
	store.data.session = {} if rules.ended else rules.snapshot()
	store.save()

func _exit_tree() -> void:
	_save_session()

func pause_game() -> void:
	_save_session()
	super.pause_game()

func _records() -> void:
	GameMenu.open(self, LocaleText.text("守卫成长记录"), LocaleText.text("第一轮：认准金冠，练习连击\n第二轮：保护绿围巾兔子\n第三轮：敲掉头盔，再点一次\n\n每轮达标得一星；不误击兔子再得一星；\n无误击且超额命中3只获得三星。\n\n逐轮最佳：%d / %d / %d 星\n最长连击：%d") % [store.data.stars[0], store.data.stars[1], store.data.stars[2], store.data.best_combo], Callable(), Callable())

func install_scene_actions() -> void:
	difficulty_choices.reparent(board)
	board.scene_actions.append(difficulty_choices)
	start_button.reparent(board)
	board.scene_actions.append(start_button)
	board.resized.connect(_fit_scene_action)
	_fit_scene_action()
	_refresh()

func _fit_scene_action() -> void:
	if not has_meta("scene_palette"): return
	start_button.size = Vector2(minf(280,board.size.x-64),44)
	start_button.position = Vector2((board.size.x-start_button.size.x)/2,board.size.y*0.43+108)

	difficulty_choices.size = Vector2(minf(280, board.size.x - 64), 44)
	difficulty_choices.position = Vector2((board.size.x - difficulty_choices.size.x) / 2, board.size.y * 0.43 + 54)

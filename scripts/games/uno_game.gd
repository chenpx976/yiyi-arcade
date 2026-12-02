class_name UnoGame
extends Control

signal back_requested
const CARD_COLORS := [Color("dc503a"), Color("e5ac22"), Color("249b67"), Color("327ccb")]
var rules := UnoRules.new()
var page: VBoxContainer
var table_content: VBoxContainer
var hand_row: UnoHand
var table: UnoRoundTable
var hand_pages: HBoxContainer
var hand_page_label: Label
var hand_previous: Button
var hand_next: Button
var turn_label: Label
var status_label: Label
var color_picker: HBoxContainer
var draw_button: Button
var pass_button: Button
var selected_wild := -1
var ai_wait := 0.0
var compact := true
var narrow := false
var uno_button: Button
var result_shown := false
var profile := ArcadeProgress.new()
var audio: AudioStreamPlayer
var previous_status := ""
var setup_panel: Control
var difficulty_buttons: Array[Button] = []
var difficulty_detail: Label
var choosing_difficulty := true

func _ready() -> void:
	audio = AudioStreamPlayer.new()
	audio.stream = preload("res://assets/memory/flip.wav")
	audio.volume_db = -18
	add_child(audio)
	compact = size.x < 760
	narrow = size.x < 380
	page = ArcadeUI.play_page(self)
	ArcadeUI.play_heading(page, "UNO", pause_game)
	page.add_theme_constant_override("separation", 8)
	table = UnoRoundTable.new()
	table.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(table)
	table_content = ArcadeUI.column(8)
	table.add_child(table_content)
	turn_label = ArcadeUI.wrapped("", 17, ArcadeUI.INK)
	page.add_child(turn_label)
	hand_row = UnoHand.new()
	hand_row.name = "FanHand"
	hand_row.card_chosen.connect(_play)
	page.add_child(hand_row)
	hand_pages = ArcadeUI.row(8)
	hand_previous = ArcadeUI.button(LocaleText.text("上一组"), _hand_page.bind(-1))
	hand_next = ArcadeUI.button(LocaleText.text("下一组"), _hand_page.bind(1))
	hand_page_label = ArcadeUI.label("", 14)
	hand_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hand_page_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hand_page_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hand_pages.add_child(hand_previous)
	hand_pages.add_child(hand_page_label)
	hand_pages.add_child(hand_next)
	page.add_child(hand_pages)
	color_picker = ArcadeUI.row(6)
	page.add_child(color_picker)
	var actions := ArcadeUI.row(8)
	draw_button = ArcadeUI.button(LocaleText.text("抽一张牌"), _draw_card, true)
	pass_button = ArcadeUI.button(LocaleText.text("保留并跳过"), _pass)
	actions.add_child(draw_button)
	actions.add_child(pass_button)
	uno_button = ArcadeUI.button("UNO!", func():
		rules.declare_uno()
		refresh()
	)
	actions.add_child(uno_button)
	draw_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pass_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_child(actions)
	for button in actions.get_children():
		button.custom_minimum_size.y = 44
		button.custom_minimum_size.x = 44
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	resized.connect(_layout)
	rules.start()
	refresh()
	show_setup()

func _layout() -> void:
	var next_compact := size.x < 760
	var next_narrow := size.x < 380
	if is_instance_valid(table_content):
		compact = next_compact
		narrow = next_narrow
		refresh()

func _table_card_size() -> Vector2:
	var layers := mini(3, maxi(1, ceili(rules.hands[0].size() / 7.0)))
	var width := 100.0 if size.y >= 850 and layers == 1 else (76.0 if size.y >= 700 else 46.0)
	if selected_wild >= 0: width = minf(width, 64)
	width = minf(width, maxf(32, (size.x - 224) / 2.0))
	return Vector2(width, width * 1.5)

func restart() -> void:
	choosing_difficulty = false
	if is_instance_valid(setup_panel):
		setup_panel.hide()
		setup_panel.queue_free()
	rules.manual_uno = true
	rules.start()
	result_shown = false
	selected_wild = -1
	hand_row.page_index = 0
	ai_wait = 0.9
	page.show()
	refresh()

func _process(delta: float) -> void:
	if not choosing_difficulty and rules.winner == -1 and rules.turn != 0:
		ai_wait -= delta
		if ai_wait <= 0:
			rules.ai_step()
			ai_wait = 0.95
			refresh()

func refresh() -> void:
	hand_row.card_height = 132 if size.y >= 850 else (100 if size.y >= 700 else 74)
	hand_row.page_capacity = 21 if size.y >= 700 else 14
	page.add_theme_constant_override("separation", 8 if size.y >= 850 else 4)
	table_content.add_theme_constant_override("separation", 8 if size.y >= 850 else 4)
	for button in [hand_previous, hand_next]: button.custom_minimum_size = Vector2(44, 44)
	hand_previous.text = "‹" if narrow else LocaleText.text("上一组")
	hand_next.text = "›" if narrow else LocaleText.text("下一组")
	hand_previous.tooltip_text = LocaleText.text("上一组")
	hand_next.tooltip_text = LocaleText.text("下一组")
	uno_button.visible = rules.uno_pending == 0 or (rules.turn == 0 and rules.hands[0].size() == 2 and rules.winner == -1)
	uno_button.disabled = rules.uno_declared
	ArcadeUI.clear(table_content)
	var opponent_top := CenterContainer.new()
	opponent_top.add_child(_opponent_seat(2))
	table_content.add_child(opponent_top)
	var middle := ArcadeUI.row(6)
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	table_content.add_child(middle)
	var left := CenterContainer.new()
	left.add_child(_opponent_seat(1))
	middle.add_child(left)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.visible = not (selected_wild >= 0 and size.y < 650)
	middle.add_child(center)
	var right := CenterContainer.new()
	right.add_child(_opponent_seat(3))
	middle.add_child(right)
	var display := ArcadeUI.row(8 if compact else 32)
	center.add_child(display)
	var stack := ArcadeUI.column(5)
	var deck_card := UnoCard.new()
	deck_card.text = LocaleText.text("抽牌")
	deck_card.face_down = true
	deck_card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	deck_card.pressed.connect(_draw_card)
	deck_card.custom_minimum_size = _table_card_size()
	deck_card.disabled = rules.turn != 0 or rules.winner != -1 or rules.drawn_index >= 0 or selected_wild >= 0
	stack.add_child(deck_card)
	var deck_label := _pile_label(LocaleText.text("抽牌 · %d") % rules.deck.size())
	deck_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(deck_label)
	display.add_child(stack)
	var discard_col := ArcadeUI.column(5)
	var top: Dictionary = rules.discard.back()
	var top_panel := UnoCard.new()
	top_panel.card = top
	top_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	top_panel.text = _card_caption(top)
	top_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_panel.focus_mode = Control.FOCUS_NONE
	top_panel.custom_minimum_size = _table_card_size()
	discard_col.add_child(top_panel)
	if previous_status != rules.status:
		previous_status = rules.status
		_animate_card.call_deferred(top_panel)
		audio.play()
	var discard_label := _pile_label(LocaleText.text("当前牌"))
	discard_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	discard_col.add_child(discard_label)
	display.add_child(discard_col)
	var info := ArcadeUI.row(12)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	var color_chip := ArcadeUI.panel(CARD_COLORS[rules.current_color].darkened(0.2), 12)
	var chip_style := ArcadeUI.style(CARD_COLORS[rules.current_color].darkened(0.2), 12)
	chip_style.content_margin_left = 6 if narrow else 18
	chip_style.content_margin_right = 6 if narrow else 18
	chip_style.content_margin_top = 5
	chip_style.content_margin_bottom = 5
	color_chip.add_theme_stylebox_override("panel", chip_style)
	color_chip.add_child(ArcadeUI.label(LocaleText.text("当前 · ") + LocaleText.text(UnoRules.COLOR_NAMES[rules.current_color]), 15, Color.WHITE))
	info.add_child(color_chip)
	var direction_label := ArcadeUI.label((LocaleText.text("顺时针 →") if rules.direction == 1 else LocaleText.text("← 逆时针")) + " · " + LocaleText.text(UnoRules.DIFFICULTY_NAMES[rules.difficulty]), 14, ArcadeUI.GREEN)
	direction_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	direction_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	direction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var direction_style := ArcadeUI.style(ArcadeUI.BG, 8)
	direction_style.content_margin_left = 4
	direction_style.content_margin_right = 4
	direction_style.content_margin_top = 4
	direction_style.content_margin_bottom = 4
	direction_label.add_theme_stylebox_override("normal", direction_style)
	info.add_child(direction_label)
	table_content.add_child(info)
	status_label = ArcadeUI.label(rules.status, 14, ArcadeUI.GREEN)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.max_lines_visible = 2 if size.y < 700 else -1
	status_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	status_label.tooltip_text = rules.status
	status_label.clip_text = true
	table_content.add_child(status_label)
	if rules.winner != -1:
		turn_label.text = LocaleText.text("本局结束")
		if not result_shown:
			result_shown = true
			_finish_round.call_deferred()
	elif selected_wild >= 0:
		turn_label.text = LocaleText.text("选择你想要的颜色")
	else:
		turn_label.text = LocaleText.text("你的回合  ·  %d 张手牌") % rules.hands[0].size() if rules.turn == 0 else LocaleText.text("%s 正在思考…") % LocaleText.text(UnoRules.PLAYER_NAMES[rules.turn])
	if rules.turn == 0 and selected_wild < 0 and rules.winner == -1:
		var playable_count := 0
		for index in range(rules.hands[0].size()):
			if rules.can_play(index): playable_count += 1
		turn_label.text = LocaleText.text("你的手牌 · %d 张可出 · 点牌出牌") % playable_count if playable_count > 0 else LocaleText.text("暂无可出牌 · 点下方抽一张")
	ArcadeUI.clear(hand_row)
	for i in range(rules.hands[0].size()):
		var card: Dictionary = rules.hands[0][i]
		var b := UnoCard.new()
		b.card = card
		b.text = _card_caption(card)
		b.pressed.connect(_play.bind(i))
		b.show_corner = true
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var playable := rules.turn == 0 and rules.can_play(i) and selected_wild < 0
		b.playable = playable
		b.disabled = not playable
		b.tooltip_text = UnoRules.card_name(card) + (LocaleText.text(" · 点击出牌") if playable else LocaleText.text(" · 当前不可出"))
		hand_row.add_child(b)
	hand_row.arrange()
	hand_row.arrange.call_deferred()
	hand_pages.visible = rules.hands[0].size() > hand_row.page_capacity
	var pages := maxi(1, ceili(rules.hands[0].size() / float(hand_row.page_capacity)))
	hand_row.page_index = mini(hand_row.page_index, pages - 1)
	hand_page_label.text = LocaleText.text("%d/%d 组 · 共 %d 张") % [hand_row.page_index + 1, pages, rules.hands[0].size()]
	hand_previous.disabled = hand_row.page_index == 0
	hand_next.disabled = hand_row.page_index >= pages - 1
	draw_button.disabled = rules.turn != 0 or rules.winner != -1 or rules.drawn_index >= 0 or selected_wild >= 0
	draw_button.visible = selected_wild < 0
	pass_button.visible = selected_wild >= 0 or (rules.turn == 0 and rules.drawn_index >= 0)
	pass_button.text = LocaleText.text("取消换色") if selected_wild >= 0 else LocaleText.text("保留并跳过")
	ArcadeUI.clear(color_picker)
	color_picker.visible = selected_wild >= 0
	if selected_wild >= 0:
		for color in range(4):
			var choose := ArcadeUI.button(LocaleText.text(UnoRules.COLOR_NAMES[color]).left(1) if compact else LocaleText.text(UnoRules.COLOR_NAMES[color]), _choose_color.bind(color))
			ArcadeUI.paint_button(choose, CARD_COLORS[color])
			if compact:
				for state in ["normal", "hover", "pressed"]:
					var box := choose.get_theme_stylebox(state) as StyleBoxFlat
					box.content_margin_left = 12
					box.content_margin_right = 12
				choose.custom_minimum_size.x = 56
			choose.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			color_picker.add_child(choose)

func _play(index: int) -> void:
	if choosing_difficulty: return
	if rules.turn != 0 or not rules.can_play(index) or selected_wild >= 0:
		return
	if rules.hands[0][index].color == -1:
		selected_wild = index
	else:
		rules.play(index)
	ai_wait = 0.95
	refresh()

func _choose_color(color: int) -> void:
	if selected_wild >= 0:
		rules.play(selected_wild, color)
		selected_wild = -1
		ai_wait = 0.95
		refresh()

func _draw_card() -> void:
	if choosing_difficulty: return
	if rules.turn == 0 and selected_wild < 0:
		rules.draw_turn()
		ai_wait = 0.95
		refresh()

func _pass() -> void:
	if choosing_difficulty: return
	if selected_wild >= 0:
		selected_wild = -1
		refresh()
		return
	if rules.turn == 0:
		rules.pass_drawn()
		ai_wait = 0.95
		refresh()

func card_color(card: Dictionary) -> Color:
	return CARD_COLORS[card.color] if card.color >= 0 else Color("545768")

func _hand_page(change: int) -> void:
	hand_row.page_index += change
	refresh()

func pause_game() -> void:
	if choosing_difficulty: return
	hand_row.cancel_gesture()
	var menu := GameMenu.open(self, "UNO", LocaleText.text("匹配当前颜色、数字或功能出牌。反转改变方向；跳过、+2、+4 会跳过下一位。罚抽不叠加，+4 仅无同色手牌时可出，本版本不设质疑。\n抽到可出的牌可以出，也可以保留。剩一张时，在下一位行动前喊 UNO，否则罚抽两张。\n结算：数字按牌面，功能牌 20 分，万能牌 50 分。"), show_setup, back_requested.emit)

	menu.organize(str(menu.content.get_child(1).text))

func _finish_round() -> void:
	if not is_inside_tree() or rules.winner == -1:
		return
	var points := rules.round_points()
	profile.record("uno", points if rules.winner == 0 else 0, rules.winner == 0)
	GameMenu.result(self, LocaleText.text("你赢啦！") if rules.winner == 0 else (LocaleText.text("本局平局") if rules.winner == -2 else LocaleText.text("%s获胜") % LocaleText.text(UnoRules.PLAYER_NAMES[rules.winner])), LocaleText.text("本局赢家获得 %d 分\n来自其他玩家剩余手牌的点数。\n你的战绩：%d 胜 / %d 局 · 最高 %d 分") % [points, profile.value("uno", "wins"), profile.value("uno", "played"), profile.value("uno", "best_score")], show_setup, back_requested.emit)

func _animate_card(card: Control) -> void:
	if not is_instance_valid(card) or not card.is_inside_tree():
		return
	card.pivot_offset = card.size * 0.5
	card.scale = Vector2(0.85, 0.85)
	card.rotation = -0.10
	var tween := card.create_tween().set_parallel(true)
	tween.tween_property(card, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(card, "rotation", 0.0, 0.3)

func _card_caption(card: Dictionary) -> String:
	return UnoRules.symbol(card).replace("↺", LocaleText.text("反转")).replace("⊘", LocaleText.text("跳过"))

func _pile_label(caption: String) -> Label:
	var result := ArcadeUI.label(caption, 12 if narrow else 14, ArcadeUI.GREEN)
	var background := ArcadeUI.style(ArcadeUI.BG, 6)
	background.content_margin_left = 3
	background.content_margin_right = 3
	background.content_margin_top = 0
	background.content_margin_bottom = 0
	result.add_theme_stylebox_override("normal", background)
	return result

func _opponent_seat(player: int) -> PanelContainer:
	var active := rules.turn == player
	var panel := ArcadeUI.panel()
	panel.name = "Seat%d" % player
	var box := ArcadeUI.style(Color("356b52") if active else Color("234c40"), 12, Color("cfb776") if active else Color.TRANSPARENT)
	box.content_margin_left = 6
	box.content_margin_right = 6
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", box)
	var col := ArcadeUI.column(2)
	panel.add_child(col)
	if player == 2 and (size.y < 700 or rules.hands[0].size() > 14):
		col.add_child(ArcadeUI.label(LocaleText.text("%s · %d 张%s") % [LocaleText.text(UnoRules.PLAYER_NAMES[player]), rules.hands[player].size(), LocaleText.text(" · 出牌中") if active else ""], 14, Color("f9efd3")))
		return panel
	var title := ArcadeUI.label(LocaleText.text(UnoRules.PLAYER_NAMES[player]), 14, Color("f9efd3"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var count := ArcadeUI.label("UNO!" if rules.hands[player].size() == 1 else LocaleText.text("%d 张") % rules.hands[player].size(), 14, Color("d2ddc7"))
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(count)
	if size.y >= 700:
		var back := UnoCard.new()
		back.face_down = true
		back.disabled = true
		back.custom_minimum_size = Vector2(24, 36)
		back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(back)
	var state := ArcadeUI.label(LocaleText.text("出牌中") if active else LocaleText.text("等待"), 12, Color("f9efd3") if active else Color("a6b8ab"))
	state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	state.visible = size.y >= 700
	col.add_child(state)
	return panel

func show_setup() -> void:
	choosing_difficulty = true
	hand_row.cancel_gesture()
	page.hide()
	if is_instance_valid(setup_panel):
		remove_child(setup_panel)
		setup_panel.queue_free()
	setup_panel = Control.new()
	setup_panel.name = "DifficultySetup"
	add_child(setup_panel)
	setup_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color("f5e6dc")
	setup_panel.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scroll := preload("res://scripts/ui/menu_scroll.gd").new()
	setup_panel.add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 12
	scroll.offset_bottom = -8
	scroll.scroll_deadzone = 12
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var panel := ArcadeUI.panel(Color("fff5eb"), 24)
	panel.custom_minimum_size.x = minf(420, size.x - 32)
	center.add_child(panel)
	setup_panel.resized.connect(func(): panel.custom_minimum_size.x = minf(420, size.x - 32))
	var col := ArcadeUI.column(8)
	panel.add_child(col)
	var title := ArcadeUI.label(LocaleText.text("UNO · 四人牌局"), 22, Color("a54c43"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	col.add_child(ArcadeUI.wrapped(LocaleText.text("你 + 3 位电脑玩家，每人 7 张牌。"), 15))
	col.add_child(ArcadeUI.wrapped(LocaleText.text("选择对手难度"), 18))
	difficulty_buttons.clear()
	for level in range(3):
		var button := ArcadeUI.button("", _select_difficulty.bind(level))
		button.name = "Difficulty%d" % level
		button.custom_minimum_size.y = 44
		col.add_child(button)
		difficulty_buttons.append(button)
	difficulty_detail = ArcadeUI.wrapped("", 14)
	col.add_child(difficulty_detail)
	var start_button := ArcadeUI.button(LocaleText.text("开始四人对局"), restart, true)
	start_button.name = "StartUno"
	col.add_child(start_button)
	col.add_child(ArcadeUI.button(LocaleText.text("返回游戏列表"), back_requested.emit))
	ArcadeUI.paint_button(start_button, Color("a54c43"))
	_select_difficulty(rules.difficulty)

func _select_difficulty(level: int) -> void:
	rules.difficulty = level as UnoRules.Difficulty
	for index in range(difficulty_buttons.size()):
		difficulty_buttons[index].text = ("●  " if index == level else "○  ") + LocaleText.text(UnoRules.DIFFICULTY_NAMES[index]) + (LocaleText.text(" · 默认") if index == UnoRules.Difficulty.MEDIUM else "")
		ArcadeUI.paint_button(difficulty_buttons[index], Color("a54c43") if index == level else Color("8b7768"))
	if has_node("GameAtmosphere"): get_node("GameAtmosphere").apply_chrome(self)
	difficulty_detail.text = [LocaleText.text("轻松练习：电脑随机选择可出的牌。"), LocaleText.text("均衡挑战：电脑整理颜色，合理保留万能牌。"), LocaleText.text("策略挑战：电脑观察剩余牌数，用功能牌拦截对手。")][level]

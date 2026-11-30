class_name UnoGame
extends Control

signal back_requested
const CARD_COLORS := [Color("dc503a"), Color("e5ac22"), Color("249b67"), Color("327ccb")]
var rules := UnoRules.new()
var page: VBoxContainer
var table_content: VBoxContainer
var hand_row: HBoxContainer
var turn_label: Label
var status_label: Label
var color_picker: HBoxContainer
var draw_button: Button
var pass_button: Button
var selected_wild := -1
var ai_wait := 0.0
var compact := true
var narrow := false
var hand_scroll: ScrollContainer
var action_hint: Label
var hand_touch := -1
var hand_touch_start := Vector2.ZERO
var hand_scroll_start := 0
var hand_dragged := false
var hand_touch_card := -1
var suppress_mouse_until := 0
var uno_button: Button
var result_shown := false
var profile := ArcadeProgress.new()
var audio: AudioStreamPlayer
var previous_status := ""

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
	var table := ArcadeUI.panel(Color("173f35"), 26)
	var felt := ArcadeUI.style(Color("173f35"), 26, Color("bda46b"))
	felt.set_border_width_all(2)
	felt.content_margin_left = 12
	felt.content_margin_right = 12
	table.add_theme_stylebox_override("panel", felt)
	table.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(table)
	table_content = ArcadeUI.column(8)
	table.add_child(table_content)
	turn_label = ArcadeUI.wrapped("", 17, ArcadeUI.INK)
	page.add_child(turn_label)
	hand_scroll = ScrollContainer.new()
	hand_scroll.name = "HandScroll"
	hand_scroll.custom_minimum_size.y = 128
	hand_scroll.scroll_deadzone = 12
	hand_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(hand_scroll)
	hand_row = ArcadeUI.row(10)
	hand_scroll.add_child(hand_row)
	color_picker = ArcadeUI.row(6)
	page.add_child(color_picker)
	var actions := ArcadeUI.row(8)
	draw_button = ArcadeUI.button("抽一张牌", _draw_card, true)
	pass_button = ArcadeUI.button("保留并跳过", _pass)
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
	action_hint = ArcadeUI.wrapped("左右滑动查看手牌，轻点亮起的牌出牌。", 13)
	action_hint.hide()
	page.add_child(action_hint)

	resized.connect(_layout)
	restart()

func _layout() -> void:
	hand_touch = -1
	hand_touch_card = -1
	var next_compact := size.x < 760
	var next_narrow := size.x < 380
	if is_instance_valid(table_content):
		compact = next_compact
		narrow = next_narrow
		refresh()

func _table_card_size() -> Vector2:
	var available_height := size.y - (620 if selected_wild >= 0 else 550)
	var width := minf((size.x - 76) / 2.0, available_height / 1.5)
	width = clampf(width, 60, 210)
	return Vector2(width, width * 1.5)

func restart() -> void:
	rules.manual_uno = true
	rules.start()
	result_shown = false
	selected_wild = -1
	ai_wait = 0.9
	refresh()

func _process(delta: float) -> void:
	if rules.winner == -1 and rules.turn != 0:
		ai_wait -= delta
		if ai_wait <= 0:
			rules.ai_step()
			ai_wait = 0.95
			refresh()

func refresh() -> void:
	hand_scroll.custom_minimum_size.y = 152 if compact and size.y >= 700 else (128 if compact else 176)
	hand_touch = -1
	hand_touch_card = -1
	uno_button.visible = rules.uno_pending == 0 or (rules.turn == 0 and rules.hands[0].size() == 2 and rules.winner == -1)
	uno_button.disabled = rules.uno_declared
	ArcadeUI.clear(table_content)
	var opponents := ArcadeUI.row(8)
	for player in [1, 2]:
		var active: bool = rules.turn == player
		var p := ArcadeUI.panel(Color("356b52") if active else Color("234c40"), 14)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var padding := ArcadeUI.style(Color("356b52") if active else Color("234c40"), 14, Color("cfb776") if active else Color.TRANSPARENT)
		padding.content_margin_left = 10
		padding.content_margin_right = 10
		padding.content_margin_top = 8
		padding.content_margin_bottom = 8
		p.add_theme_stylebox_override("panel", padding)
		var row := ArcadeUI.row(7)
		p.add_child(row)
		var back := UnoCard.new()
		back.face_down = true
		back.disabled = true
		back.visible = size.y >= 650
		back.custom_minimum_size = Vector2(26, 39)
		row.add_child(back)
		var names := ArcadeUI.column(0)
		names.add_child(ArcadeUI.label(UnoRules.PLAYER_NAMES[player] + (" · 出牌中" if active else "") if size.y >= 650 else "%s · %d 张" % [UnoRules.PLAYER_NAMES[player], rules.hands[player].size()], 14, Color("f9efd3")))
		if size.y >= 650:
			names.add_child(ArcadeUI.label("UNO!" if rules.hands[player].size() == 1 else "%d 张手牌" % rules.hands[player].size(), 14, Color("d2ddc7")))
		row.add_child(names)
		opponents.add_child(p)
	table_content.add_child(opponents)
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.visible = not (selected_wild >= 0 and size.y < 650)
	table_content.add_child(center)
	var display := ArcadeUI.row(16 if compact else 32)
	center.add_child(display)
	var stack := ArcadeUI.column(5)
	var deck_card := UnoCard.new()
	deck_card.text = "抽牌"
	deck_card.face_down = true
	deck_card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	deck_card.pressed.connect(_draw_card)
	deck_card.custom_minimum_size = _table_card_size()
	deck_card.disabled = rules.turn != 0 or rules.winner != -1 or rules.drawn_index >= 0 or selected_wild >= 0
	stack.add_child(deck_card)
	var deck_label := ArcadeUI.label("抽牌 · %d" % rules.deck.size(), 14, Color("e7dbb8"))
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
	var discard_label := ArcadeUI.label("当前牌", 14, Color("e7dbb8"))
	discard_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	discard_col.add_child(discard_label)
	display.add_child(discard_col)
	var info := ArcadeUI.row(12)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	var color_chip := ArcadeUI.panel(CARD_COLORS[rules.current_color].darkened(0.2), 12)
	var chip_style := ArcadeUI.style(CARD_COLORS[rules.current_color].darkened(0.2), 12)
	chip_style.content_margin_top = 5
	chip_style.content_margin_bottom = 5
	color_chip.add_theme_stylebox_override("panel", chip_style)
	color_chip.add_child(ArcadeUI.label("当前 · " + UnoRules.COLOR_NAMES[rules.current_color], 15, Color.WHITE))
	info.add_child(color_chip)
	info.add_child(ArcadeUI.label("顺时针 →" if rules.direction == 1 else "← 逆时针", 14, Color("e7dbb8")))
	table_content.add_child(info)
	status_label = ArcadeUI.label(rules.status, 14, Color("d2ddc7"))
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	table_content.add_child(status_label)
	if rules.winner != -1:
		turn_label.text = "本局结束"
		if not result_shown:
			result_shown = true
			_finish_round.call_deferred()
	elif selected_wild >= 0:
		turn_label.text = "选择你想要的颜色"
	else:
		turn_label.text = "你的回合  ·  %d 张手牌" % rules.hands[0].size() if rules.turn == 0 else "%s 正在思考…" % UnoRules.PLAYER_NAMES[rules.turn]
	if rules.turn == 0 and selected_wild < 0 and rules.winner == -1:
		var playable_count := 0
		for index in range(rules.hands[0].size()):
			if rules.can_play(index): playable_count += 1
		turn_label.text = "你的回合 · 可出 %d 张 · 左右滑动手牌" % playable_count if playable_count > 0 else "暂无可出牌 · 点下方抽一张"
	var previous_scroll := hand_scroll.scroll_horizontal
	ArcadeUI.clear(hand_row)
	for i in range(rules.hands[0].size()):
		var card: Dictionary = rules.hands[0][i]
		var b := UnoCard.new()
		b.card = card
		b.text = _card_caption(card)
		b.pressed.connect(_play.bind(i))
		var card_height := 138.0 if compact and size.y >= 700 else (112.0 if compact else 160.0)
		b.custom_minimum_size = Vector2(card_height / 1.5, card_height)
		var playable := rules.turn == 0 and rules.can_play(i) and selected_wild < 0
		b.playable = playable
		b.disabled = not playable
		b.tooltip_text = UnoRules.card_name(card) + (" · 点击出牌" if playable else " · 当前不可出")
		hand_row.add_child(b)
	hand_scroll.set_deferred("scroll_horizontal", previous_scroll)
	draw_button.disabled = rules.turn != 0 or rules.winner != -1 or rules.drawn_index >= 0 or selected_wild >= 0
	draw_button.visible = selected_wild < 0
	pass_button.visible = selected_wild >= 0 or (rules.turn == 0 and rules.drawn_index >= 0)
	pass_button.text = "取消换色" if selected_wild >= 0 else "保留并跳过"
	ArcadeUI.clear(color_picker)
	color_picker.visible = selected_wild >= 0
	if selected_wild >= 0:
		for color in range(4):
			var choose := ArcadeUI.button(UnoRules.COLOR_NAMES[color].left(1) if compact else UnoRules.COLOR_NAMES[color], _choose_color.bind(color))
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
	if rules.turn == 0 and selected_wild < 0:
		rules.draw_turn()
		ai_wait = 0.95
		refresh()

func _pass() -> void:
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

func _input(event: InputEvent) -> void:
	if not is_instance_valid(hand_scroll) or not is_visible_in_tree():
		return
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouse):
		return
	var local: Vector2 = hand_scroll.get_global_transform_with_canvas().affine_inverse() * event.position
	var inside := Rect2(Vector2.ZERO, hand_scroll.size).has_point(local)
	if event is InputEventMouse:
		if event.device == -1 and (hand_touch >= 0 or (inside and Time.get_ticks_msec() < suppress_mouse_until)):
			get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		if event.pressed and inside and hand_touch == -1:
			hand_touch = event.index
			hand_touch_start = local
			hand_scroll_start = hand_scroll.scroll_horizontal
			hand_dragged = false
			hand_touch_card = _card_at(event.position)
			get_viewport().set_input_as_handled()
		elif not event.pressed and event.index == hand_touch:
			hand_touch = -1
			suppress_mouse_until = Time.get_ticks_msec() + 500
			var tapped := hand_touch_card
			hand_touch_card = -1
			get_viewport().set_input_as_handled()
			if not hand_dragged and not event.canceled and inside and tapped >= 0 and tapped == _card_at(event.position):
				_play(tapped)
	elif event is InputEventScreenDrag and event.index == hand_touch:
		var delta := local - hand_touch_start
		if delta.length() >= 12:
			hand_dragged = true
		if hand_dragged:
			hand_scroll.scroll_horizontal = hand_scroll_start - int(delta.x)
		get_viewport().set_input_as_handled()

func _card_at(point: Vector2) -> int:
	for card in hand_row.get_children():
		if card.get_global_rect().has_point(point):
			return card.get_index()
	return -1

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		hand_touch = -1
		hand_touch_card = -1

func pause_game() -> void:
	GameMenu.open(self, "UNO", "匹配当前颜色、数字或功能出牌。反转改变方向；跳过、+2、+4 会跳过下一位。罚抽不叠加，+4 仅无同色手牌时可出，本版本不设质疑。\n抽到可出的牌可以出，也可以保留。剩一张时，在下一位行动前喊 UNO，否则罚抽两张。\n结算：数字按牌面，功能牌 20 分，万能牌 50 分。", restart, back_requested.emit)

func _finish_round() -> void:
	if not is_inside_tree() or rules.winner == -1:
		return
	var points := rules.round_points()
	profile.record("uno", points if rules.winner == 0 else 0, rules.winner == 0)
	GameMenu.result(self, "你赢啦！" if rules.winner == 0 else ("本局平局" if rules.winner == -2 else UnoRules.PLAYER_NAMES[rules.winner] + "获胜"), "本局赢家获得 %d 分\n来自其他玩家剩余手牌的点数。\n你的战绩：%d 胜 / %d 局 · 最高 %d 分" % [points, profile.value("uno", "wins"), profile.value("uno", "played"), profile.value("uno", "best_score")], restart, back_requested.emit)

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
	return UnoRules.symbol(card).replace("↺", "反转").replace("⊘", "跳过")

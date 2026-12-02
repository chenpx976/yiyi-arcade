class_name MemoryGame
extends Control

signal back_requested

const SOUNDS := {
	"flip": preload("res://assets/memory/flip.wav"),
	"match": preload("res://assets/memory/match.wav"),
	"miss": preload("res://assets/memory/miss.wav"),
	"win": preload("res://assets/memory/win.wav")
}
const BROWN := Color("64472e")
const GOLD := Color("c88535")
const DIFFICULTIES := ["简单", "普通", "困难"]
const PREVIEW_TIMINGS := [Vector3(1.8, 0.28, 0.25), Vector3(1.35, 0.21, 0.20), Vector3(1.0, 0.16, 0.15)]
var difficulty := 0
var round_difficulty := 0
var deck: Array[int] = []
var matched: Array[int] = []
var opened: Array[int] = []
# Cards in a decided pair animate independently of the next selection.
var resolving: Array[int] = []
var cards: Array[MemoryCard] = []
var moves := 0
var elapsed := 0.0
var started := false
var has_flipped := false
var locked := false
var generation := 0
var score := 0
var displayed_score := 0
var combo := 0
var best_combo := 0
var muted := false
var pair_count := 8
var time_limit := 0.0
var round_over := false
var result_recorded := false
var campaign_enabled := false
var level_id := 1
var spec: Dictionary = {}
var journey: MemoryCampaignStore
var resume_data: Dictionary = {}
var save_clock := 0.0
var preview_done := false
var profile := ArcadeProgress.new()
var moves_label: Label
var timer_label: Label
var progress_label: Label
var message: Label
var target_portrait: TextureRect
var score_label: Label
var stats: HBoxContainer
var play_column: VBoxContainer
var rewards: HBoxContainer
var combo_label: Label
var content: BoxContainer
var sidebar: PanelContainer
var quest_title: Label
var quest_subtitle: Label
var grid: GridContainer
var progress: ProgressBar
var effects: MemoryEffects
var audio: AudioStreamPlayer
var modal: Control
var preview_tween: Tween
var intro_tween: Tween
var score_tween: Tween
var progress_tween: Tween
var feedback_tween: Tween
var feedback_audio: AudioStreamPlayer

func _ready() -> void:
	journey = MemoryCampaignStore.new()
	difficulty = journey.preview_difficulty()
	if campaign_enabled:
		resume_data = journey.saved_round()
		level_id = resume_data.get("level", journey.unlocked_level())
	restart()

func restart() -> void:
	round_difficulty = difficulty
	if campaign_enabled:
		spec = MemoryLevels.level(level_id)
		pair_count = spec.pairs
		time_limit = spec.time_limit
	preview_done = false
	generation += 1
	round_over = false
	result_recorded = false
	for tween in [intro_tween, preview_tween, score_tween, progress_tween, feedback_tween]:
		if is_instance_valid(tween):
			tween.kill()
	deck.clear()
	matched.clear()
	opened.clear()
	resolving.clear()
	cards.clear()
	moves = 0
	elapsed = 0.0
	started = false
	has_flipped = false
	locked = true
	score = 0
	combo = 0
	best_combo = 0
	modal = null
	if not campaign_enabled:
		for value in MonsterCatalog.sample(pair_count):
			deck.append(value)
			deck.append(value)
		deck.shuffle()
	if campaign_enabled:
		if resume_data.is_empty():
			deck = MemoryLevels.make_deck(spec)
		else:
			deck.assign(resume_data.deck)
			MemoryLevels.set_round_roles(spec, deck)
			matched.assign(resume_data.matched)
			moves = resume_data.moves
			elapsed = resume_data.elapsed
			score = resume_data.score
			combo = resume_data.combo
			best_combo = resume_data.best_combo
			# Replay the welcome preview only if the player has never turned a card.
			has_flipped = resume_data.get("has_flipped", false) or elapsed > 0 or moves > 0
			preview_done = has_flipped
			resume_data = {}
		# Persist the new layout before dealing/preview, including immediate exits.
		if not get_meta("session_entry_pending", false): journey.save_round(_round_snapshot())
	displayed_score = score
	_build_ui()
	for i in range(cards.size()):
		cards[i].deal(i * 0.025)
	intro_tween = create_tween()
	intro_tween.tween_interval(maxf(0.78, (cards.size() - 1) * 0.025 + 0.4))
	var round_id := generation
	intro_tween.tween_callback(func():
		_begin_round(round_id)
	)

func _paper(color: Color = Color("fff3d7"), radius: int = 18) -> PanelContainer:
	var panel := PanelContainer.new()
	var box := ArcadeUI.style(color, radius, Color("cba36b"))
	box.set_border_width_all(2)
	box.shadow_color = Color(0.27, 0.18, 0.09, 0.15)
	box.shadow_offset = Vector2(0, 4)
	box.shadow_size = 2
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 10
	box.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", box)
	return panel

func _build_ui() -> void:
	ArcadeUI.clear(self)
	var local_theme := ArcadeUI.make_theme()
	for state in ["normal", "hover", "pressed"]:
		local_theme.set_stylebox(state, "Button", ArcadeUI.style(Color("fff1cd") if state == "normal" else Color("ffe4aa"), 14, Color("caa36c")))
		local_theme.set_color("font_" + ("color" if state == "normal" else state + "_color"), "Button", BROWN)
	theme = local_theme
	var background := TextureRect.new()
	background.texture = preload("res://assets/memory/forest.png")
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	audio = AudioStreamPlayer.new()
	audio.volume_db = -13
	add_child(audio)
	feedback_audio = AudioStreamPlayer.new()
	feedback_audio.volume_db = -15
	add_child(feedback_audio)
	var page := ArcadeUI.play_page(self)
	play_column = page
	page.add_theme_constant_override("separation", 8)
	var nav := ArcadeUI.play_heading(page, LocaleText.text("记忆大挑战"), pause_game)
	var caption := nav.get_node("NavigationTitle")
	nav.remove_child(caption)
	caption.queue_free()
	var mode := ArcadeUI.button(mode_name() + LocaleText.text(" · 关卡"), choose_mode)
	mode.name = "ChapterNavigation"
	mode.add_theme_font_size_override("font_size", 15)
	mode.custom_minimum_size.y = 44
	mode.clip_text = true
	ArcadeUI.paint_button(mode, Color("f7f7f1"), ArcadeUI.INK)
	nav.add_child(ArcadeUI.expand(mode))
	nav.move_child(mode, 1)
	stats = ArcadeUI.row(8)
	moves_label = ArcadeUI.label(LocaleText.text("尝试 00"), 14, BROWN)
	timer_label = ArcadeUI.label(LocaleText.text("用时 00:00"), 14, BROWN)
	progress_label = ArcadeUI.label(LocaleText.text("伙伴 0 / %d") % pair_count, 14, BROWN)
	for label in [moves_label, timer_label, progress_label]:
		var tile := _paper(Color("234a40"), 14)
		label.add_theme_color_override("font_color", Color("fff3d7"))
		var tile_style := tile.get_theme_stylebox("panel") as StyleBoxFlat
		tile_style.content_margin_top = 5
		tile_style.content_margin_bottom = 5
		tile_style.content_margin_left = 6
		tile_style.content_margin_right = 6
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tile.add_child(label)
		stats.add_child(tile)
	page.add_child(stats)
	content = BoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(content)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(center)
	var board_color: Color = spec.color.darkened(0.63) if campaign_enabled else Color("183f39")
	var board := _paper(board_color, 20)
	var board_style := board.get_theme_stylebox("panel") as StyleBoxFlat
	board_style.border_color = Color("9b956c")
	board_style.set_border_width_all(2)
	board_style.shadow_color = Color(0.03, 0.12, 0.1, 0.45)
	board_style.shadow_offset = Vector2(0, 5)
	center.add_child(board)
	grid = GridContainer.new()
	grid.columns = spec.columns if campaign_enabled else 4
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 7)
	board.add_child(grid)
	for i in range(deck.size()):
		var card := MemoryCard.new()
		card.creature = deck[i]
		card.name = "Card_%d" % i
		card.tooltip_text = LocaleText.text("翻开第 %d 张伙伴卡") % (i + 1)
		card.pressed.connect(flip.bind(i))
		card.disabled = true
		cards.append(card)
		if campaign_enabled:
			card.back_color = spec.color
			card.chapter = spec.chapter
		grid.add_child(card)
		if i in matched:
			card.face_up = true
			card.found = true
	sidebar = _paper()
	sidebar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sidebar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	content.add_child(sidebar)
	var notes := ArcadeUI.column(5)
	sidebar.add_child(notes)
	quest_title = ArcadeUI.wrapped(LocaleText.text("森林伙伴集结令"), 24, BROWN)
	quest_subtitle = ArcadeUI.wrapped(LocaleText.text("找到 %d 对伙伴，点亮记忆之星。连续配对可以获得额外积分！") % pair_count, 15, BROWN)
	notes.add_child(quest_title)
	notes.add_child(quest_subtitle)
	rewards = ArcadeUI.row(8)
	score_label = ArcadeUI.label(LocaleText.text("积分  0"), 17, BROWN)
	rewards.add_child(ArcadeUI.expand(score_label))
	combo_label = ArcadeUI.label(LocaleText.text("等待连击"), 14, GOLD)
	rewards.add_child(combo_label)
	notes.add_child(rewards)
	progress = ProgressBar.new()
	progress.max_value = pair_count
	progress.show_percentage = false
	progress.custom_minimum_size.y = 8
	progress.add_theme_stylebox_override("background", ArcadeUI.style(Color("e6d5b4"), 4))
	progress.add_theme_stylebox_override("fill", ArcadeUI.style(Color("caa34d"), 4))
	# Progress bars should not inherit the roomy panel content margins.
	for state in ["background", "fill"]:
		var box := progress.get_theme_stylebox(state) as StyleBoxFlat
		box.content_margin_top = 0
		box.content_margin_bottom = 0
		box.content_margin_left = 0
		box.content_margin_right = 0
	notes.add_child(progress)
	message = ArcadeUI.wrapped(LocaleText.text("正在发牌…小伙伴们准备出发！"), 13, BROWN)
	message.custom_minimum_size.y = 20
	var objective_row := ArcadeUI.row(6)
	target_portrait = TextureRect.new()
	target_portrait.custom_minimum_size = Vector2(26, 26)
	target_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	target_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	target_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	target_portrait.visible = campaign_enabled and spec.ordered
	objective_row.add_child(target_portrait)
	objective_row.add_child(ArcadeUI.expand(message))
	notes.add_child(objective_row)
	effects = MemoryEffects.new()
	effects.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(effects)
	if not resized.is_connected(_layout):
		resized.connect(_layout)
	_layout()

func _layout() -> void:
	if not is_instance_valid(content):
		return
	var tablet := size.x >= 600 and size.y >= 600
	var landscape := size.x > size.y
	var short_screen := size.y < 700
	var dense := not tablet and deck.size() >= 28
	var grid_gap := 4 if dense and short_screen else 7
	play_column.add_theme_constant_override("separation", 4 if dense else 8)
	for tile in stats.get_children():
		var tile_style := tile.get_theme_stylebox("panel") as StyleBoxFlat
		tile_style.content_margin_top = 0 if dense else 5
		tile_style.content_margin_bottom = 0 if dense else 5
		(tile.get_child(0) as Label).add_theme_font_size_override("font_size", 14)
	var board_style := grid.get_parent().get_theme_stylebox("panel") as StyleBoxFlat
	board_style.content_margin_top = 6 if dense else 10
	board_style.content_margin_bottom = 6 if dense else 10
	grid.add_theme_constant_override("h_separation", grid_gap)
	grid.add_theme_constant_override("v_separation", grid_gap)
	rewards.visible = not dense
	progress.visible = not dense
	message.add_theme_font_size_override("font_size", 14)
	var footer_style := sidebar.get_theme_stylebox("panel") as StyleBoxFlat
	footer_style.content_margin_top = 6 if dense else 10
	footer_style.content_margin_bottom = 6 if dense else 10
	content.vertical = true
	content.add_theme_constant_override("separation", 6 if dense else (8 if short_screen else 14))
	quest_title.hide()
	quest_subtitle.hide()
	sidebar.custom_minimum_size.x = 0
	var margins := get_node("PageScroll/PageMargins") as MarginContainer
	margins.add_theme_constant_override("margin_top", 60)
	margins.add_theme_constant_override("margin_bottom", 4 if dense else (6 if short_screen else 12))
	# Only complete rectangular grids. Wider cards on narrow portrait screens
	# keep dense boards usable without sacrificing rows or minimum touch size.
	var maximum_ratio := 1.0 if tablet and landscape else 2.2
	var grid_height := maxf(100, size.y - (144 if dense else (214 if short_screen else (228 if tablet else 234))))
	var cell := 58.0
	var card_height := 58.0
	grid.columns = 4
	var best_area := -1.0
	for columns in range(2, deck.size() + 1):
		if deck.size() % columns != 0: continue
		if tablet and landscape and deck.size() == 16 and columns != 8: continue
		var rows := deck.size() / columns
		var available_width := (size.x - 40 - (columns - 1) * grid_gap) / columns
		var available_height := (grid_height - (rows - 1) * grid_gap) / rows
		var width := minf(available_width, available_height * maximum_ratio)
		var height := minf(available_height, width / 0.55)
		if width < 44 or height < 44: continue
		var area := width * height * (1.0 - 0.35 * absf(width / height - 0.85))
		if area > best_area:
			best_area = area
			grid.columns = columns
			cell = width
			card_height = height
	for card in cards:
		card.custom_minimum_size = Vector2(cell, card_height)
	if is_instance_valid(modal) and modal.has_node("Center/Result"):
		var panel: PanelContainer = modal.get_node("Center/Result")
		panel.custom_minimum_size.x = minf(340, size.x - 40)

func _process(delta: float) -> void:
	if started and not round_over and matched.size() < deck.size():
		elapsed += delta
		save_clock += delta
		if save_clock > 5 and not locked:
			save_clock = 0
			_save_round()
		var shown := maxi(0, ceili(time_limit - elapsed)) if time_limit > 0 else int(elapsed)
		timer_label.text = (LocaleText.text("剩余") if time_limit > 0 else LocaleText.text("用时")) + " %02d:%02d" % [shown / 60, shown % 60]
		if time_limit > 0 and elapsed >= time_limit:
			locked = true
			generation += 1
			_show_result(false)

func _play_sound(which: String, pitch: float = 1.0) -> void:
	if muted:
		return
	var voice := audio if which == "flip" else feedback_audio
	voice.stream = SOUNDS[which]
	voice.pitch_scale = pitch
	voice.play()

func flip(index: int) -> void:
	if round_over or locked or _sealed(index) or index < 0 or index >= deck.size() or index in matched or index in opened or index in resolving:
		return
	var first_flip := not has_flipped
	started = true
	has_flipped = true
	opened.append(index)
	cards[index].disabled = true
	cards[index].turn_over(true)
	_play_sound("flip", 1.0 if opened.size() == 1 else 1.12)
	if opened.size() < 2:
		if first_flip: _save_round()
		return
	var a := opened[0]
	var b := opened[1]
	opened.clear()
	resolving.append_array([a, b])
	moves += 1
	moves_label.text = LocaleText.text("尝试 %02d") % moves
	# Commit in tap order, before animation: combos, ordered targets and saves
	# must never depend on which pair's tween finishes first.
	var success: bool = deck[a] == deck[b] and (not campaign_enabled or not spec.ordered or deck[a] == MemoryLevels.order_for(spec)[matched.size() / 2])
	if success:
		matched.append_array([a, b])
		combo += 1
		best_combo = maxi(combo, best_combo)
		var points := 100 + (combo - 1) * 50
		var previous_score := displayed_score
		score += points
		combo_label.text = LocaleText.text("%d 连击！") % combo if combo > 1 else LocaleText.text("配对成功！")
		progress_label.text = LocaleText.text("伙伴 %d / %d") % [matched.size() / 2, pair_count]
		if is_instance_valid(score_tween): score_tween.kill()
		score_tween = create_tween()
		score_tween.tween_method(func(value: int):
			displayed_score = value
			score_label.text = LocaleText.text("积分  %d") % value
		, previous_score, score, 0.22)
		if is_instance_valid(progress_tween): progress_tween.kill()
		progress_tween = create_tween()
		progress_tween.tween_property(progress, "value", matched.size() / 2.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_match_feedback(points)
	else:
		combo = 0
		combo_label.text = LocaleText.text("连击重置")
		if is_instance_valid(feedback_tween): feedback_tween.kill()
		message.modulate = Color.WHITE
		message.text = _objective() if campaign_enabled and spec.ordered else LocaleText.text("记住位置，继续找下一对")
	_animate_pair(a, b, success, combo, generation)
	var won := matched.size() == deck.size()
	var exhausted: bool = campaign_enabled and spec.move_limit > 0 and moves >= spec.move_limit
	if won or exhausted:
		locked = true
		if campaign_enabled: _record_campaign_result(won)
		if won: message.text = LocaleText.text("全部找到啦！森林伙伴集结成功！")
		_finish_round(won, generation)
	_refresh_cards()
	_save_round()

func _animate_pair(a: int, b: int, success: bool, pair_combo: int, round_id: int) -> void:
	await get_tree().create_timer(MemoryCard.FLIP_SECONDS + 0.02, false).timeout
	if not _current(round_id): return
	if success:
		cards[a].celebrate()
		cards[b].celebrate()
		_play_sound("match", 1 + minf(pair_combo - 1, 5) * 0.06)
	else:
		cards[a].mismatch()
		cards[b].mismatch()
		_play_sound("miss")
		await get_tree().create_timer(0.4, false).timeout
		if not _current(round_id): return
		cards[a].turn_over(false)
		cards[b].turn_over(false)
		await get_tree().create_timer(MemoryCard.FLIP_SECONDS + 0.02, false).timeout
		if not _current(round_id): return
	resolving.erase(a)
	resolving.erase(b)
	_refresh_cards()

func _finish_round(won: bool, round_id: int) -> void:
	await get_tree().create_timer(MemoryCard.FLIP_SECONDS + 0.67, false).timeout
	if _current(round_id): _show_result(won)

func _refresh_cards() -> void:
	for i in range(cards.size()):
		cards[i].disabled = locked or round_over or i in matched or i in opened or i in resolving or _sealed(i)
		cards[i].sealed = _sealed(i)
		cards[i].queue_redraw()

func _match_feedback(points: int) -> void:
	if round_over: return
	if is_instance_valid(feedback_tween): feedback_tween.kill()
	# Ordered rounds always keep the next target visible; feedback stays off the board.
	message.text = _objective() if campaign_enabled and spec.ordered else (LocaleText.text("配对成功 +%d") % points if combo == 1 else LocaleText.text("%d 连击！ +%d") % [combo, points])
	message.modulate = Color("d4edb5")
	feedback_tween = create_tween()
	feedback_tween.tween_property(message, "modulate", Color.WHITE, 0.24)
	feedback_tween.tween_interval(0.65)
	var round_id := generation
	feedback_tween.tween_callback(func():
		if _current(round_id) and not round_over and not locked:
			message.text = _objective() if campaign_enabled else LocaleText.text("帮伙伴找到另一半。")
	)

func _current(round_id: int) -> bool:
	return is_inside_tree() and generation == round_id and not round_over

func _unlock() -> void:
	locked = false
	_refresh_cards()
	if campaign_enabled:
		message.text = _objective()
		_save_round()

func _show_result(won: bool = true) -> void:
	if campaign_enabled:
		_campaign_result(won)
		return
	if is_instance_valid(modal):
		return
	round_over = true
	profile.record("memory_" + mode_name(), score, won, ceili(elapsed), moves)
	_play_sound("win" if won else "miss")
	effects.burst(global_position + size * Vector2(0.25, 0.4), 55, true)
	effects.burst(global_position + size * Vector2(0.75, 0.4), 55, true)
	modal = Control.new()
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(modal)
	var shade := ColorRect.new()
	shade.color = Color(0.13, 0.22, 0.15, 0.5)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.add_child(shade)
	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal.add_child(center)
	var panel := _paper(Color("fff2d2"), 24)
	panel.name = "Result"
	panel.custom_minimum_size.x = minf(340, size.x - 40)
	center.add_child(panel)
	var col := ArcadeUI.column(14)
	panel.add_child(col)
	var stars := (3 if moves <= pair_count * 1.5 else (2 if moves <= pair_count * 2.5 else 1)) if won else 0
	var stars_label := ArcadeUI.label("★".repeat(stars) + "☆".repeat(3 - stars), 42, GOLD)
	stars_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(stars_label)
	var headline := ArcadeUI.label(LocaleText.text("伙伴集结！") if won else LocaleText.text("时间到啦"), 30, BROWN)
	headline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(headline)
	var detail := ArcadeUI.wrapped(LocaleText.text("%d 次尝试 · %d 秒 · 最高 %d 连击") % [moves, int(elapsed), best_combo], 15, BROWN)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(detail)
	col.add_child(ArcadeUI.wrapped(LocaleText.text("本模式最高 %d 分 · 最少 %d 次") % [profile.value("memory_" + mode_name(), "best_score"), profile.value("memory_" + mode_name(), "best_moves")], 13, BROWN))
	var result_score := ArcadeUI.label("0", 42, Color("658346"))
	result_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(result_score)
	col.add_child(ArcadeUI.button(LocaleText.text("再闯一次  ↗"), restart, true))
	col.add_child(ArcadeUI.button(LocaleText.text("返回游戏列表"), back_requested.emit))
	_animate_result.call_deferred(panel, result_score, stars_label)

func _animate_result(panel: Control, result_score: Label, stars_label: Label) -> void:
	if not is_instance_valid(panel):
		return
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2.ONE * 0.75
	panel.modulate.a = 0
	var tween := panel.create_tween()
	tween.tween_property(panel, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(panel, "modulate:a", 1.0, 0.2)
	tween.tween_method(func(value: int): result_score.text = LocaleText.text("%d 分") % value, 0, score, 0.7)
	stars_label.modulate.a = 0
	tween.parallel().tween_property(stars_label, "modulate:a", 1.0, 0.5)

func mode_name() -> String:
	if campaign_enabled: return "%03d · %s" % [level_id, LocaleText.text(MemoryLevels.CHAPTER_NAMES[spec.chapter])]
	return LocaleText.text("限时挑战") if time_limit > 0 else (LocaleText.text("轻松入门") if pair_count == 6 else LocaleText.text("经典森林"))

func pause_game() -> void:
	if campaign_enabled:
		_save_round()
		var menu := GameMenu.open(self, LocaleText.text("第 %03d 关") % level_id, MemoryLevels.description(spec), restart, back_requested.emit)
		var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
		_add_sound_option(menu)
		col.add_child(ArcadeUI.button(LocaleText.text("章节地图"), func():
			menu.close()
			choose_mode()
		))
		return
	_add_sound_option(GameMenu.open(self, LocaleText.text("记忆大挑战"), LocaleText.text("翻开两张相同伙伴即可配对。连续成功可增加积分，失误会中断连击。\n当前：") + mode_name() + LocaleText.text("\n暂停期间计时与翻牌动画都会停止。"), restart, back_requested.emit))

func _add_sound_option(menu: GameMenu) -> void:
	menu.organize(str(menu.content.get_child(1).text))
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	col.add_child(ArcadeUI.wrapped(LocaleText.text("观察难度 · 当前选择从下一局或重新开局生效"), 13))
	var choices := HBoxContainer.new()
	choices.add_theme_constant_override("separation", 8)
	col.add_child(choices)
	var group := ButtonGroup.new()
	for index in range(DIFFICULTIES.size()):
		var choice := ArcadeUI.button(LocaleText.text(DIFFICULTIES[index]), func():
			difficulty = index
			journey.set_preview_difficulty(index)
		)
		choice.toggle_mode = true
		choice.button_group = group
		choice.button_pressed = difficulty == index
		choice.add_theme_stylebox_override("pressed", ArcadeUI.style(Color("24775d"), 14))
		choice.add_theme_color_override("font_pressed_color", Color.WHITE)
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choices.add_child(choice)
	col.add_child(ArcadeUI.button(LocaleText.text("音效：") + (LocaleText.text("关") if muted else LocaleText.text("开")), func():
		muted = not muted
		if muted:
			audio.stop()
			feedback_audio.stop()
		menu.close()
	))

func choose_mode() -> void:
	if campaign_enabled:
		_save_round()
		MemoryJourneyMenu.open_map(self)
		return
	var menu := GameMenu.open(self, LocaleText.text("选择冒险"), LocaleText.text("切换模式会开始新一局。经典模式不计时；挑战模式从第一次翻牌开始倒计时。"), restart, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	for setting in [[LocaleText.text("轻松入门 · 6 对"), 6, 0.0], [LocaleText.text("经典森林 · 8 对"), 8, 0.0], [LocaleText.text("限时挑战 · 8 对 / 60 秒"), 8, 60.0]]:
		var option := ArcadeUI.button(setting[0], func():
			pair_count = setting[1]
			time_limit = setting[2]
			menu.close()
			restart()
		)
		col.add_child(option)
		col.move_child(option, 2)

func start_level(id: int) -> void:
	if id < 1 or id > journey.unlocked_level(): return
	level_id = id
	resume_data = {}
	restart()

func opening_preview_spacing() -> float:
	# Reference: MapleSchool BV1tp421R7yN, opening sweep at 00:26–00:32.
	# Keep the readable band narrow even on a 32-card board.
	var timings: Vector3 = PREVIEW_TIMINGS[round_difficulty]
	return (MemoryLevels.preview_spacing(spec) if campaign_enabled else 0.16) * timings.y / 0.16

func opening_preview_seconds() -> float:
	return (cards.size() - 1) * opening_preview_spacing() + PREVIEW_TIMINGS[round_difficulty].x

func _begin_round(round_id: int) -> void:
	if not _current(round_id): return
	moves_label.text = LocaleText.text("尝试 %02d") % moves
	score_label.text = LocaleText.text("积分  %d") % score
	progress_label.text = LocaleText.text("伙伴 %d / %d") % [matched.size() / 2, pair_count]
	progress.value = matched.size() / 2.0
	combo_label.text = LocaleText.text("%d 连击！") % combo if combo > 0 else LocaleText.text("等待连击")
	if not preview_done:
		message.text = LocaleText.text("记住伙伴的位置")
		if not await _preview_wave(round_id): return
	preview_done = true
	# Resumed rounds only resume their clock once dealing has finished.
	started = has_flipped
	_unlock()
	message.text = LocaleText.text("开始配对！ · ") + _objective() if campaign_enabled else LocaleText.text("开始配对！帮伙伴找到另一半。")

func _preview_wave(round_id: int) -> bool:
	# Each card completes its own back → front → back revolution.
	var spacing := opening_preview_spacing()
	var timings: Vector3 = PREVIEW_TIMINGS[round_difficulty]
	preview_tween = create_tween()
	for i in range(cards.size()):
		if i > 0: preview_tween.tween_interval(spacing)
		var index := i
		preview_tween.tween_callback(func():
			if not _current(round_id) or index in matched: return
			cards[index].preview_spin(timings.x)
			# One soft tick per row, rather than a wall of overlapping sounds.
			if index % grid.columns == 0:
				_play_sound("flip", 1.0 + float(index) / cards.size() * 0.15)
		)
	# Allow the last card's full revolution to settle before accepting input.
	preview_tween.tween_interval(timings.x + timings.z)
	await preview_tween.finished
	return _current(round_id)

func _sealed(index: int) -> bool:
	return campaign_enabled and index >= 0 and index < deck.size() and spec.seal_after > matched.size() / 2 and deck[index] == MemoryLevels.order_for(spec).back()

func _objective() -> String:
	var target := LocaleText.text("三星 ≤ %d 次") % spec.three_moves
	if spec.ordered and matched.size() < deck.size():
		var kind: int = MemoryLevels.order_for(spec)[matched.size() / 2]
		target = LocaleText.text("下一对：") + LocaleText.text(MemoryCard.NAMES[kind])
		var portrait := AtlasTexture.new()
		portrait.atlas = MemoryCard.ATLASES[kind / 8]
		portrait.region = MemoryCard.portrait_regions[kind]
		target_portrait.texture = portrait
	elif spec.seal_after > matched.size() / 2:
		target = LocaleText.text("再找 %d 对解封") % (spec.seal_after - matched.size() / 2)
	elif spec.three_combo > 0:
		target += LocaleText.text(" · %d 连击") % spec.three_combo
	if spec.move_limit > 0: target += LocaleText.text(" · 剩余 %d 次") % maxi(0, spec.move_limit - moves)
	return target

func _round_snapshot() -> Dictionary:
	return {"level": level_id, "deck": deck.duplicate(), "matched": matched.duplicate(), "moves": moves, "elapsed": elapsed, "score": score, "combo": combo, "best_combo": best_combo, "preview_done": preview_done, "has_flipped": has_flipped}

func _save_round() -> void:
	if get_meta("session_entry_pending", false): return
	if not campaign_enabled or journey == null or round_over or locked or matched.size() == deck.size(): return
	journey.save_round(_round_snapshot())
	if journey.last_error != OK and is_instance_valid(message): message.text = LocaleText.text("进度保存失败，请检查设备存储空间。")

func _exit_tree() -> void:
	_save_round()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and campaign_enabled and is_inside_tree() and not get_meta("session_entry_pending", false):
		_save_round()
		_pause_after_background.call_deferred(generation)

func _pause_after_background(round_id: int) -> void:
	if not is_inside_tree() or is_queued_for_deletion() or round_id != generation: return
	if get_meta("session_entry_pending", false) or round_over or get_tree().paused: return
	pause_game()

func _record_campaign_result(won: bool) -> void:
	if result_recorded: return
	var stars := MemoryLevels.stars(spec, moves, elapsed, best_combo, won)
	if won: journey.record(level_id, stars, moves, elapsed, score)
	else: journey.clear_round()
	result_recorded = journey.last_error == OK

func _campaign_result(won: bool) -> void:
	if round_over: return
	round_over = true
	locked = true
	_record_campaign_result(won)
	var stars := MemoryLevels.stars(spec, moves, elapsed, best_combo, won)
	_play_sound("win" if won else "miss")
	var menu := preload("res://scripts/ui/memory_result.gd").new()
	modal = menu
	menu.present(self, won, stars)

func restore_campaign_result() -> void:
	if round_over and (not is_instance_valid(modal) or modal.is_queued_for_deletion()):
		round_over = false
		_campaign_result(matched.size() == deck.size())

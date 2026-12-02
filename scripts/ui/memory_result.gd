extends GameMenu
## Memory campaign reward screen. Owned tweens die with the menu on restart.

const INK := Color("64472e")
const GOLD := Color("e7a536")
var reward_stars: Array[Control] = []

func _unhandled_key_input(event: InputEvent) -> void:
	# A finished board cannot resume; keep its navigation actions available.
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()

class RewardStar extends Control:
	var earned := false
	func _draw() -> void:
		var center := size * 0.5
		var radius := minf(size.x, size.y) * 0.42
		if earned:
			draw_circle(center, radius + 7, Color("f9e6ac"))
		var points := PackedVector2Array()
		for i in range(10):
			points.append(center + Vector2.from_angle(-PI / 2 + i * PI / 5) * radius * (1.0 if i % 2 == 0 else 0.48))
		var shadow := PackedVector2Array()
		for point in points: shadow.append(point + Vector2(0, 4))
		draw_colored_polygon(shadow, Color("b87c2e") if earned else Color("d2c8ae"))
		draw_colored_polygon(points, Color("ffc955") if earned else Color("e5dcc6"))
		points.append(points[0])
		draw_polyline(points, Color("fff1a7") if earned else Color("d2c8ae"), 2, true)

func present(game: MemoryGame, won: bool, stars: int) -> void:
	theme = ArcadeUI.make_theme()
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game.add_child(self)
	var shade := ColorRect.new()
	shade.color = Color("172c25b8")
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var scroll := preload("res://scripts/ui/menu_scroll.gd").new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var margin := ArcadeUI.margin(16)
	center.add_child(margin)
	var panel := ArcadeUI.panel(Color("fff6df"), 28)
	panel.name = "RewardPanel"
	var paper := ArcadeUI.style(Color("fff6df"), 28, Color("e6bf75"))
	paper.set_border_width_all(2)
	paper.shadow_color = Color("0b201b60")
	paper.shadow_size = 16
	paper.shadow_offset = Vector2(0, 8)
	panel.add_theme_stylebox_override("panel", paper)
	margin.add_child(panel)
	var fit := func(): panel.custom_minimum_size.x = minf(380, maxf(240, size.x - 32))
	resized.connect(fit)
	fit.call()
	var col := ArcadeUI.column(8)
	panel.add_child(col)
	col.add_child(_text(LocaleText.text("第 %03d 关  /  %s") % [game.level_id, LocaleText.text(MemoryLevels.CHAPTER_NAMES[game.spec.chapter])], 14, Color("917651")))
	var star_row := ArcadeUI.row(4)
	star_row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(star_row)
	for i in range(3):
		var star := RewardStar.new()
		star.earned = i < stars
		star.custom_minimum_size = Vector2(76, 88 if i == 1 else 76)
		star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		star_row.add_child(star)
		reward_stars.append(star)
	var headline := LocaleText.text("伙伴集结！") if won else LocaleText.text("再试一次，就差一点！")
	if won and stars == 3: headline = LocaleText.text("完美配对！")
	if won and game.level_id % 10 == 0: headline = LocaleText.text("百关全通！") if game.level_id == 100 else LocaleText.text("章节完成！")
	col.add_child(_text(headline, 28 if won else 22, INK))
	var subtitle := LocaleText.text("所有伙伴都找到彼此啦") if won else LocaleText.text("记住伙伴的位置，下次一定行")
	if won and game.level_id % 10 == 0: subtitle = LocaleText.text("100 关的记忆冒险，全部完成！") if game.level_id == 100 else LocaleText.text("新的森林篇章已解锁")
	col.add_child(_text(subtitle, 14, Color("917651")))
	var score_label := _text(LocaleText.text("0 分"), 34, Color("51805b"))
	col.add_child(score_label)
	var stats_panel := ArcadeUI.panel(Color("f3e8cb"), 16)
	col.add_child(stats_panel)
	var stats := ArcadeUI.row(6)
	stats_panel.add_child(stats)
	for item in [[str(game.moves), LocaleText.text("尝试次数")], [LocaleText.text("%d 秒") % ceili(game.elapsed), LocaleText.text("通关用时") if won else LocaleText.text("本局用时")], [str(game.best_combo), LocaleText.text("最高连击")]]:
		var stat := ArcadeUI.column(0)
		stat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stat.add_child(_text(item[0], 20, INK))
		stat.add_child(_text(item[1], 14, Color("917651")))
		stats.add_child(stat)
	var hint := LocaleText.text("三星达成 · 这份记忆闪闪发光") if stars == 3 else MemoryLevels.star_target(game.spec, 3)
	col.add_child(_text(hint, 14, Color("917651")))
	if game.journey.last_error != OK:
		col.add_child(_text(LocaleText.text("保存失败，请检查存储空间。"), 14, Color("b34f36")))
	var primary := ArcadeUI.button(LocaleText.text("下一关  →") if won and game.level_id < 100 else (LocaleText.text("再玩一次") if won else LocaleText.text("再挑战一次")), func():
		close()
		if won and game.level_id < 100: game.start_level(game.level_id + 1)
		else: game.restart()
	, true)
	primary.name = "PrimaryAction"
	ArcadeUI.paint_button(primary, Color("51805b"))
	col.add_child(primary)
	var actions := ArcadeUI.row(8)
	col.add_child(actions)
	if won and game.level_id < 100:
		var retry := ArcadeUI.button(LocaleText.text("再挑战"), func():
			close()
			game.restart()
		)
		retry.custom_minimum_size.y = 44
		actions.add_child(ArcadeUI.expand(retry))
	var map := ArcadeUI.button(LocaleText.text("章节地图"), func():
		close()
		game.choose_mode()
	)
	map.custom_minimum_size.y = 44
	actions.add_child(ArcadeUI.expand(map))
	var leave := ArcadeUI.button(LocaleText.text("返回游戏列表"), func():
		close()
		game.back_requested.emit()
	)
	leave.custom_minimum_size.y = 44
	leave.flat = true
	leave.add_theme_font_size_override("font_size", 14)
	col.add_child(leave)
	var adapt := func():
		var compact := size.y < 650
		col.add_theme_constant_override("separation", 4 if compact else 8)
		score_label.add_theme_font_size_override("font_size", 28 if compact else 34)
		for i in range(reward_stars.size()):
			reward_stars[i].custom_minimum_size = Vector2(68 if compact else 76, (68 if i == 1 else 60) if compact else (88 if i == 1 else 76))
	resized.connect(adapt)
	adapt.call()
	owns_pause = true
	get_tree().paused = true
	_animate.call_deferred(panel, score_label, game.score, won)

func _text(value: String, font_size: int, color: Color) -> Label:
	var label := ArcadeUI.wrapped(value, font_size, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label

func _animate(panel: Control, score_label: Label, score: int, won: bool) -> void:
	if not is_instance_valid(panel): return
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2.ONE * 0.94
	panel.modulate.a = 0
	var tween := panel.create_tween()
	tween.tween_property(panel, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(panel, "modulate:a", 1.0, 0.2)
	# Score and stars arrive together, while the actions stay usable.
	var count_up := score_label.create_tween()
	count_up.tween_method(func(value: int): score_label.text = LocaleText.text("%d 分") % value, 0, score, 0.55)
	for star in reward_stars:
		star.pivot_offset = star.size * 0.5
		star.scale = Vector2.ONE * 0.65
		star.modulate.a = 0
		tween.tween_property(star, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(star, "modulate:a", 1.0, 0.12)
	if won:
		var overlay := Control.new()
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(overlay)
		var sparkle := MemoryEffects.new()
		sparkle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		overlay.add_child(sparkle)
		# Confetti stays in the star header, away from the actions.
		sparkle.clip_contents = true
		sparkle.anchor_bottom = 0
		sparkle.offset_bottom = 130
		sparkle.burst(panel.global_position + Vector2(panel.size.x * 0.5, 90), 32, true)
		var cleanup := sparkle.create_tween()
		cleanup.tween_interval(3.5)
		cleanup.tween_callback(overlay.queue_free)

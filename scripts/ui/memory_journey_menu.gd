class_name MemoryJourneyMenu
extends GameMenu

var game: MemoryGame
var chapter := 0
var body: VBoxContainer
var level_grid: GridContainer

static func open_map(owner_game: MemoryGame) -> MemoryJourneyMenu:
	var menu := MemoryJourneyMenu.new()
	menu.game = owner_game
	menu.chapter = (owner_game.level_id - 1) / 10
	menu.process_mode = Node.PROCESS_MODE_ALWAYS
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	owner_game.add_child(menu)
	menu.owns_pause = true
	menu.get_tree().paused = true
	menu.build()
	return menu

func build() -> void:
	ArcadeUI.clear(self)
	var background := ColorRect.new()
	background.color = Color("edf0df")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	body = ArcadeUI.game_page(self, true)
	body.get_parent().get_parent().offset_top = 64
	var nav := ArcadeUI.navigation_bar(LocaleText.text("森林旅程"), close, close, "close")
	var leading := nav.get_child(0)
	nav.remove_child(leading)
	leading.queue_free()
	var balance := Control.new()
	balance.custom_minimum_size.x = 44
	nav.add_child(balance)
	nav.move_child(balance, 0)
	nav.get_node("MoreActions").accessibility_name = LocaleText.text("关闭章节地图")
	add_child(nav)
	nav.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	nav.offset_left = 16
	nav.offset_right = -16
	nav.offset_top = 8
	nav.offset_bottom = 52
	body.add_child(ArcadeUI.wrapped(LocaleText.text("已收集 %d / 300 颗星 · 100 关森林旅程") % game.journey.total_stars(), 14))
	var tabs := GridContainer.new()
	tabs.columns = 5
	tabs.add_theme_constant_override("h_separation", 6)
	tabs.add_theme_constant_override("v_separation", 6)
	body.add_child(tabs)
	for index in range(10):
		var button := ArcadeUI.button("%02d" % (index + 1), func():
			chapter = index
			build()
		, index == chapter)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.clip_text = true
		button.tooltip_text = LocaleText.text("已解锁") if game.journey.chapter_unlocked(index) else LocaleText.text("通关上一章后解锁")
		button.modulate.a = 1.0 if game.journey.chapter_unlocked(index) else 0.55
		button.add_theme_font_size_override("font_size", 14)
		tabs.add_child(button)
	var chapter_color: Color = MemoryLevels.COLORS[chapter]
	var hero := ArcadeUI.panel(chapter_color.darkened(0.4), 20)
	var hero_content := ArcadeUI.column(6)
	hero.add_child(hero_content)
	hero_content.add_child(ArcadeUI.label("CHAPTER %02d    /    ★ %d · 30" % [chapter + 1, game.journey.chapter_stars(chapter)], 12, Color("e6cc96")))
	hero_content.add_child(ArcadeUI.label(LocaleText.text(MemoryLevels.CHAPTER_NAMES[chapter]), 26, Color("fff5df")))
	hero_content.add_child(ArcadeUI.wrapped(LocaleText.text(MemoryLevels.CHAPTER_DESCRIPTIONS[chapter]) + LocaleText.text("  ·  %d 种 / %d 张") % [MemoryLevels.level(chapter * 10 + 1).pairs, MemoryLevels.level(chapter * 10 + 1).pairs * 2], 14, Color("e6e5d2")))
	body.add_child(hero)
	if not game.journey.chapter_unlocked(chapter):
		body.add_child(ArcadeUI.wrapped(LocaleText.text("完成第 %d 关即可解锁本章。") % (chapter * 10), 16))
	level_grid = GridContainer.new()
	level_grid.columns = 5 if size.x >= 700 else 2
	level_grid.add_theme_constant_override("h_separation", 10)
	level_grid.add_theme_constant_override("v_separation", 10)
	body.add_child(level_grid)
	for id in range(chapter * 10 + 1, chapter * 10 + 11):
		var spec := MemoryLevels.level(id)
		var stars := game.journey.stars_for(id)
		var unlocked := id <= game.journey.unlocked_level()
		var button := ArcadeUI.button("", show_level.bind(id), id == game.level_id)
		button.custom_minimum_size = Vector2(0, 156)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.disabled = not unlocked
		var active := id == game.level_id
		var fill := chapter_color.darkened(0.25) if active else Color("fffaf0")
		var ink := Color("fff5df") if active else Color("294e42")
		for state in ["normal", "hover", "pressed", "disabled"]:
			var style := ArcadeUI.style(fill.lightened(0.06) if state == "hover" else fill, 18, Color("d6bd86") if active else Color("d7decc"))
			style.set_border_width_all(2 if active else 1)
			button.add_theme_stylebox_override(state, style)
		var inset := MarginContainer.new()
		inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for edge in ["left", "right", "top", "bottom"]: inset.add_theme_constant_override("margin_" + edge, 12)
		inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(inset)
		var details := ArcadeUI.column(4)
		details.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inset.add_child(details)
		details.add_child(ArcadeUI.label("%03d" % id, 28, ink))
		details.add_child(ArcadeUI.wrapped(spec.name, 13, ink))
		var spacer := Control.new()
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		details.add_child(spacer)
		details.add_child(ArcadeUI.label("★".repeat(stars) + "☆".repeat(3 - stars) if unlocked else LocaleText.text("尚未解锁"), 17 if unlocked else 12, Color("e7bf73") if active else Color("9b773b")))
		for child in details.get_children(): child.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not unlocked: button.modulate.a = 0.52
		level_grid.add_child(button)
	if not resized.is_connected(adapt): resized.connect(adapt)

func adapt() -> void:
	if is_instance_valid(level_grid): level_grid.columns = 5 if size.x >= 700 else 2

func show_level(id: int) -> void:
	var spec := MemoryLevels.level(id)
	var detail := GameMenu.open(self, LocaleText.text("第 %03d 关") % id, spec.name + "\n" + MemoryLevels.description(spec), func():
		close()
		game.start_level(id)
	, func(): close(); game.back_requested.emit())
	# This child borrows the map's pause; closing details must keep the map paused.
	detail.owns_pause = false
	var col := detail.get_child(1).get_child(0).get_child(0).get_child(0)
	col.get_child(2).text = LocaleText.text("返回章节")
	col.get_child(3).text = LocaleText.text("开始挑战")
	col.get_child(4).hide()

func close() -> void:
	super.close()
	if game.round_over:
		game.call_deferred("restore_campaign_result")

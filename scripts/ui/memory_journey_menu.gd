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
	body = ArcadeUI.game_page(self)
	var nav := ArcadeUI.row(8)
	nav.add_child(ArcadeUI.button("‹", close))
	nav.add_child(ArcadeUI.expand(ArcadeUI.label("森林旅程", 20)))
	nav.add_child(ArcadeUI.label("%d / 300 ★" % game.journey.total_stars(), 14))
	body.add_child(nav)
	body.add_child(ArcadeUI.wrapped("100 关 · 通关获得至少一星，逐关解锁；每章 10 关。", 14))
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
		button.tooltip_text = "已解锁" if game.journey.chapter_unlocked(index) else "通关上一章后解锁"
		button.modulate.a = 1.0 if game.journey.chapter_unlocked(index) else 0.55
		button.add_theme_font_size_override("font_size", 14)
		tabs.add_child(button)
	body.add_child(ArcadeUI.label("%02d · %s" % [chapter + 1, MemoryLevels.CHAPTER_NAMES[chapter]], 24))
	body.add_child(ArcadeUI.wrapped(MemoryLevels.CHAPTER_DESCRIPTIONS[chapter] + "  ★ %d / 30" % game.journey.chapter_stars(chapter), 15))
	if not game.journey.chapter_unlocked(chapter):
		body.add_child(ArcadeUI.wrapped("完成第 %d 关即可解锁本章。" % (chapter * 10), 16))
	level_grid = GridContainer.new()
	level_grid.columns = 5 if size.x >= 700 else 2
	level_grid.add_theme_constant_override("h_separation", 10)
	level_grid.add_theme_constant_override("v_separation", 10)
	body.add_child(level_grid)
	for id in range(chapter * 10 + 1, chapter * 10 + 11):
		var spec := MemoryLevels.level(id)
		var stars := game.journey.stars_for(id)
		var unlocked := id <= game.journey.unlocked_level()
		var button := ArcadeUI.button("%03d\n%s\n%s" % [id, spec.name.replace(" · ", "\n"), "★".repeat(stars) + "☆".repeat(3 - stars) if unlocked else "尚未解锁"], show_level.bind(id), id == game.level_id)
		button.custom_minimum_size = Vector2(0, 118)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 14)
		button.disabled = not unlocked
		level_grid.add_child(button)
	if not resized.is_connected(adapt): resized.connect(adapt)

func adapt() -> void:
	if is_instance_valid(level_grid): level_grid.columns = 5 if size.x >= 700 else 2

func show_level(id: int) -> void:
	var spec := MemoryLevels.level(id)
	var detail := GameMenu.open(self, "第 %03d 关" % id, spec.name + "\n" + MemoryLevels.description(spec), func():
		close()
		game.start_level(id)
	, func(): close(); game.back_requested.emit())
	# This child borrows the map's pause; closing details must keep the map paused.
	detail.owns_pause = false
	var col := detail.get_child(1).get_child(0).get_child(0).get_child(0)
	col.get_child(2).text = "返回章节"
	col.get_child(3).text = "开始挑战"
	col.get_child(4).hide()

func close() -> void:
	super.close()
	if game.round_over:
		game.call_deferred("restore_campaign_result")

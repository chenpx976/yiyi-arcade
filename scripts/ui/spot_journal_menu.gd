extends GameMenu
## A compact, scrollable postcard album. No delayed callbacks survive restart.
var game: SpotArcadeGame
var primary: Button

func present(owner_game: SpotArcadeGame, result: bool) -> void:
	game = owner_game
	theme = game.theme
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game.add_child(self)
	var shade := ColorRect.new()
	shade.color = Color("172c25c8")
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var scroll := preload("res://scripts/ui/menu_scroll.gd").new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 64
	scroll.offset_bottom = -12
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var panel := ArcadeUI.panel(Color("fff6e6"), 20)
	center.add_child(panel)
	var fit := func(): panel.custom_minimum_size.x = minf(420, maxf(250, size.x - 32))
	resized.connect(fit)
	fit.call()
	var col := ArcadeUI.column(8)
	panel.add_child(col)
	col.add_child(ArcadeUI.label(LocaleText.text("画页收藏") if not result else LocaleText.text("收下一页风景"), 24, Color("345f57")))
	var picture := TextureRect.new()
	picture.texture = SpotArcadeBoard.BASES[game.rules.scene_index()]
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size.y = 130
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	col.add_child(picture)
	if result:
		col.add_child(ArcadeUI.label("%s · %s" % [game.rules.scene_title(), "★".repeat(game.rules.rating()) + "☆".repeat(3 - game.rules.rating())], 18, Color("9b7138")))
		col.add_child(ArcadeUI.wrapped(LocaleText.text("找到 %d 处 · 点错 %d 次 · 提示 %d 次") % [game.rules.found.size(), game.rules.misses, game.rules.hints_used], 13))
		col.add_child(ArcadeUI.wrapped(LocaleText.text("三星：不用提示，点错不超过 2 次。\n每轮保留最高星级，用时不影响评价。"), 13))
	col.add_child(ArcadeUI.wrapped(LocaleText.text("四处画境 · 十轮观察\n已收藏 %d / 30 颗星") % game.journal.total(), 13))
	if game.journal.last_error != OK:
		col.add_child(ArcadeUI.wrapped(LocaleText.text("保存失败，请检查存储空间。"), 13, Color("ae513a")))
	if result:
		primary = ArcadeUI.button(LocaleText.text("下一轮 →") if game.level < ClassicSpotRules.CHAPTERS.size() else LocaleText.text("重游第一轮"), func():
			close()
			game.level = game.level % ClassicSpotRules.CHAPTERS.size() + 1
			game.new_round()
		, true)
		col.add_child(primary)
	else:
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		col.add_child(grid)
		for index in range(ClassicSpotRules.CHAPTERS.size()):
			var rank: int = game.journal.stars[index]
			var button := ArcadeUI.button("%d · %s  %s" % [index + 1, LocaleText.text(ClassicSpotRules.SCENE_SHORT[ClassicSpotRules.SCENE_ORDER[index]]), "★".repeat(rank) if rank > 0 else LocaleText.text("待探索")], func():
				close()
				game.level = index + 1
				game.new_round()
			)
			button.add_theme_font_size_override("font_size", 13)
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(button)
	col.add_child(ArcadeUI.button(LocaleText.text("欣赏双图") if result else LocaleText.text("继续当前画页"), close))
	col.add_child(ArcadeUI.button(LocaleText.text("返回游戏列表"), func():
		close()
		game.back_requested.emit()
	))
	add_dismiss()
	owns_pause = true
	get_tree().paused = true

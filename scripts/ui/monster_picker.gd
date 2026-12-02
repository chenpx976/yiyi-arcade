extends RefCounted

const PAGE_SIZE := 9
# Simple silhouettes first; every shared character remains available.
const RECOMMENDED := [17, 16, 86, 0, 8, 9, 43, 47, 98]

static func choose(game: Control, title: String, selected: int, apply: Callable, classic_name: String = "经典棋子") -> GameMenu:
	var menu := GameMenu.open(game, title, LocaleText.text("选择即应用 · 不重开当前对局"), Callable(), Callable())
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	for index in range(col.get_child_count() - 1, 1, -1):
		col.get_child(index).free()
	col.add_theme_constant_override("separation", 8)
	var classic := ArcadeUI.button(LocaleText.text(classic_name) + (LocaleText.text(" · 当前") if selected == -1 else ""), func():
		menu.close()
		apply.call(-1)
	)
	col.add_child(classic)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	col.add_child(grid)
	var nav := HBoxContainer.new()
	col.add_child(nav)
	var previous := ArcadeUI.button(LocaleText.text("上一页"), func(): pass)
	var label := ArcadeUI.label("", 14)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var next := ArcadeUI.button(LocaleText.text("下一页"), func(): pass)
	previous.custom_minimum_size.x = 80
	next.custom_minimum_size.x = 80
	nav.add_child(previous)
	nav.add_child(label)
	nav.add_child(next)
	var order: Array[int] = []
	order.assign(RECOMMENDED)
	for id in range(MonsterCatalog.NAMES.size()):
		if id not in order: order.append(id)
	var update := func(page: int):
		grid.set_meta("page", page)
		for child in grid.get_children(): child.free()
		previous.disabled = page == 0
		next.disabled = (page + 1) * PAGE_SIZE >= order.size()
		label.text = "%d / %d" % [page + 1, ceili(float(order.size()) / PAGE_SIZE)]
		for index in range(page * PAGE_SIZE, mini((page + 1) * PAGE_SIZE, order.size())):
			var id := order[index]
			var button := ArcadeUI.button("", func():
				menu.close()
				apply.call(id)
			, id == selected)
			button.name = "Character%d" % id
			button.tooltip_text = LocaleText.text(MonsterCatalog.NAMES[id])
			button.custom_minimum_size = Vector2(64, 86)
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(button)
			var body := VBoxContainer.new()
			body.mouse_filter = Control.MOUSE_FILTER_IGNORE
			body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			body.offset_left = 4
			body.offset_right = -4
			body.offset_top = 4
			body.offset_bottom = -4
			button.add_child(body)
			var portrait := TextureRect.new()
			portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
			portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			portrait.texture = MonsterCatalog.portrait(id)
			portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
			body.add_child(portrait)
			var caption := ArcadeUI.label(LocaleText.text(MonsterCatalog.NAMES[id]), 12)
			caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
			caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			if id == selected: caption.add_theme_color_override("font_color", Color.WHITE)
			body.add_child(caption)
	previous.pressed.connect(func(): update.call(int(grid.get_meta("page")) - 1))
	next.pressed.connect(func(): update.call(int(grid.get_meta("page")) + 1))
	update.call(maxi(0, order.find(selected)) / PAGE_SIZE)
	col.add_child(ArcadeUI.button(LocaleText.text("返回游戏"), menu.close))
	return menu

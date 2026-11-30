extends SceneTree

func _init() -> void:
	call_deferred("capture")

func capture() -> void:
	ArcadeProgress.storage_path = "user://capture_monster_catalog.cfg"
	var viewport := SubViewport.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.size = Vector2i(1280, 2240)
	root.add_child(viewport)
	var page := PanelContainer.new()
	page.theme = ArcadeUI.make_theme()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.add_theme_stylebox_override("panel", ArcadeUI.style(Color("f6f3e8"), 0))
	viewport.add_child(page)
	var margin := ArcadeUI.margin(20)
	page.add_child(margin)
	var column := ArcadeUI.column(10)
	margin.add_child(column)
	column.add_child(ArcadeUI.label("104 位可爱伙伴", 32))
	column.add_child(ArcadeUI.label("记忆配对 × Tap Match · 共享怪物卡池", 18))
	var grid := GridContainer.new()
	grid.columns = 8
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	column.add_child(grid)
	for id in range(MonsterCatalog.NAMES.size()):
		var tile := ArcadeUI.panel(Color("fffdf6"), 12)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.size_flags_vertical = Control.SIZE_EXPAND_FILL
		grid.add_child(tile)
		var body := ArcadeUI.column(3)
		tile.add_child(body)
		var portrait := TextureRect.new()
		portrait.texture = MonsterCatalog.portrait(id)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.custom_minimum_size = Vector2(100, 100)
		portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
		body.add_child(portrait)
		var label := ArcadeUI.label(MonsterCatalog.NAMES[id], 14)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(label)
	await create_timer(0.3).timeout
	RenderingServer.force_draw()
	viewport.get_texture().get_image().save_png("res://docs/screenshots/monster-catalog.png")
	page.free()
	viewport.size = Vector2i(390, 844)
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	viewport.add_child(app)
	await process_frame
	await process_frame
	for id in ["memory", "tap_match"]:
		app.open_game(id)
		await create_timer(1.4).timeout
		if id == "memory":
			for card in app.screen.cards:
				card.face_up = true
				card.queue_redraw()
		await process_frame
		RenderingServer.force_draw()
		viewport.get_texture().get_image().save_png("res://docs/screenshots/monster-%s-phone.png" % id)
	viewport.free()
	await process_frame
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://capture_monster_catalog_memory_campaign.cfg" + suffix))
	quit()

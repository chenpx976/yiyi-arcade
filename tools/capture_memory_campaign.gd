extends SceneTree

func _init() -> void:
	call_deferred("capture")

func capture() -> void:
	ArcadeProgress.storage_path = "user://capture_campaign.cfg"
	var viewport := SubViewport.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.size = Vector2i(390, 844)
	root.add_child(viewport)
	var game := MemoryGame.new()
	game.campaign_enabled = true
	game.muted = true
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport.add_child(game)
	for id in range(1, 101): game.journey.record(id, 3, 8, 10, 100)
	for dimensions in [Vector2i(320, 568), Vector2i(390, 844), Vector2i(844, 390), Vector2i(834, 1194), Vector2i(1194, 834)]:
		viewport.size = dimensions
		for level in [1, 31, 51, 71, 91]:
			game.start_level(level)
			await create_timer(1.6).timeout
			RenderingServer.force_draw()
			viewport.get_texture().get_image().save_png("/tmp/memory-grid-%dx%d-%d.png" % [dimensions.x, dimensions.y, game.deck.size()])
			if level == 31:
				game.flip(0)
				game.flip(game.deck.rfind(game.deck[0]))
				await create_timer(0.65).timeout
				RenderingServer.force_draw()
				viewport.get_texture().get_image().save_png("/tmp/memory-wide-faces-%dx%d.png" % [dimensions.x, dimensions.y])
		viewport.get_texture().get_image().save_png("/tmp/memory-campaign-%dx%d.png" % [dimensions.x, dimensions.y])
		game.flip(0)
		game.flip(game.deck.rfind(game.deck[0]))
		await create_timer(0.65).timeout
		RenderingServer.force_draw()
		viewport.get_texture().get_image().save_png("/tmp/memory-faces-%dx%d.png" % [dimensions.x, dimensions.y])
		game.choose_mode()
		await create_timer(0.2).timeout
		RenderingServer.force_draw()
		viewport.get_texture().get_image().save_png("/tmp/memory-map-%dx%d.png" % [dimensions.x, dimensions.y])
		(game.get_child(game.get_child_count() - 1) as MemoryJourneyMenu).close()
		await process_frame
	viewport.free()
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://capture_campaign_memory_campaign.cfg" + suffix))
	quit()

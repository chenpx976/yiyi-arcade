extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	ArcadeProgress.storage_path = "user://capture_readability.cfg"
	var store := MemoryCampaignStore.new()
	for id in range(1, 101): store.record(id, 1, 50, 180, 100)
	store.clear_round()
	var viewport := SubViewport.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	# Phone sizes are the usable content after safe-area insets.
	for dimensions in [Vector2i(320, 548), Vector2i(390, 763), Vector2i(750, 369), Vector2i(834, 1194), Vector2i(1194, 834)]:
		viewport.size = dimensions
		var game := MemoryGame.new()
		game.campaign_enabled = true
		game.muted = true
		game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		viewport.add_child(game)
		game.start_level(81)
		await create_timer(2.0).timeout
		RenderingServer.force_draw()
		viewport.get_texture().get_image().save_png("/tmp/memory-readable-%dx%d.png" % [dimensions.x, dimensions.y])
		print("READABILITY ", dimensions, " columns=", game.grid.columns, " card=", game.cards[0].size)
		game.free()
	viewport.free()
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://capture_readability_memory_campaign.cfg" + suffix))
	quit()

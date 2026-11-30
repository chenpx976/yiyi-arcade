extends SceneTree

func _init() -> void:
	call_deferred("capture")

func capture() -> void:
	ArcadeProgress.storage_path = "user://test_portrait_capture.cfg"
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	for dimensions in [Vector2i(320, 568), Vector2i(390, 844), Vector2i(834, 1194), Vector2i(1024, 1366)]:
		root.size = dimensions
		for id in app.GAMES:
			app.open_game(id)
			await create_timer(1.3 if id == "memory" else 0.2).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("/tmp/yiyi-portrait-%dx%d-%s.png" % [dimensions.x, dimensions.y, id])
	app.queue_free()
	await process_frame
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_portrait_capture_memory_campaign.cfg" + suffix))
	quit()

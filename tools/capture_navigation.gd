extends SceneTree

func _init() -> void:
	call_deferred("capture")

func capture() -> void:
	ArcadeProgress.storage_path = "user://test_navigation_capture.cfg"
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	for dimensions in [Vector2i(320, 568), Vector2i(390, 844), Vector2i(834, 1194), Vector2i(1194, 834)]:
		root.size = dimensions
		for id in ["home", "uno", "memory", "ludo", "more"]:
			if id == "home": app.show_home()
			elif id == "more": app.screen.get_node("NavigationSurface/NavigationBar/MoreActions").pressed.emit()
			else: app.open_game(id)
			await create_timer(0.25).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("/tmp/yiyi-navigation-%dx%d-%s.png" % [dimensions.x, dimensions.y, id])
			if id == "more":
				(app.screen.get_child(app.screen.get_child_count() - 1) as GameMenu).close()
				await process_frame
	app.queue_free()
	await process_frame
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_navigation_capture_memory_campaign.cfg" + suffix))
	quit()

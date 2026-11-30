extends SceneTree

# Run with the real Compatibility renderer; headless cannot validate pixels.
# Output deliberately lives outside player saves and the distributed assets.
func _init() -> void:
	call_deferred("capture")

func capture() -> void:
	ArcadeProgress.storage_path = "user://test_hidpi_capture.cfg"
	var viewport := SubViewport.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.world_2d = World2D.new()
	viewport.size_2d_override_stretch = true
	root.add_child(viewport)
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	viewport.add_child(app)
	for spec in [Vector3i(390, 844, 1), Vector3i(390, 844, 3), Vector3i(834, 1194, 2), Vector3i(844, 390, 3)]:
		viewport.size_2d_override = Vector2i(spec.x, spec.y)
		viewport.size = viewport.size_2d_override * spec.z
		for id in ["home", "watermelon", "dice", "memory", "uno", "jigsaw"]:
			if id == "home": app.show_home()
			else: app.open_game(id)
			for frame in range(12): await process_frame
			if id == "uno": app.screen.restart()
			if id == "memory":
				await create_timer(1.1).timeout
				for card in app.screen.cards: card.turn_over(true)
				await create_timer(0.3).timeout
			if id == "watermelon":
				for i in range(5):
					var fruit: FruitBody = app.screen.board.spawn(i, Vector2(65 + i * 70, 350))
					fruit.freeze = true
			for frame in range(8): await process_frame
			await RenderingServer.frame_post_draw
			var path := "/tmp/yiyi-hidpi-%s-%dx%d-%dx.png" % [id, spec.x, spec.y, spec.z]
			viewport.get_texture().get_image().save_png(path)
			print("CAPTURE ", path)
			if id == "watermelon": print("FRUIT_RENDER ", app.screen.stage.viewport.size)
			if id == "dice": print("DICE_RENDER ", app.screen.board.scene_view.size)
	viewport.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArcadeProgress.storage_path))
	quit()

extends SceneTree

func _init() -> void:
	call_deferred("capture")

func capture() -> void:
	ArcadeProgress.storage_path = "user://test_dice_redesign_capture.cfg"
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	root.size = Vector2i(440, 956)
	root.add_child(app)
	await process_frame
	app.open_game("dice")
	var game: DiceGame = app.screen
	game.muted = true
	for dimensions in [Vector2i(440, 956), Vector2i(440, 780), Vector2i(844, 390)]:
		root.size = dimensions
		for frame in range(10): await process_frame
		for count in [1, 3]:
			game._set_count(count)
			await create_timer(0.2).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("/tmp/dice-new-%dx%d-%d-ready.png" % [dimensions.x, dimensions.y, count])
			game.board.physics.rng.seed = 1
			game.roll()
			await create_timer(0.25).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("/tmp/dice-new-%dx%d-%d-rolling.png" % [dimensions.x, dimensions.y, count])
			for frame in range(1250):
				await physics_frame
				if not game.rolling: break
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("/tmp/dice-new-%dx%d-%d-settled.png" % [dimensions.x, dimensions.y, count])
	app.queue_free()
	await process_frame
	quit()

extends SceneTree

func _init() -> void:
	call_deferred("capture")

func capture() -> void:
	var viewport := SubViewport.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.world_2d = World2D.new()
	viewport.size = Vector2i(390, 844)
	root.add_child(viewport)
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	viewport.add_child(app)
	app.open_game("dice")
	var game: DiceGame = app.screen
	game.muted = true
	for dimensions in [Vector2i(390, 844), Vector2i(844, 390), Vector2i(834, 1194), Vector2i(1194, 834)]:
		viewport.size = dimensions
		for _frame in range(8):
			await process_frame
		for count in [1, 3]:
			game.count = count
			game.new_round()
			game.roll()
			await create_timer(0.28).timeout
			RenderingServer.force_draw()
			viewport.get_texture().get_image().save_png("/tmp/yiyi-dice-rolling-%dx%d-%d.png" % [dimensions.x, dimensions.y, count])
			for _frame in range(1250):
				await physics_frame
				if not game.rolling:
					break
			await process_frame
			RenderingServer.force_draw()
			viewport.get_texture().get_image().save_png("/tmp/yiyi-dice-%dx%d-%d.png" % [dimensions.x, dimensions.y, count])
	viewport.queue_free()
	await process_frame
	quit()

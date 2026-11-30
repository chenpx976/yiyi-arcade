extends SceneTree

func _init() -> void:
	call_deferred("capture")

func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/yiyi-memory-" + name + ".png")

func capture() -> void:
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	app.open_game("memory")
	var game: MemoryGame = app.screen
	game.campaign_enabled = false
	game.pair_count = 8
	game.time_limit = 0
	game.restart()
	game.muted = true
	await create_timer(0.22).timeout
	await snap("deal")
	await create_timer(0.8).timeout
	await snap("ready")
	for value in range(8):
		for i in range(16):
			if game.deck[i] == value:
				game.flip(i)
		await create_timer(0.4).timeout
		if value == 2:
			await snap("combo")
		await create_timer(0.2).timeout
	await create_timer(1.5).timeout
	await snap("win")
	game.restart()
	root.size = Vector2i(320, 568)
	await create_timer(1.0).timeout
	await snap("small")
	root.size = Vector2i(1200, 820)
	await create_timer(0.3).timeout
	await snap("desktop")
	app.queue_free()
	await process_frame
	quit()

extends SceneTree

func _init() -> void:
	call_deferred("demo")

func demo() -> void:
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	app.open_game("memory")
	var game: MemoryGame = app.screen
	game.campaign_enabled = false
	game.pair_count = 8
	game.time_limit = 0
	game.restart()
	await create_timer(1.2).timeout
	game.flip(0)
	await create_timer(0.4).timeout
	for i in range(1, 16):
		if game.deck[i] != game.deck[0]:
			game.flip(i)
			break
	await create_timer(1.6).timeout
	for value in range(8):
		for i in range(16):
			if game.deck[i] == value:
				game.flip(i)
				await create_timer(0.4).timeout
		await create_timer(0.3).timeout
	await create_timer(3).timeout
	app.queue_free()
	await process_frame
	quit()

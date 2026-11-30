extends SceneTree

func _init() -> void:
	call_deferred("capture")

func capture() -> void:
	ArcadeProgress.storage_path = "user://test_uno_capture.cfg"
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	root.size = Vector2i(440, 956)
	root.add_child(app)
	await process_frame
	app.open_game("uno")
	var game: UnoGame = app.screen
	for dimensions in [Vector2i(320, 568), Vector2i(440, 956)]:
		root.size = dimensions
		await create_timer(0.4).timeout
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("/tmp/uno-setup-%d.png" % dimensions.x)
	game.restart()
	game.rules.hands[0] = [{"color":0,"value":"7"},{"color":0,"value":"reverse"},{"color":1,"value":"skip"},{"color":-1,"value":"wild"},{"color":3,"value":"+2"},{"color":-1,"value":"+4"}]
	game.rules.discard = [{"color":0,"value":"5"}]
	game.rules.current_color = 0
	game.refresh()
	for height in [956, 780, 568]:
		root.size = Vector2i(320 if height == 568 else 440, height)
		await create_timer(1.2).timeout
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("/tmp/uno-redesign-%d.png" % height)
	root.size = Vector2i(440, 780)
	game._play(3)
	await create_timer(1.2).timeout
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/uno-redesign-wild.png")
	app.queue_free()
	await process_frame
	quit()

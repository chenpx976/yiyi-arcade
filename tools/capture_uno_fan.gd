extends SceneTree
func _init() -> void: call_deferred("capture")
func capture() -> void:
	ArcadeProgress.storage_path = "user://test_fan_capture.cfg"
	root.size = Vector2i(440, 956)
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	app.open_game("uno")
	var game: UnoGame = app.screen
	game.restart()
	game.rules.discard = [{"color":0,"value":"5"}]
	for dimensions in [Vector2i(440,956), Vector2i(440,780), Vector2i(320,568)]:
		root.size = dimensions
		for count in [7,14,21,30]:
			game.rules.hands[0] = []
			for i in range(count): game.rules.hands[0].append({"color":i%4,"value":str(i%10)})
			game.rules.turn = 0
			game.rules.current_color = 0
			game.refresh()
			await create_timer(0.5).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("/tmp/uno-fan-%dx%d-%d.png" % [dimensions.x, dimensions.y,count])
	app.queue_free()
	await process_frame
	quit()

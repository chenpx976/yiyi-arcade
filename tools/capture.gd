extends SceneTree

func _init() -> void:
	call_deferred("capture")

func capture() -> void:
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	for id in ["home", "memory", "watermelon", "uno"]:
		if id != "home":
			app.open_game(id)
		await create_timer(0.25).timeout
		if id == "watermelon":
			for item in [[10, Vector2(225, 390)], [3, Vector2(80, 460)], [1, Vector2(350, 460)]]:
				app.screen.board.spawn(item[0], item[1])
		if id == "memory":
			app.screen.flip(0)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/yiyi-" + id + ".png")
	app.queue_free()
	await process_frame
	quit()

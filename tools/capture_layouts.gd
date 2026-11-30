extends SceneTree

func _init() -> void:
	call_deferred("capture")

func capture() -> void:
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	for dimensions in [Vector2i(320, 568), Vector2i(390, 844), Vector2i(430, 932), Vector2i(768, 1024), Vector2i(1200, 820)]:
		root.size = dimensions
		for id in ["home", "memory", "watermelon", "uno", "uno-colors"]:
			if id == "home":
				app.show_home()
			elif id == "uno-colors":
				app.screen.rules.hands[0] = [{"color": -1, "value": "wild"}]
				app.screen._play(0)
			else:
				app.open_game(id)
			await create_timer(0.2).timeout
			if id == "home":
				print("LAYOUT ", dimensions, " window=", root.size, " base=", root.content_scale_size, " logical=", root.get_visible_rect().size, " columns=", app.home_grid.columns)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("/tmp/yiyi-%dx%d-%s.png" % [dimensions.x, dimensions.y, id])
	app.queue_free()
	await process_frame
	quit()

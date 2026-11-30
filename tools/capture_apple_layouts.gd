extends SceneTree

func _init() -> void:
	call_deferred("capture")

func capture() -> void:
	var viewport := SubViewport.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.world_2d = World2D.new()
	viewport.size = Vector2i(834, 1194)
	root.add_child(viewport)
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	viewport.add_child(app)
	for dimensions in [Vector2i(390, 844), Vector2i(744, 1133), Vector2i(834, 1194), Vector2i(1194, 834), Vector2i(1024, 1366), Vector2i(507, 834)]:
		viewport.size = dimensions
		for id in ["home", "memory", "watermelon", "uno"]:
			if id == "home":
				app.show_home()
			else:
				app.open_game(id)
			await create_timer(0.9 if id == "memory" else 0.15).timeout
			if dimensions == Vector2i(390, 844):
				app.apply_safe_area(Rect2i(0, 141, 1170, 2289), Vector2i(1170, 2532))
			else:
				app.apply_safe_area(Rect2i(0, 48, dimensions.x * 2, dimensions.y * 2 - 88), dimensions * 2)
			await create_timer(0.1).timeout
			await RenderingServer.frame_post_draw
			viewport.get_texture().get_image().save_png("/tmp/yiyi-apple-%dx%d-%s.png" % [dimensions.x, dimensions.y, id])
	viewport.queue_free()
	await process_frame
	quit()

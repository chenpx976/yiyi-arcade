extends SceneTree

func _init() -> void:
	call_deferred("capture")

func snap(label: String) -> void:
	await create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/yiyi-refined-" + label + ".png")

func capture() -> void:
	ArcadeProgress.storage_path = "user://capture_refinements.cfg"
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	app.open_game("memory")
	await create_timer(0.9).timeout
	await snap("memory")
	app.screen.choose_mode()
	await snap("modes")
	app.screen.get_child(app.screen.get_child_count() - 1).close()
	app.open_game("watermelon")
	await create_timer(0.2).timeout
	var board: FruitBoard = app.screen.board
	var fruit := board.spawn(4, Vector2(140, 100))
	fruit.freeze = true
	fruit.age = 2
	fruit.overflow_time = 0.3
	await snap("danger")
	app.open_game("uno")
	await create_timer(0.2).timeout
	app.screen.rules.hands[0] = [{"color": 0, "value": "2"}, {"color": -1, "value": "wild"}]
	app.screen.refresh()
	await snap("uno")
	app.screen.pause_game()
	await snap("pause")
	app.screen.get_child(app.screen.get_child_count() - 1).close()
	app.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArcadeProgress.storage_path))
	quit()

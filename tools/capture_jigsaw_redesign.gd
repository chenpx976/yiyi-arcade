extends SceneTree
func _init() -> void: call_deferred("capture")
func capture() -> void:
	ArcadeProgress.storage_path = "user://test_jigsaw_capture.cfg"
	root.size = Vector2i(440, 956)
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	app.open_game("jigsaw")
	var game: JigsawGame = app.screen
	game.muted = true
	for dimensions in [Vector2i(440,956), Vector2i(320,568), Vector2i(834,1194)]:
		root.size = dimensions
		for n in [3,4,5]:
			game.dimension = n
			game.new_round()
			await create_timer(0.4).timeout
			game._hint()
			await create_timer(0.4).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("/tmp/jigsaw-new-%dx%d-%d.png" % [dimensions.x,dimensions.y,n])
	app.queue_free()
	await process_frame
	quit()

extends SceneTree
var vp: SubViewport
var app: Control
func _init() -> void: call_deferred("run")
func settle() -> void:
	for i in range(12): await process_frame
func run() -> void:
	ArcadeProgress.storage_path = "user://immersive_review.cfg"
	ChessGame.settings_path = "user://immersive_review_chess.cfg"
	SpotArcadeGame.save_path = "user://immersive_review_spot.cfg"
	vp = SubViewport.new()
	vp.size = Vector2i(440,780)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	app = preload("res://scenes/main.tscn").instantiate()
	app.store.file_path = "user://immersive_review_library.cfg"
	vp.add_child(app)
	await settle()
	DirAccess.make_dir_recursive_absolute("res://docs/immersive-review/after")
	for id in app.GAMES:
		app.open_game(id)
		await settle()
		if id == "tetris": print("START_RECT ",app.screen.start_button.get_global_rect(), " visible=",app.screen.start_button.visible)
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("res://docs/immersive-review/after/" + id + ".png")
		print("CAPTURE ", id)
	paused = false
	vp.queue_free()
	await process_frame
	quit()

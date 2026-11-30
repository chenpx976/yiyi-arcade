extends SceneTree

func _init() -> void:
	call_deferred("capture")

func capture() -> void:
	ArcadeProgress.storage_path = "user://test_phone_capture.cfg"
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	root.size = Vector2i(440, 956)
	root.add_child(app)
	await process_frame
	# Test fixture: reserve top/bottom UI space; not a measured physical-device inset.
	app.apply_safe_area(Rect2i(0, 62, 440, 860), Vector2i(440, 956))
	var sheet := Image.create(6 * 176, 2 * 383, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("e4e8df"))
	var index := 0
	for id in app.GAMES:
		app.open_game(id)
		await create_timer(1.4 if id == "memory" else 0.25).timeout
		var game: Control = app.screen
		match id:
			"memory": game.flip(0)
			"watermelon": game.board.drop()
			"uno": game._draw_card()
			"gomoku": game._select(Vector2(0.5, 0.5))
			"reversi": game._select(game.board.point_at(game.rules.legal_moves(1)[0]) / game.board.size)
			"2048": game._move(Vector2i.LEFT)
			"tap_match": game._hint()
			"jigsaw": game._tap(game.board.cell_rect(game.board.rules.order.find(game.board.rules.remaining()[0])).get_center() / game.board.size)
			"dice":
				game._change_count()
				game.roll()
				await create_timer(5).timeout
		await create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		picture.save_png("/tmp/yiyi-17-%s.png" % id)
		picture.resize(176, 382, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(picture, Rect2i(0, 0, 176, 382), Vector2i(index % 6 * 176, index / 6 * 383))
		index += 1
	sheet.save_png("/tmp/yiyi-17-overview.png")
	app.queue_free()
	await process_frame
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_phone_capture_memory_campaign.cfg" + suffix))
	quit()

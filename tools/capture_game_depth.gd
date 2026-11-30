extends SceneTree

func _init() -> void:
	call_deferred("capture")

func capture() -> void:
	ArcadeProgress.storage_path = "user://capture_game_depth.cfg"
	var viewport := SubViewport.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.world_2d = World2D.new()
	viewport.size = Vector2i(390, 844)
	root.add_child(viewport)
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	viewport.add_child(app)
	for dimensions in [Vector2i(390, 844), Vector2i(844, 390), Vector2i(834, 1194), Vector2i(1194, 834)]:
		viewport.size = dimensions
		await process_frame
		for id in ["home", "gomoku", "reversi", "ludo", "2048", "tap_match", "snake", "jigsaw"]:
			print("CAPTURE ", dimensions, " ", id)
			if id == "home":
				app.show_home()
			else:
				app.open_game(id)
			await create_timer(0.15).timeout
			if id == "gomoku" or id == "reversi":
				app.screen.ai_enabled = false
				for _i in range(4):
					app.screen._play(app.screen.rules.best_move())
				if id == "reversi":
					var candidate: int = app.screen.rules.legal_moves(app.screen.rules.turn)[0]
					app.screen._select(app.screen.board.point_at(candidate) / app.screen.board.size)
			elif id == "2048":
				app.screen.rules.cells.assign([2, 4, 8, 16, 0, 4, 16, 32, 0, 0, 64, 128, 0, 0, 0, 256])
				app.screen._refresh()
			elif id == "ludo":
				app.screen.rules.planes = [[16, 30, -1, 55], [5, -1, -1, 20], [-1, 12, -1, -1], [22, -1, -1, -1]]
				app.screen.rules.roll(6)
				app.screen._refresh()
				app.screen._select_plane(app.screen.board.position_for(0, 0, 16) / app.screen.board.size)
			elif id == "tap_match":
				app.screen.level = 4
				app.screen.new_round()
				app.screen.rules.select(app.screen.rules.solution[0])
				app.screen.rules.select(app.screen.rules.solution[1])
				app.screen._refresh()
			elif id == "jigsaw":
				app.screen.dimension = 5
				app.screen.new_round()
				app.screen.rules.drop(0, 0)
				app.screen.rules.drop(1, 1)
				app.screen._refresh()
			await create_timer(0.4).timeout
			await process_frame
			RenderingServer.force_draw()
			viewport.get_texture().get_image().save_png("/tmp/yiyi-depth-%dx%d-%s.png" % [dimensions.x, dimensions.y, id])
	viewport.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArcadeProgress.storage_path))
	quit()

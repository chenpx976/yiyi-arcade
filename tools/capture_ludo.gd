extends SceneTree

func _init() -> void:
	call_deferred("capture")

func shot(viewport: SubViewport, label: String) -> void:
	await process_frame
	RenderingServer.force_draw()
	viewport.get_texture().get_image().save_png("/tmp/yiyi-airport-%dx%d-%s.png" % [viewport.size.x, viewport.size.y, label])

func capture() -> void:
	ArcadeProgress.storage_path = "user://capture_airport.cfg"
	var viewport := SubViewport.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.world_2d = World2D.new()
	root.add_child(viewport)
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	viewport.add_child(app)
	for dimensions in [Vector2i(390, 844), Vector2i(844, 390), Vector2i(834, 1194), Vector2i(1194, 834)]:
		viewport.size = dimensions
		app.open_game("ludo")
		var game: LudoGame = app.screen
		game.ai_enabled = false
		game.muted = true
		await create_timer(0.2).timeout
		await shot(viewport, "ready")
		game.rules.planes = [[12, 30, -1, 55], [15, -1, -1, 20], [-1, 12, -1, -1], [22, -1, -1, -1]]
		game.rules.roll(4)
		game._refresh()
		game._select_plane(game.board.position_for(0, 0, 12) / game.board.size)
		await create_timer(0.1).timeout
		await shot(viewport, "route")
		game._choose(0)
		await create_timer(0.3).timeout
		await shot(viewport, "flight")
		await create_timer(0.5).timeout
		await shot(viewport, "return")
		await create_timer(0.6).timeout
	viewport.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArcadeProgress.storage_path))
	quit()

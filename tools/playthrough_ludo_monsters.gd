extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)

func shot(viewport: SubViewport, label: String) -> void:
	await process_frame
	RenderingServer.force_draw()
	viewport.get_texture().get_image().save_png("/tmp/monsters-%dx%d-%s.png" % [viewport.size.x, viewport.size.y, label])

func run() -> void:
	ArcadeProgress.storage_path = "user://monster_playthrough.cfg"
	var viewport := SubViewport.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.world_2d = World2D.new()
	root.add_child(viewport)
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	viewport.add_child(app)
	app.open_game("ludo")
	var game: LudoGame = app.screen
	game.ai_enabled = false
	game.muted = true
	for dimensions in [Vector2i(390, 844), Vector2i(844, 390), Vector2i(834, 1194), Vector2i(1194, 834)]:
		viewport.size = dimensions
		await create_timer(0.15).timeout
		for player in range(4):
			game.new_round()
			game.rules.turn = player
			game.rules.planes[player][0] = 12
			var victim := (player + 1) % 4
			game.rules.planes[victim][0] = 15
			game.rules.roll(4)
			game._refresh()
			var point: Vector2 = game.board.position_for(player, 0, 12) / game.board.size
			game.board.tapped.emit(point)
			check(game.board.selected == 0, "Selection failed for %d at %s" % [player, dimensions])
			game.board.tapped.emit(point)
			check(game.busy and game.board.captured.size() == 1, "Capture did not begin")
			check(game.roll_button.disabled, "Roll enabled during animation")
			await create_timer(0.15).timeout
			await shot(viewport, "%d-moving" % player)
			# Rotate mid-move and restore, exercising normalized animation positions.
			viewport.size = Vector2i(dimensions.y, dimensions.x)
			await process_frame
			viewport.size = dimensions
			await create_timer(0.22).timeout
			await shot(viewport, "%d-impact" % player)
			await create_timer(0.18).timeout
			await shot(viewport, "%d-return" % player)
			await create_timer(0.6).timeout
			check(not game.busy, "Controls stayed locked")
			check(game.rules.planes[victim][0] == -1, "Victim not returned")
			check(game.board.return_progress == 1.0, "Return unfinished")
			check(game.board.clip_contents, "Effects can escape board")
			for button in game.piece_buttons + [game.roll_button]:
				check(button.size.x >= 44 and button.size.y >= 44, "Small hit target")
				check(Rect2(Vector2.ZERO, Vector2(dimensions)).encloses(button.get_global_rect()), "Button outside viewport")
			print("PASS monster=%d viewport=%s" % [player, dimensions])
	viewport.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArcadeProgress.storage_path))
	print("MONSTER PLAYTHROUGH: 16 scenarios, %d failures" % failures.size())
	quit(0 if failures.is_empty() else 1)

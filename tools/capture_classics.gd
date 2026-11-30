extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred("run")

func settle() -> void:
	for _i in range(8): await process_frame

func tap(game: ClassicGame, index: int) -> void:
	var at: Vector2 = game.board.global_position + game.board.point_at(index) * game.board.size
	for pressed in [true, false]:
		var event := InputEventScreenTouch.new()
		event.index = 0
		event.position = at
		event.pressed = pressed
		game.get_viewport().push_input(event, true)

func click_button(button: Button) -> void:
	var at := button.get_global_rect().get_center()
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.pressed = pressed
		button.get_viewport().push_input(event, true)

func save(viewport: SubViewport, name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var error := viewport.get_texture().get_image().save_png("/tmp/yiyi-classics-" + name + ".png")
	if error != OK: failures.append("save " + name)

func run() -> void:
	ArcadeProgress.storage_path = "user://capture_classics_progress.cfg"
	var viewport := SubViewport.new()
	viewport.size = Vector2i(440, 956)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.world_2d = World2D.new()
	root.add_child(viewport)
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	app.store.file_path = "user://capture_classics_library.cfg"
	viewport.add_child(app)
	await settle()
	for dimensions in [Vector2i(440, 956), Vector2i(440, 780), Vector2i(320, 568), Vector2i(320, 472), Vector2i(834, 1194), Vector2i(507, 1024)]:
		viewport.size = dimensions
		await settle()
		for id in ClassicGame.CATALOG:
			app.open_game(id)
			await settle()
			var game: ClassicGame = app.screen
			if game.controls.get_global_rect().end.y > dimensions.y or game.controls.get_global_rect().end.x > dimensions.x:
				failures.append("controls overflow %s %s" % [id, dimensions])
			if game.board.get_global_rect().end.x > dimensions.x:
				failures.append("board overflow %s %s" % [id, dimensions])
			await save(viewport, "%dx%d-%s-start" % [dimensions.x, dimensions.y, id])
			match id:
				"tetris":
					click_button(game.start_button)
					for i in range(8):
						game._direction(Vector2i.LEFT if i % 2 else Vector2i.RIGHT)
						game._drop()
					if not game.running: failures.append("tetris start button")
				"bubble":
					var at := game.board.global_position + Vector2(0.5, 0.3) * game.board.size
					for pressed in [true, false]:
						var event := InputEventScreenTouch.new()
						event.position = at
						event.pressed = pressed
						viewport.push_input(event, true)
					if not game.rules.flying: failures.append("bubble tap")
					await create_timer(0.9).timeout
				"mole":
					click_button(game.start_button)
					await create_timer(0.1).timeout
					for i in range(9):
						if game.rules.active[i] > 0: tap(game, i)
					if game.rules.hits == 0: failures.append("mole tap")
					game.rules.active[4] = 1
				"breakout":
					click_button(game.start_button)
					if not game.rules.flying: failures.append("breakout serve")
					var event := InputEventScreenTouch.new()
					event.position = game.board.global_position + game.board.size * Vector2(0.5, 0.9)
					event.pressed = true
					viewport.push_input(event, true)
					var drag := InputEventScreenDrag.new()
					drag.position = game.board.global_position + game.board.size * Vector2(0.75, 0.9)
					viewport.push_input(drag, true)
					event.position = drag.position
					event.pressed = false
					viewport.push_input(event, true)
					if game.rules.paddle < 280: failures.append("breakout drag")
				"sokoban":
					game.level = 7
					game.new_round()
					game._hint()
					if not game.hints.is_empty(): tap(game, game.hints[0])
					if game.rules.moves != 1: failures.append("sokoban tap")
				"link":
					game.level = 8
					game.new_round()
					for _i in range(4):
						var pair: Array = game.rules.hint()
						if pair.size() == 2:
							tap(game, pair[0])
							tap(game, pair[1])
					if game.rules.moves != 4: failures.append("link taps")
				"spot":
					game.level = 8
					game.new_round()
					for i in range(3): tap(game, game.rules.differences[i])
					if game.rules.found.size() != 3: failures.append("spot taps")
				"mines":
					game.level = 8
					game.new_round()
					tap(game, 14)
					game._toggle_flag()
					tap(game, game.rules.mines[0])
					if game.rules.flags.size() != 1: failures.append("mines flag tap")
			await settle()
			await save(viewport, "%dx%d-%s-play" % [dimensions.x, dimensions.y, id])
			if dimensions == Vector2i(440, 956) and id in ["tetris", "bubble", "mole", "breakout"]:
				match id:
					"tetris":
						for y in range(6, 20):
							for x in range(9): game.rules.cells[y * 10 + x] = (x + y) % 7 + 1
					"bubble":
						game.level = 8
						game.new_round()
					"mole":
						game.rules.hits = 20
						game.rules.score = 200
						game.rules.remaining = 0.2
					"breakout":
						game.rules.bricks.assign([Rect2(150, 100, 60, 20)])
						game.rules.colors.assign([0])
						game.rules.ball = Vector2(180, 145)
						game.rules.velocity = Vector2(0, -300)
				game._refresh()
				await save(viewport, id + "-late")
				if id == "tetris":
					game.rules.cells.fill(1)
					game.rules._spawn()
				elif id == "bubble":
					game.rules.cells.fill(0)
					game.rules.cells[0] = 1
					game.rules.cells[1] = 1
					game.rules.current = 1
					game.rules.place(2)
				await create_timer(0.4).timeout
				game._check_end()
				await settle()
				if not game.round_over: failures.append(id + " terminal state")
				await save(viewport, id + "-result")
			# Exercise a real winning board / result UI, without changing player saves.
			if dimensions.x == 440 and dimensions.y == 956 and id in ["sokoban", "link", "spot", "mines"]:
				for _step in range(90):
					if game.round_over: break
					match id:
						"sokoban": game._direction(game.rules.hint())
						"link":
							var pair: Array = game.rules.hint()
							if pair.size() != 2: break
							tap(game, pair[0])
							tap(game, pair[1])
						"spot": tap(game, game.rules.hint())
						"mines":
							game.flag_mode = false
							tap(game, game.rules.hint())
				if not game.round_over: failures.append(id + " completion")
				await settle()
				await save(viewport, id + "-result")
			app.apply_game_route("")
			await settle()
	print("CLASSIC RENDER/INPUT: ", "PASS" if failures.is_empty() else failures)
	viewport.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArcadeProgress.storage_path))
	quit(0 if failures.is_empty() else 1)

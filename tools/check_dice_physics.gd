extends SceneTree

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	app.open_game("dice")
	var game: DiceGame = app.screen
	game.muted = true
	var failures := 0
	for count in [1, 2, 3]:
		game.count = count
		for seed_value in range(1, 5):
			game.new_round()
			await physics_frame
			game.board.physics.rng.seed = seed_value
			game.roll()
			for _frame in range(1250):
				await physics_frame
				if not game.rolling:
					break
			print("PHYSICS ", count, " seed ", seed_value, " time ", game.elapsed, " faces ", game.values, " valid ", game.has_result, " floor ", game.board.physics.floor_hits, " walls ", game.board.physics.wall_hits, " dice ", game.board.physics.dice_hits)
			for body in game.board.physics.bodies:
				print("BODY ", body.position, " velocity ", body.linear_velocity.length(), " contacts ", body.get_contact_count())
			if not game.has_result and not game.status_label.text.contains("斜卡"):
				failures += 1
	quit(1 if failures > 0 else 0)

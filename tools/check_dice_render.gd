extends SceneTree

func _init() -> void: call_deferred("run")

func run() -> void:
	ArcadeProgress.storage_path = "user://test_dice_render.cfg"
	root.size = Vector2i(440, 956)
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	app.open_game("dice")
	var game: DiceGame = app.screen
	game.muted = true
	game._set_count(3)
	if "--opaque" in OS.get_cmdline_user_args():
		for body in game.board.physics.bodies:
			body.get_child(1).get_node("DiceShell").material_override = StandardMaterial3D.new()
	await create_timer(2).timeout
	game.roll()
	for sample in range(6):
		await create_timer(1).timeout
		print("DICE_RENDER fps=", Engine.get_frames_per_second(), " cpu_ms=", Performance.get_monitor(Performance.TIME_PROCESS) * 1000, " rolling=", game.rolling)
	app.queue_free()
	await process_frame
	quit()

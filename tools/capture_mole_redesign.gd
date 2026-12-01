extends SceneTree

func _init() -> void:
	call_deferred("run")

func tap_at(game: Control, index: int, canceled: bool = false) -> void:
	var p: Vector2 = game.board.global_position + game.board.hole(index) - Vector2(0,15)
	for pressed in [true,false]:
		var event := InputEventScreenTouch.new()
		event.index = 0
		event.position = p
		event.pressed = pressed
		event.canceled = canceled and not pressed
		Input.parse_input_event(event)
		await process_frame

func run() -> void:
	ArcadeProgress.storage_path = "user://test_mole_capture.cfg"
	var game = load("res://scripts/games/mole_arcade_game.gd").new()
	root.add_child(game)
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for dimensions in [Vector2i(440,956),Vector2i(440,780),Vector2i(320,568),Vector2i(768,1024),Vector2i(390,700)]:
		var score_before: int = game.rules.score
		root.size = dimensions
		root.content_scale_size = dimensions
		await create_timer(0.25).timeout
		assert(game.rules.score == score_before)
		game.new_round()
		game.rules.wave = 3
		game.rules.configure_wave()
		game.rules.running = true
		game.rules.spawn_clock = 100
		for i in range(9):
			game.rules.spawn(i, i % 4)
			game.rules.ages[i] = 0.3
		await tap_at(game,0,true)
		assert(game.rules.hits == 0)
		await tap_at(game,0)
		assert(game.rules.hits == 1)
		await tap_at(game,2)
		assert(game.rules.armor[2] == 1)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://docs/redesign/mole/%dx%d.png" % [dimensions.x,dimensions.y])
		assert(game.board.get_global_rect().end.y < dimensions.y)
		var before: float = game.rules.remaining
		paused = true
		await create_timer(0.1,true).timeout
		assert(game.rules.remaining == before)
		paused = false
	root.size = Vector2i(440,780)
	root.content_scale_size = root.size
	await create_timer(0.2).timeout
	game.new_round()
	game.rules.running = true
	game.rules.spawn_clock = 100
	game.rules.spawn(4,0)
	for frame in range(24):
		if frame == 10: await tap_at(game,4)
		await create_timer(0.035).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/mole-animation-%02d.png" % frame)
	game.new_round()
	assert(game.board.effects.is_empty())
	assert(game.rules.hits == 0)
	print("MOLE CAPTURE PASS: 5 sizes, touch/cancel, helmet, pause, restart")
	quit()

extends SceneTree

func _init() -> void:
	call_deferred("run")

func tap(button: Button) -> void:
	var point := button.get_global_rect().get_center()
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.pressed = pressed
		root.push_input(event)
		await process_frame

func run() -> void:
	ArcadeProgress.storage_path = "/tmp/yiyi-result-preview.cfg"
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute("/tmp/yiyi-result-preview_memory_campaign.cfg" + suffix)
	root.size = Vector2i(440, 956)
	root.content_scale_size = Vector2i(440, 956)
	var game := MemoryGame.new()
	game.campaign_enabled = true
	game.muted = true
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(game)
	await wait_ready(game)
	for kind in MemoryLevels.order_for(game.spec):
		game.flip(game.deck.find(kind))
		game.flip(game.deck.rfind(kind))
		await create_timer(0.6).timeout
	await create_timer(2.0).timeout
	assert(game.round_over and paused)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/memory-result-440.png")
	await tap(game.modal.find_child("PrimaryAction", true, false))
	assert(game.level_id == 2 and not paused and not game.round_over)
	for entry in [[Vector2i(320, 568), 50, 2], [Vector2i(440, 780), 99, 1], [Vector2i(834, 1194), 100, 3]]:
		for id in range(1, entry[1]): game.journey.record(id, 3, 8, 10, 100)
		root.size = entry[0]
		root.content_scale_size = entry[0]
		game.start_level(entry[1])
		await wait_ready(game)
		game.moves = game.spec.three_moves if entry[2] == 3 else (game.spec.two_moves if entry[2] == 2 else game.spec.two_moves + 10)
		game.elapsed = 38
		game.best_combo = 8
		game.score = 1280
		game.matched.assign(range(game.deck.size()))
		game._campaign_result(true)
		await create_timer(1.8).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/memory-result-%d.png" % entry[0].x)
		var panel: Control = game.modal.find_child("RewardPanel", true, false)
		assert(panel.get_global_rect().end.x <= root.size.x)
		assert(panel.get_global_rect().end.y <= root.size.y)
		(game.modal as GameMenu).close()
		await process_frame
	game.start_level(1)
	await wait_ready(game)
	game._campaign_result(false)
	await create_timer(1.5).timeout
	await tap(game.modal.find_child("PrimaryAction", true, false))
	assert(not paused and not game.round_over and game.level_id == 1)
	game.free()
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute("/tmp/yiyi-result-preview_memory_campaign.cfg" + suffix)
	print("MEMORY RESULT: rendered 4 sizes / 1–3 stars / chapter & finale; next and retry clicks passed")
	quit()

func wait_ready(game: MemoryGame) -> void:
	for _tick in range(150):
		if not game.locked: return
		await create_timer(0.1).timeout
	assert(false, "Opening preview did not finish")

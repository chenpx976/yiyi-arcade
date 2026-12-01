extends SceneTree

func _init() -> void:
	call_deferred("run")

func tap(card: Control) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = card.get_global_rect().get_center()
		event.pressed = pressed
		root.push_input(event)
		await process_frame

func run() -> void:
	ArcadeProgress.storage_path = "/tmp/yiyi-intro-preview.cfg"
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute("/tmp/yiyi-intro-preview_memory_campaign.cfg" + suffix)
	for entry in [[Vector2i(440, 956), 1], [Vector2i(320, 568), 51], [Vector2i(834, 1194), 91]]:
		root.size = entry[0]
		root.content_scale_size = entry[0]
		var game := MemoryGame.new()
		game.campaign_enabled = true
		game.muted = true
		game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		root.add_child(game)
		for id in range(1, entry[1]): game.journey.record(id, 3, 8, 10, 100)
		game.start_level(entry[1])
		# Sample the actual reveal, independent of startup/rendering latency.
		for _tick in range(100):
			if game.cards[0].face_up: break
			await create_timer(0.04).timeout
		assert(game.locked)
		var visible_count := 0
		for card in game.cards:
			if card.face_up: visible_count += 1
		assert(visible_count > 0 and visible_count <= 4)
		assert(not game.cards.back().face_up)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/memory-wave-%d.png" % entry[1])
		await tap(game.cards[0])
		assert(game.opened.is_empty() and game.elapsed == 0)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/memory-intro-%d.png" % entry[1])
		if entry[1] == 1:
			var original := game.deck.duplicate()
			root.size = Vector2i(440, 780)
			root.content_scale_size = Vector2i(440, 780)
			paused = true
			await create_timer(0.6).timeout
			assert(game.locked and game.deck == original)
			paused = false
		for _tick in range(150):
			if not game.locked: break
			await create_timer(0.1).timeout
		assert(not game.locked and game.elapsed == 0)
		for card in game.cards: assert(not card.face_up and not card.flipping)
		await tap(game.cards[0])
		assert(game.opened.size() == 1)
		game.free()
		await process_frame
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute("/tmp/yiyi-intro-preview_memory_campaign.cfg" + suffix)
	print("INTRO PASS: 16/24/32 cards, blocked preview taps, pause/resize, reveal/hide and playable taps")
	quit()

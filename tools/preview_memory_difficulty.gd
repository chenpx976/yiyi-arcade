extends SceneTree
func _init() -> void:
	call_deferred("run")
func run() -> void:
	ArcadeProgress.storage_path = "/tmp/yiyi-difficulty-check.cfg"
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute("/tmp/yiyi-difficulty-check_memory_campaign.cfg" + suffix)
	root.size = Vector2i(320, 568)
	root.content_scale_size = root.size
	var game := MemoryGame.new()
	game.campaign_enabled = true
	game.muted = true
	root.add_child(game)
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await create_timer(4.8).timeout
	assert(game.difficulty == 2 and not game.locked)
	var original := game.deck.duplicate()
	game.pause_game()
	await process_frame
	var buttons := game.find_children("*", "Button", true, false)
	var choice: Button
	for button in buttons:
		if button.text == "简单": choice = button
	assert(choice != null)
	# Scroll the setting into view on the smallest supported screen.
	var ancestor := choice.get_parent()
	while not ancestor is ScrollContainer: ancestor = ancestor.get_parent()
	ancestor.ensure_control_visible(choice)
	await process_frame
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = choice.get_global_rect().get_center()
		event.pressed = pressed
		root.push_input(event)
		await process_frame
	assert(game.difficulty == 0 and game.round_difficulty == 2)
	assert(game.deck == original)
	assert(MemoryCampaignStore.new().preview_difficulty() == 0)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/memory-difficulty-menu.png")
	for child in game.get_children():
		if child is GameMenu: child.close()
	await process_frame
	for difficulty in [0, 1, 2]:
		game.difficulty = difficulty
		game.restart()
		for tick in range(150):
			if not game.locked: break
			await create_timer(0.1).timeout
		assert(not game.locked and game.round_difficulty == difficulty)
		for card in game.cards: assert(not card.face_up and not card.flipping)
	game.free()
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute("/tmp/yiyi-difficulty-check_memory_campaign.cfg" + suffix)
	print("PASS: small-screen difficulty tap, persisted choice, unchanged active round, all three preview completions")
	quit()

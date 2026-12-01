extends SceneTree
const Game = preload("res://scripts/games/link_arcade_game.gd")
var failures: Array[String] = []
var output := "res://docs/redesign/link-captures/"
func _init() -> void:
	call_deferred("run")
func settle() -> void:
	for i in range(3): await process_frame
func save(v: SubViewport, filename: String) -> void:
	await RenderingServer.frame_post_draw
	v.get_texture().get_image().save_png(output + filename + ".png")
func touch(game: Control, index: int, canceled := false) -> void:
	for down in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = game.board.global_position + game.board.point_at(index) * game.board.size
		event.pressed = down
		event.canceled = canceled and not down
		game.get_viewport().push_input(event, true)
func run() -> void:
	Engine.max_fps = 60
	OS.low_processor_usage_mode = false
	ArcadeProgress.storage_path = "user://capture_link_redesign.cfg"
	DirAccess.make_dir_recursive_absolute(output)
	var v := SubViewport.new()
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	for dimensions in [Vector2i(440,956), Vector2i(440,780), Vector2i(320,568), Vector2i(320,472), Vector2i(834,1194), Vector2i(400,780)]:
		v.size = dimensions
		var game := Game.new()
		game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.add_child(game)
		game.theme = ArcadeUI.make_theme()
		game.set_process(false)
		await settle()
		if game.controls.get_global_rect().end.y > dimensions.y: failures.append("controls overflow " + str(dimensions))
		var pitch: float = minf(game.board.grid_rect().size.x, game.board.grid_rect().size.y) / 6
		if pitch < 43.99: failures.append("tile pitch " + str(pitch))
		for b in game.controls.get_children():
			if b.visible and (b.size.x < 44 or b.size.y < 44): failures.append("button too small")
		await save(v, "%dx%d-start" % [dimensions.x,dimensions.y])
		var pair: Array[int] = game.rules.hint()
		var origin: Vector2 = game.board.global_position + game.board.point_at(pair[0]) * game.board.size
		for data in [[0,true,false],[1,true,false],[1,false,false],[0,false,true]]:
			var contact := InputEventScreenTouch.new()
			contact.index = data[0]
			contact.pressed = data[1]
			contact.canceled = data[2]
			contact.position = origin
			v.push_input(contact,true)
		if game.rules.selected != -1: failures.append("second finger selected")
		var down := InputEventScreenTouch.new()
		down.position = origin
		down.pressed = true
		v.push_input(down,true)
		var drag := InputEventScreenDrag.new()
		drag.position = origin + Vector2(35,0)
		v.push_input(drag,true)
		down.pressed = false
		down.position = drag.position
		v.push_input(down,true)
		if game.rules.selected != -1: failures.append("drag selected")
		touch(game,pair[0],true)
		if game.rules.selected != -1: failures.append("canceled touch selected")
		touch(game,pair[0])
		touch(game,pair[1])
		if game.rules.moves != 1: failures.append("touch match failed")
		# Synthetic mouse events emitted by touch emulation must be ignored.
		for mouse_pressed in [true, false]:
			var mouse := InputEventMouseButton.new()
			mouse.device = -1
			mouse.button_index = MOUSE_BUTTON_LEFT
			mouse.pressed = mouse_pressed
			mouse.position = game.board.point_at(pair[0]) * game.board.size
			game.board._gui_input(mouse)
		if game.rules.selected != -1: failures.append("emulated mouse selected")
		if dimensions == Vector2i(440,956):
			game.set_process(false)
			for frame in range(18):
				await save(v,"animation-%02d" % frame)
				game._process(1.0/30)
			game.set_process(false)
		for i in range(9): game._process(0.1)
		game.mode = 1
		game.level = 8
		game.new_round()
		await settle()
		await save(v,"%dx%d-dense" % [dimensions.x,dimensions.y])
		for count in range(10):
			pair.assign(game.rules.hint())
			touch(game,pair[0])
			touch(game,pair[1])
			for i in range(9): game._process(0.1)
			await process_frame
		await save(v,"%dx%d-late" % [dimensions.x,dimensions.y])
		var old_cells: Array = game.rules.cells.duplicate()
		var serial: int = game.round_serial
		v.size = Vector2i(440,780)
		await settle()
		if game.round_serial != serial or game.rules.cells != old_cells: failures.append("resize changed round")
		game.set_process(true)
		game.pause_game()
		var old_time: float = game.elapsed
		await create_timer(0.15,true).timeout
		if game.elapsed != old_time: failures.append("pause clock advanced")
		for child in game.get_children():
			if child is GameMenu: child.close()
		await settle()
		game.set_process(false)
		game.new_round()
		if game.pending_settle or game.effect_clock > 0: failures.append("restart effects persisted")
		game.mode = 2
		game.new_round()
		game.begun = true
		game.elapsed = 89.95
		game._process(0.1)
		if not game.round_over: failures.append("timed challenge did not finish")
		game.new_round()
		await settle()
		if game.round_over or paused: failures.append("stale result after restart")
		game.queue_free()
		await settle()
	v.queue_free()
	await process_frame
	print("LINK RENDER/INPUT: ", "PASS" if failures.is_empty() else failures)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArcadeProgress.storage_path))
	quit(0 if failures.is_empty() else 1)

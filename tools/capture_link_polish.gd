extends SceneTree
const Game = preload("res://scripts/games/link_arcade_game.gd")
var failures: Array[String] = []
var output := "res://docs/polish/link-captures/"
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
func verify_resume_gate(game: Control, v: SubViewport, filename: String) -> void:
	# Leave normal processing enabled: freezing must come from the resume UI.
	game.set_process(true)
	var old_elapsed: float = game.elapsed
	var old_combo_clock: float = game.combo_clock
	var old_cells: Array = game.rules.cells.duplicate()
	await create_timer(0.25, true).timeout
	if paused or not game.resume_waiting or game.elapsed != old_elapsed or game.combo_clock != old_combo_clock or game.rules.cells != old_cells:
		failures.append("resume advanced before continue: " + filename)
	await save(v, filename)
	# The host owns navigation; prove the fixed back button still receives clicks.
	var back_count := {"value": 0}
	var observe_back := func(): back_count.value += 1
	game.back_requested.connect(observe_back)
	var navigation := game.get_node("NavigationSurface").get_child(0).get_child(0) as Control
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = navigation.get_global_rect().get_center()
		v.push_input(event, true)
	if back_count.value != 1 or not game.resume_waiting: failures.append("resume overlay blocked direct back")
	game.back_requested.disconnect(observe_back)
	var button := game.find_child("LinkResumeButton", true, false) as Button
	if button == null:
		failures.append("missing resume button")
		game.set_process(false)
		return
	if game.board.is_processing_input(): failures.append("board still intercepts resume touch")
	for down in [true, false]:
		var event := InputEventScreenTouch.new()
		event.index = 0
		event.pressed = down
		event.position = button.get_global_rect().get_center()
		v.push_input(event, true)
	if game.resume_waiting or not game.board.is_processing_input(): failures.append("touch did not release resume gate")
	await create_timer(0.2, true).timeout
	if paused or game.resume_waiting or game.elapsed <= old_elapsed or game.combo_clock >= old_combo_clock:
		failures.append("continue did not resume clocks: " + filename)
	game.set_process(false)

func run() -> void:
	Engine.max_fps = 60
	OS.low_processor_usage_mode = false
	ArcadeProgress.storage_path = "user://capture_link_polish.cfg"
	for suffix in ["_link.cfg", "_link.cfg.bak", "_link.cfg.tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ArcadeProgress.storage_path.get_basename() + suffix))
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
		game.mode = 0
		game.level = 1
		game.new_round()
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
		# Match, save during the route animation, destroy and recreate the scene.
		pair.assign(game.rules.hint())
		touch(game, pair[0])
		touch(game, pair[1])
		var saved_ids: Array = game.character_ids.duplicate()
		var saved_cells: Array = game.rules.cells.duplicate()
		var saved_score: int = game.score
		game.back_requested.emit()
		game.queue_free()
		await settle()
		v.size = dimensions
		game = Game.new()
		game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.add_child(game)
		game.theme = ArcadeUI.make_theme()
		game.set_process(false)
		if game.character_ids != saved_ids or game.rules.cells != saved_cells or game.score != saved_score: failures.append("resume changed snapshot")
		await verify_resume_gate(game, v, "%dx%d-resume-gate" % [dimensions.x, dimensions.y])
		for i in range(9): game._process(0.1)
		await settle()
		await save(v, "%dx%d-resumed" % [dimensions.x, dimensions.y])
		pair.assign(game.rules.hint())
		touch(game, pair[0])
		touch(game, pair[1])
		game.new_round()
		if game.pending_settle or game.effect_clock > 0: failures.append("restart effects persisted")
		v.size = dimensions
		await settle()
		# Complete a full non-timed board through injected taps and inspect rewards.
		for match_index in range(18):
			if game.round_over: break
			pair.assign(game.rules.hint())
			touch(game, pair[0])
			touch(game, pair[1])
			for i in range(9): game._process(0.1)
		await settle()
		if not game.round_over: failures.append("full board did not finish")
		await save(v, "%dx%d-result" % [dimensions.x, dimensions.y])
		var completed_level: int = game.level
		for child in game.get_children():
			if child is GameMenu:
				var col := child.get_child(1).get_child(0).get_child(0).get_child(0)
				col.get_child(4).pressed.emit()
		await settle()
		if game.level != completed_level + 1 or game.round_over: failures.append("next garden failed")
		game.mode = 2
		game.new_round()
		game.begun = true
		game.elapsed = 89.95
		game._process(0.1)
		if not game.round_over: failures.append("timed challenge did not finish")
		game.new_round()
		if game.level != 1: failures.append("sprint restart retained stage")
		await settle()
		if game.round_over or paused: failures.append("stale result after restart")
		game.queue_free()
		await settle()
	# Simulate system safe-area padding inside the full device viewport.
	v.size = Vector2i(440, 956)
	var safe := MarginContainer.new()
	safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	safe.add_theme_constant_override("margin_top", 47)
	safe.add_theme_constant_override("margin_bottom", 34)
	v.add_child(safe)
	var safe_game := Game.new()
	safe.add_child(safe_game)
	safe_game.set_process(false)
	await settle()
	if safe_game.board.global_position.y < 47 or safe_game.controls.get_global_rect().end.y > 922: failures.append("safe area overflow")
	await save(v, "440x956-safe-area")
	safe_game.mode = 2
	safe_game.new_round()
	safe_game.begun = true
	safe_game.elapsed = 45.25
	safe_game.combo = 3
	safe_game.combo_clock = 2.5
	var timed_ids: Array = safe_game.character_ids.duplicate()
	safe_game.back_requested.emit()
	safe_game.queue_free()
	await settle()
	safe_game = Game.new()
	safe.add_child(safe_game)
	safe_game.set_process(false)
	if safe_game.mode != 2 or safe_game.elapsed != 45.25 or safe_game.combo != 3 or safe_game.combo_clock != 2.5 or safe_game.character_ids != timed_ids: failures.append("sprint resume lost timer or mapping")
	await verify_resume_gate(safe_game, v, "440x956-sprint-resume-gate")
	# Static mode uses the same explicit resume contract as gravity and sprint.
	safe_game.mode = 0
	safe_game.new_round()
	safe_game.begun = true
	safe_game.elapsed = 12.0
	safe_game.combo = 2
	safe_game.combo_clock = 3.0
	safe_game.back_requested.emit()
	safe_game.queue_free()
	await settle()
	safe_game = Game.new()
	safe.add_child(safe_game)
	await verify_resume_gate(safe_game, v, "440x956-static-resume-gate")
	safe.queue_free()
	await settle()
	v.queue_free()
	await process_frame
	print("LINK RENDER/INPUT: ", "PASS" if failures.is_empty() else failures)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArcadeProgress.storage_path))
	for suffix in ["_link.cfg", "_link.cfg.bak", "_link.cfg.tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ArcadeProgress.storage_path.get_basename() + suffix))
	quit(0 if failures.is_empty() else 1)

extends SceneTree
const Game = preload("res://scripts/games/sokoban_arcade_game.gd")
var failures: Array[String] = []
var output := "res://docs/polish/sokoban-captures/"
func _init() -> void:
	call_deferred("run")
func settle() -> void:
	for _i in range(10): await process_frame
func check(value: bool, message: String) -> void:
	if not value: failures.append(message)
func save(viewport: SubViewport, filename: String) -> void:
	await RenderingServer.frame_post_draw
	var rendered := viewport.get_texture().get_image()
	if filename == "cover": rendered = rendered.get_region(Rect2i(0, 0, 440, 440))
	rendered.save_png(output + filename + ".png")
func touch(viewport: SubViewport, position: Vector2, pressed: bool, index: int = 0, canceled: bool = false) -> void:
	var event := InputEventScreenTouch.new()
	event.position = position
	event.pressed = pressed
	event.index = index
	event.canceled = canceled
	viewport.push_input(event, true)
func click(viewport: SubViewport, button: Button) -> void:
	if button == null:
		failures.append("missing input button")
		return
	touch(viewport, button.get_global_rect().get_center(), true)
	touch(viewport, button.get_global_rect().get_center(), false)
func button_named(node: Node, value: String) -> Button:
	if node == null: return null
	if node is Button and node.text == value: return node
	for child in node.get_children():
		var found := button_named(child, value)
		if found != null: return found
	return null

func run() -> void:
	ArcadeProgress.storage_path = "user://capture_sokoban_polish_progress.cfg"
	DirAccess.make_dir_recursive_absolute(output)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(440, 956)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var game := Game.new()
	game.save_path = "user://capture_sokoban_polish_session.cfg"
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path + suffix))
	game.theme = ArcadeUI.make_theme()
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport.add_child(game)
	await settle()
	for dimensions in [Vector2i(440, 956), Vector2i(440, 780), Vector2i(320, 568), Vector2i(834, 1194), Vector2i(507, 1000)]:
		viewport.size = dimensions
		await settle()
		game.level = 1
		game.new_round()
		await settle()
		check(game.controls.get_global_rect().end.y <= dimensions.y, "dock overflow " + str(dimensions))
		for button in game.controls.get_children():
			check(button.size.x >= 44 and button.size.y >= 44, "small button " + str(dimensions))
		await save(viewport, "%dx%d-start" % [dimensions.x, dimensions.y])
		for button in game.controls.get_children():
			if button.text == "→": click(viewport, button)
		await create_timer(0.25).timeout
		check(game.rules.won, "touch push failed")
		await save(viewport, "%dx%d-win" % [dimensions.x, dimensions.y])
		click(viewport, button_named(game.reward, "撤销最后一步"))
		await settle()
		check(not game.rules.won and game.rules.moves == 0, "undo win failed")
		# Canceled touch, secondary finger, and simulated mouse must not move.
		var point: Vector2 = game.board.get_global_rect().get_center()
		touch(viewport, point, true)
		touch(viewport, point + Vector2(70, 0), true, 1)
		touch(viewport, point + Vector2(70, 0), false, 1)
		touch(viewport, point, false, 0, true)
		check(game.rules.moves == 0, "canceled/multitouch moved")
		var fake := InputEventMouseButton.new()
		fake.device = -1
		fake.button_index = MOUSE_BUTTON_LEFT
		fake.pressed = true
		game.board._gui_input(fake)
		check(not game.board.mouse_down, "simulated mouse accepted")
		# Actual swipe gesture on the board.
		touch(viewport, point, true)
		var drag := InputEventScreenDrag.new()
		drag.position = point + Vector2(65, 0)
		viewport.push_input(drag, true)
		touch(viewport, point + Vector2(65, 0), false)
		await create_timer(0.25).timeout
		check(game.rules.won, "swipe failed")
		game._close_reward()
		game.level = 7
		game.new_round()
		await settle()
		check(not paused, "restart left tree paused")
		await save(viewport, "%dx%d-middle" % [dimensions.x, dimensions.y])
		game.level = 12
		game.new_round()
		await settle()
		await save(viewport, "%dx%d-late" % [dimensions.x, dimensions.y])
		var before: Array = game.rules.boxes.duplicate()
		viewport.size = Vector2i(dimensions.y, dimensions.x)
		await settle()
		game._direction(Vector2i.UP)
		check(game.rules.moves == 0 and game.orientation_paused, "orientation pause failed")
		viewport.size = dimensions
		await settle()
		check(game.rules.boxes == before, "resize reset board")
	# Follow the complete dense last level using injected dock presses.
	var solution: Dictionary = game.rules.solve()
	for digit in solution.path:
		click(viewport, button_named(game, ["↑", "→", "↓", "←"][int(digit)]))
		await create_timer(0.19).timeout
	check(game.rules.won and is_instance_valid(game.reward), "dense touch solution failed")
	await save(viewport, "final-reward")
	game._close_reward()
	game.level = 1
	game.new_round()
	await settle()
	click(viewport, button_named(game, "→"))
	await create_timer(0.25).timeout
	click(viewport, button_named(game.reward, "下一关 →"))
	await settle()
	check(game.level == 2 and game.rules.moves == 0 and not paused, "next-level action failed")
	viewport.size = Vector2i(320, 568)
	await settle()
	game._browse_levels()
	await settle()
	await save(viewport, "handbook")
	check(button_named(game, "回到当前棋盘").get_global_rect().end.x <= 320, "handbook overflow")
	click(viewport, button_named(game, "01 第一份订单 · ★★★ · 1 推\n目标 1 推"))
	await settle()
	check(game.level == 1 and game.rules.moves == 0 and not paused, "handbook selection failed")
	# Simulated safe-area insets on the game's own page margin.
	viewport.size = Vector2i(440, 956)
	var safe_margin: MarginContainer = game.page.get_parent()
	safe_margin.add_theme_constant_override("margin_top", 59)
	safe_margin.add_theme_constant_override("margin_bottom", 34)
	game._layout()
	await settle()
	check(game.controls.get_global_rect().end.y <= 922, "safe-area dock overflow")
	await save(viewport, "safe-area")
	safe_margin.add_theme_constant_override("margin_top", 8)
	safe_margin.add_theme_constant_override("margin_bottom", 8)
	# Hint produces a visible legal direction; stale results cannot affect a restart.
	game.level = 3
	game.new_round()
	game._hint()
	while not game.hint_job.is_empty():
		await process_frame
	check(game.hint_direction != Vector2i.ZERO, "hint failed")
	await save(viewport, "hint")
	check(not game.teaching.is_empty(), "teaching focus missing")
	var first_direction: Vector2i = game.hint_direction
	game._direction(first_direction)
	await create_timer(0.2).timeout
	check(not game.teaching.is_empty(), "walking lost the teaching plan")
	game._hint()
	game.new_round()
	while not game.hint_job.is_empty(): await process_frame
	check(game.hint_direction == Vector2i.ZERO, "stale hint survived restart")
	viewport.size = Vector2i(440, 780)
	await settle()
	game.level = 1
	game.new_round()
	game.set_process(false)
	game._direction(Vector2i.RIGHT)
	for frame in range(12):
		await save(viewport, "animation-%02d" % frame)
		game._process(1.0 / 60.0)
	game.new_round()
	game._direction(Vector2i.RIGHT)
	game._process(0.04)
	check(game.motion > 0, "restart fixture was not animating")
	game.new_round()
	game.set_process(true)
	await create_timer(0.3).timeout
	check(not is_instance_valid(game.reward) and game.rules.moves == 0, "animation restart produced stale reward")
	var cover := preload("res://scripts/ui/sokoban_arcade_cover.gd").new()
	cover.size = Vector2(440, 440)
	viewport.add_child(cover)
	await settle()
	await save(viewport, "cover")
	cover.queue_free()
	await settle()
	game._close_reward()
	game.level = 4
	game.new_round()
	game._direction(Vector2i.RIGHT)
	# Pause freezes the current interpolation; restarting discards it.
	game.pause_game()
	var frozen: float = game.motion
	await create_timer(0.1).timeout
	check(game.motion == frozen, "pause advanced animation")
	viewport.size = Vector2i(780, 440)
	await settle()
	viewport.size = Vector2i(440, 780)
	await settle()
	check(paused and game.motion == frozen, "rotation lost existing menu pause")
	for child in game.get_children():
		if child is GameMenu: child.close()
	await settle()
	var saved_player: int = game.rules.player
	var saved_route: String = game.route
	var save_path: String = game.save_path
	game.queue_free()
	await settle()
	var restored := Game.new()
	restored.save_path = save_path
	restored.theme = ArcadeUI.make_theme()
	restored.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport.add_child(restored)
	await settle()
	check(restored.rules.player == saved_player and restored.route == saved_route, "session restore failed")
	restored._undo()
	check(restored.rules.moves == 0, "restored undo failed")
	var returned := [false]
	restored.back_requested.connect(func(): returned[0] = true)
	restored.pause_game()
	await settle()
	var leave_button := button_named(restored, "返回游戏列表")
	if leave_button == null: leave_button = button_named(restored, "结束本局，返回列表")
	click(viewport, leave_button)
	check(returned[0] and not paused, "return action failed")
	restored.level = 1
	restored.new_round()
	await settle()
	restored._direction(Vector2i.RIGHT)
	await create_timer(0.25).timeout
	var recorded: int = restored.profile.value("sokoban", "played")
	restored._close_reward()
	restored.queue_free()
	await settle()
	var completed := Game.new()
	completed.save_path = save_path
	completed.theme = ArcadeUI.make_theme()
	completed.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport.add_child(completed)
	await settle()
	check(completed.rules.won and is_instance_valid(completed.reward), "completed session did not restore reward")
	check(completed.profile.value("sokoban", "played") == recorded, "completed resume duplicated profile reward")
	completed._close_reward()
	print("SOKOBAN RENDER/INPUT: ", "PASS" if failures.is_empty() else failures)
	viewport.queue_free()
	await process_frame
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path + suffix))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArcadeProgress.storage_path))
	quit(0 if failures.is_empty() else 1)

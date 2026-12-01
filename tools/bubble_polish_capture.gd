extends SceneTree
const Game = preload("res://scripts/games/bubble_arcade_game.gd")
var failures: Array[String] = []
func _init() -> void: call_deferred("run")
func settle() -> void:
	for i in range(12): await process_frame
func save(view: SubViewport, label: String) -> void:
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png("res://docs/polish/bubble-captures/" + label + ".png")
func touch(view: SubViewport, p: Vector2, down: bool, canceled: bool = false, index: int = 0) -> void:
	var e := InputEventScreenTouch.new()
	e.position = p
	e.pressed = down
	e.canceled = canceled
	e.index = index
	view.push_input(e, true)
func run() -> void:
	ArcadeProgress.storage_path = "user://capture_bubble_polish.cfg"
	for suffix in ["", ".tmp", ".bak"]: DirAccess.remove_absolute(ProjectSettings.globalize_path("user://capture_bubble_polish_bubble_campaign.cfg" + suffix))
	var view := SubViewport.new()
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.size = Vector2i(440, 956)
	root.add_child(view)
	var game := Game.new()
	game.theme = ArcadeUI.make_theme()
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.add_child(game)
	await create_timer(1.0).timeout
	for dimensions in [Vector2i(440, 956), Vector2i(440, 780), Vector2i(320, 568), Vector2i(320, 472), Vector2i(834, 1194), Vector2i(400, 780)]:
		view.size = dimensions
		game.level = 8 if dimensions.x == 320 or dimensions.x == 834 else 1
		game.new_round()
		await settle()
		if game.controls.get_global_rect().end.y > dimensions.y: failures.append("dock overflow " + str(dimensions))
		if game.swap_button.size.x < 44 or game.swap_button.size.y < 44: failures.append("small target")
		await save(view, "%dx%d" % [dimensions.x, dimensions.y])
		var p: Vector2 = game.board.global_position + game.board.offset() + Vector2(100, 240) * game.board.factor()
		touch(view, p, true)
		touch(view, p, true, false, 1)
		touch(view, p, false, false, 1)
		if game.rules.shots_used != 0: failures.append("second finger fired")
		touch(view, p, false, true)
		if game.rules.shots_used != 0: failures.append("cancel fired")
		touch(view, p, true)
		var drag := InputEventScreenDrag.new()
		drag.position = p + Vector2(35, 0)
		view.push_input(drag, true)
		await settle()
		touch(view, drag.position, false)
		if game.rules.shots_used != 1: failures.append("drag not one shot " + str(dimensions))
		var serial := game.round_serial
		view.size = Vector2i(dimensions.x, dimensions.y - 20)
		await settle()
		if serial != game.round_serial: failures.append("resize restarted")
		game.pause_game()
		var ball: Vector2 = game.rules.ball
		await create_timer(0.15, true).timeout
		if game.rules.ball != ball: failures.append("pause advanced")
		for child in game.get_children():
			if child is GameMenu: child.close()
		await settle()
		game.new_round()
		touch(view, p, true)
		touch(view, p, false)
		if game.rules.shots_used != 1: failures.append("tap not one shot")
		game.new_round()
		if game.phase != "aim" or game.rules.flying: failures.append("restart retains animation")
	# Play real authored early/middle/late levels with injected touches.
	for chosen in [1, 4, 8]:
		view.size = Vector2i(440, 780)
		game.level = chosen
		game.new_round()
		game.set_process(false)
		await settle()
		while not game.rules.ended:
			var best := -INF
			var aim := Vector2.ZERO
			var use_swap := false
			for swap in [false, true]:
				for degrees in range(-75, 76, 2):
					var target: Vector2 = game.rules.launch + Vector2(sin(deg_to_rad(degrees)), -cos(deg_to_rad(degrees))) * 400
					var route: Dictionary = game.rules.trace(target)
					if route.slot < 0: continue
					var r := ClassicBubbleRules.new()
					r.start(chosen)
					r.campaign = true
					r.cells.assign(game.rules.cells)
					r.targets.assign(game.rules.targets)
					var shot_color: int = game.rules.upcoming if swap else game.rules.current
					r.current = shot_color
					r.place(route.slot)
					var merit: float = r.last_pop.size() * 3 + r.last_drop.size() * 5 + r.rescued * 20
					if r.won: merit += 1000
					if r.last_pop.is_empty(): merit += r.connected(route.slot, shot_color).size() * 0.7 - r.center(route.slot).y * 0.002
					if merit > best:
						best = merit
						aim = game.rules.launch + (target - game.rules.launch) * 0.5
						use_swap = swap
			if use_swap: game._swap()
			var at: Vector2 = game.board.global_position + game.board.offset() + aim * game.board.factor()
			touch(view, at, true)
			touch(view, at, false)
			if game.phase != "flight": failures.append("solution touch failed"); break
			for tick in range(300):
				game._process(1.0 / 30)
				if game.phase == "aim": break
			if game.rules.shots_used == 2: await save(view, "level-%d-middle" % chosen)
		if not game.rules.won: failures.append("authored level not won %d" % chosen)
		await settle()
		await save(view, "level-%d-result" % chosen)
		if chosen < 8:
			for child in game.get_children():
				if child is GameMenu:
					var next: Button = child.get_child(1).get_child(0).get_child(0).get_child(0).get_child(2)
					touch(view, next.get_global_rect().get_center(), true)
					touch(view, next.get_global_rect().get_center(), false)
			await settle()
			if game.level != chosen + 1 or game.rules.shots_used != 0: failures.append("next level action")
		for child in game.get_children():
			if child is GameMenu: child.close()
		await settle()
	game.set_process(true)
	view.size = Vector2i(320, 568)
	await settle()
	game._level_menu()
	await settle()
	await save(view, "route-320x568")
	for child in game.get_children():
		if child is GameMenu: child.close()
	await settle()
	# Return/re-enter uses the same stable board and ammunition.
	game.level = 4
	game.new_round()
	game._fire(Vector2(170, 100))
	for tick in range(300):
		game._process(1.0 / 30)
		if game.phase == "aim": break
	var saved_cells: Array = game.rules.cells.duplicate()
	var saved_rng: int = game.rules.rng.state
	var returned := [false]
	game.back_requested.connect(func(): returned[0] = true)
	game.back_requested.emit()
	if not returned[0]: failures.append("return signal")
	game.queue_free()
	await settle()
	game = Game.new()
	game.theme = ArcadeUI.make_theme()
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.add_child(game)
	await settle()
	if game.rules.cells != saved_cells or game.rules.rng.state != saved_rng: failures.append("reentry changed saved round")
	await save(view, "resumed")
	# Simulate top 62 / bottom 34 logical-point safe insets without editing global UI.
	view.size = Vector2i(440, 956)
	game.offset_top = 62
	game.offset_bottom = -34
	await settle()
	await save(view, "safe-area")
	if game.controls.get_global_rect().end.y > 922: failures.append("safe area overflow")
	game.offset_top = 0
	game.offset_bottom = 0
	# Fail with one remaining shot, then activate the actual retry button.
	game.new_round()
	game.rules.shots_left = 1
	game._fire(Vector2(30, 300))
	for i in range(150):
		game._process(1.0 / 30)
		if game.round_over: break
	await settle()
	await save(view, "retry")
	if not game.round_over: failures.append("failure did not open result")
	for child in game.get_children():
		if child is GameMenu:
			var retry: Button = child.get_child(1).get_child(0).get_child(0).get_child(0).get_child(3)
			touch(view, retry.get_global_rect().get_center(), true)
			touch(view, retry.get_global_rect().get_center(), false)
	await settle()
	if game.round_over or game.rules.shots_used != 0: failures.append("retry button failed")
	# Reproducible pop -> hanging drop demonstration, real firing gesture.
	view.size = Vector2i(440, 780)
	game.level = 3
	game.new_round()
	await settle()
	game.rules.cells.fill(0)
	game.rules.cells[3] = 1
	game.rules.cells[11] = 1
	game.rules.cells[12] = 2
	game.rules.cells[20] = 2
	game.rules.targets.assign([20])
	game.rules.target_total = 1
	game.rules.current = 1
	game.rules.upcoming = 2
	game.aim_point = Vector2(160, 50)
	for degrees in range(-60, 61):
		var at: Vector2 = game.rules.launch + Vector2(sin(deg_to_rad(degrees)), -cos(deg_to_rad(degrees))) * 180
		var route: Dictionary = game.rules.trace(at)
		if route.slot < 0: continue
		game.rules.cells[route.slot] = 1
		var count: int = game.rules.connected(route.slot, 1).size()
		game.rules.cells[route.slot] = 0
		if count >= 3:
			game.aim_point = at
			break
	game.set_process(false)
	await save(view, "animation-before")
	var shot: Vector2 = game.board.global_position + game.board.offset() + game.aim_point * game.board.factor()
	touch(view, shot, true)
	touch(view, shot, false)
	for frame in range(60):
		game._process(1.0 / 30)
		if frame % 10 == 0: await save(view, "animation-%02d" % frame)
		if game.round_over: break
	if not game.rules.won: failures.append("animation fixture did not win")
	for child in game.get_children():
		if child is GameMenu: child.close()
	await settle()
	var cover := preload("res://scripts/ui/bubble_arcade_cover.gd").new()
	cover.size = Vector2(440, 440)
	view.add_child(cover)
	await settle()
	await save(view, "cover")
	print("BUBBLE RENDER/INPUT: ", "PASS" if failures.is_empty() else failures)
	view.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArcadeProgress.storage_path))
	for suffix in ["", ".tmp", ".bak"]: DirAccess.remove_absolute(ProjectSettings.globalize_path("user://capture_bubble_polish_bubble_campaign.cfg" + suffix))
	quit(0 if failures.is_empty() else 1)

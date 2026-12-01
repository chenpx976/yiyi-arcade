extends SceneTree
var failures: Array[String] = []
var viewport: SubViewport
var game: SpotArcadeGame
const OUT := "res://docs/polish/spot-captures/"
func _init() -> void:
	call_deferred("run")
func settle() -> void:
	for _i in range(12): await process_frame
func save_image(name: String) -> void:
	await RenderingServer.frame_post_draw
	viewport.get_texture().get_image().save_png(OUT + name + ".png")
func touch(point: Vector2, down: bool, canceled: bool = false, index: int = 0) -> void:
	var event := InputEventScreenTouch.new()
	event.position = point
	event.pressed = down
	event.canceled = canceled
	event.index = index
	viewport.push_input(event, true)
func tap(point: Vector2) -> void:
	touch(point, true)
	touch(point, false)
func point_for(index: int, side: int = 0) -> Vector2:
	var rect: Rect2 = game.board.rects[side]
	return game.board.global_position + rect.position + game.rules.hotspot(index).get_center() * rect.size
func check(condition: bool, message: String) -> void:
	if not condition: failures.append(message)
func run() -> void:
	ArcadeProgress.storage_path = "user://spot_polish_profile.cfg"
	SpotArcadeGame.save_path = "user://spot_polish_scene.cfg"
	for suffix in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(SpotArcadeGame.save_path + suffix))
	viewport = SubViewport.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.size = Vector2i(440, 956)
	root.add_child(viewport)
	game = SpotArcadeGame.new()
	game.theme = ArcadeUI.make_theme()
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport.add_child(game)
	await settle()
	for dimensions in [Vector2i(440, 956), Vector2i(440, 780), Vector2i(320, 568), Vector2i(834, 1194), Vector2i(375, 800), Vector2i(512, 768)]:
		viewport.size = dimensions
		game.level = 10 if dimensions.x == 320 or dimensions.x == 834 else (7 if dimensions.y == 780 else 1)
		game.new_round()
		await settle()
		check(game.controls.get_global_rect().end.y <= dimensions.y, "dock overflow " + str(dimensions))
		for button in game.controls.get_children():
			if button.visible: check(button.size.x >= 44 and button.size.y >= 44, "small button")
		await save_image("%dx%d-ready" % [dimensions.x, dimensions.y])
		var first: int = game.rules.differences[0]
		var point := point_for(first)
		touch(point, true)
		touch(point, false, true)
		check(game.rules.found.is_empty(), "cancel became a tap")
		touch(point, true)
		var drag := InputEventScreenDrag.new()
		drag.position = point + Vector2(40, 0)
		viewport.push_input(drag, true)
		touch(point + Vector2(40, 0), false)
		check(game.rules.found.is_empty(), "drag became a tap")
		touch(point, true)
		touch(point_for(game.rules.differences[1]), true, false, 1)
		touch(point_for(game.rules.differences[1]), false, false, 1)
		touch(point, false)
		check(game.rules.found.size() == 1, "multitouch counted twice")
		tap(point)
		check(game.rules.found.size() == 1 and game.rules.misses == 0, "duplicate hit penalized")
		var simulated := InputEventMouseButton.new()
		simulated.device = -1
		simulated.button_index = MOUSE_BUTTON_LEFT
		simulated.position = point_for(game.rules.differences[1]) - game.board.global_position
		simulated.pressed = true
		game.board._gui_input(simulated)
		simulated.pressed = false
		game.board._gui_input(simulated)
		check(game.rules.found.size() == 1, "simulated mouse duplicate")

		if dimensions == Vector2i(440, 956):
			game.board.set_process(false)
			for frame in range(16):
				await save_image("animation-%02d" % frame)
				game.board._process(1.0 / 24.0)
			game.board.set_process(true)
		var blank: Vector2 = game.board.global_position + game.board.rects[0].position + game.board.rects[0].size * Vector2(0.02, 0.95)
		tap(blank)
		tap(blank)
		check(game.rules.misses == 1, "wrong tap cooldown failed")
		await create_timer(0.7).timeout
		tap(game.hint_button.get_global_rect().get_center())
		check(game.rules.found.size() == 1 and game.board.hint_clock > 0, "hint auto-solved")
		await save_image("%dx%d-hint" % [dimensions.x, dimensions.y])
		tap(game.view_button.get_global_rect().get_center())
		await settle()
		check(game.board.zoomed, "zoom button failed")
		check(game.board.windows[0].visible and game.board.windows[1].visible, "paired zoom missing")
		var zoom_start: Vector2 = game.board.global_position + game.board.slots[0].get_center()
		touch(zoom_start, true)
		var pan := InputEventScreenDrag.new()
		pan.position = zoom_start + Vector2(-65, 0)
		viewport.push_input(pan, true)
		touch(pan.position, false)
		check(game.board.view_offset.x < -20, "zoom pan failed")
		check(game.rules.found.size() == 1, "zoom pan became hit")
		await save_image("%dx%d-zoom" % [dimensions.x, dimensions.y])
		tap(game.view_button.get_global_rect().get_center())
		await settle()
		for index in game.rules.differences:
			if index not in game.rules.found: tap(point_for(index, 1))
		check(game.round_over, "completion failed")
		await settle()
		await save_image("%dx%d-complete" % [dimensions.x, dimensions.y])
		check(game.journal.stars[game.level - 1] > 0, "award missing")
		for child in game.get_children():
			if child is GameMenu: child.close()
		await settle()
	game._open_album()
	await settle()
	await save_image("album")
	for child in game.get_children():
		if child is GameMenu: child.close()
	await settle()
	# Both paintings are touchable at every real difference in magnified mode.
	for stage in range(1, 11):
		game.level = stage
		game.new_round()
		game.board.zoomed = false
		await settle()
		await save_image("round-%02d" % stage)
		game.board.zoomed = true
		await settle()
		game.board.arrange()
		for index in game.rules.differences:
			game.board.focus_detail(index)
			await settle()
			tap(point_for(index, 1))
			check(index in game.rules.found, "zoom target inaccessible %d/%d" % [stage, index])
			if not game.round_over: await save_image("detail-%d-%d" % [stage, index])
		await settle()
		for child in game.get_children():
			if child is GameMenu: child.close()
		await settle()
	# Smallest supported viewport: every new detail remains reachable in paired zoom.
	viewport.size = Vector2i(320, 568)
	for stage in [9, 10]:
		game.level = stage
		game.new_round()
		game.board.zoomed = true
		await settle()
		game.board.arrange()
		for index in game.rules.differences:
			game.board.focus_detail(index)
			await settle()
			await save_image("small-detail-%d-%d" % [stage, index])
			tap(point_for(index, 1))
			check(index in game.rules.found, "small zoom target inaccessible %d/%d" % [stage, index])
		await settle()
		for child in game.get_children():
			if child is GameMenu: child.close()
		await settle()
	game.board.zoomed = false
	game.level = 5
	game.new_round()
	await settle()
	await save_image("tea-late-six-details")
	game.level = 6
	game.new_round()
	await settle()
	tap(point_for(0))
	viewport.size = Vector2i(780, 440)
	await settle()
	check(game.orientation_blocked and game.rules.found.size() == 1, "landscape lost state")
	await save_image("landscape-paused")
	viewport.size = Vector2i(440, 780)
	await settle()
	check(not game.orientation_blocked and game.rules.found.size() == 1, "resize lost state")
	game.pause_game()
	var before := game.elapsed
	await create_timer(0.15, true).timeout
	check(game.elapsed == before, "menu did not pause")
	for child in game.get_children():
		if child is GameMenu: child.close()
	await settle()
	game._save_progress()
	game.queue_free()
	await settle()
	game = SpotArcadeGame.new()
	game.theme = ArcadeUI.make_theme()
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport.add_child(game)
	await settle()
	check(game.level == 6 and game.rules.found == [0], "resume did not restore")
	var awards: Array = game.journal.stars.duplicate()
	check(game.journal.total() > 0, "album lost on resume")
	game.board.pulse = 0.6
	game.new_round()
	check(game.journal.stars == awards, "restart erased album")
	check(game.board.pulse == 0 and game.board.hint_clock == 0, "restart retained effects")
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game.offset_top = 44
	game.offset_bottom = -34
	await settle()
	check(game.controls.get_global_rect().end.y <= viewport.size.y - 34, "safe bottom overlap")
	await save_image("safe-insets")
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var left := [false]
	game.back_requested.connect(func(): left[0] = true)
	game._open_album()
	await settle()
	for child in game.get_children():
		if child.get_script() == preload("res://scripts/ui/spot_journal_menu.gd"):
			var buttons := child.find_children("*", "Button", true, false)
			for button in buttons:
				if button.text == "返回游戏列表": button.pressed.emit()
	await settle()
	check(left[0] and not paused, "return failed")
	game.hide()
	viewport.size = Vector2i(440, 440)
	var cover := SpotArcadeCover.new()
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport.add_child(cover)
	await settle()
	await save_image("cover")
	var report := FileAccess.open(OUT + "verification.txt", FileAccess.WRITE)
	report.store_string("SPOT RENDER / TOUCH: " + ("PASS" if failures.is_empty() else str(failures)))
	print("SPOT RENDER / TOUCH: ", "PASS" if failures.is_empty() else failures)
	viewport.queue_free()
	await process_frame
	for suffix in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(SpotArcadeGame.save_path + suffix))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArcadeProgress.storage_path))
	quit(0 if failures.is_empty() else 1)

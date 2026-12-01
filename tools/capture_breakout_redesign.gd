extends SceneTree
const Game = preload("res://scripts/games/breakout_arcade_game.gd")
var failures: Array[String] = []
func _init() -> void:
	call_deferred("run")
func settle() -> void:
	for _i in range(12): await process_frame
func save(viewport: SubViewport, title: String) -> void:
	await RenderingServer.frame_post_draw
	viewport.get_texture().get_image().save_png("res://docs/redesign/breakout/" + title + ".png")
func touch(viewport: SubViewport, at: Vector2, down: bool, index: int = 0) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at; event.pressed = down; event.index = index
	viewport.push_input(event, true)
func run() -> void:
	ArcadeProgress.storage_path = "user://capture_breakout_redesign.cfg"
	var viewport := SubViewport.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.size = Vector2i(440, 956)
	root.add_child(viewport)
	var game := Game.new()
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport.add_child(game)
	await settle()
	for dimensions in [Vector2i(440, 956), Vector2i(440, 780), Vector2i(320, 568), Vector2i(834, 1194), Vector2i(500, 700)]:
		viewport.size = dimensions
		game.new_round()
		await settle()
		var prefix := "%dx%d" % [dimensions.x, dimensions.y]
		if game.controls.get_global_rect().end.y > dimensions.y: failures.append(prefix + " controls overflow")
		for button in game.controls.get_children():
			if button.visible and (button.size.x < 44 or button.size.y < 44): failures.append(prefix + " undersize touch")
		await save(viewport, prefix + "-ready")
		var center := game.start_button.get_global_rect().get_center()
		touch(viewport, center, true); touch(viewport, center, false)
		await settle()
		if not game.rules.flying: failures.append(prefix + " launch touch failed")
		var at := game.board.get_global_rect().position + game.board.size * Vector2(0.5, 0.7)
		touch(viewport, at, true)
		var drag := InputEventScreenDrag.new()
		drag.position = at + Vector2(game.board.size.x * 0.3, 0)
		drag.index = 0
		viewport.push_input(drag, true)
		touch(viewport, at, true, 1)
		var other := InputEventScreenDrag.new()
		other.index = 1; other.position = at - Vector2(100, 0)
		viewport.push_input(other, true)
		if game.rules.target < 300: failures.append(prefix + " drag/multitouch failed")
		touch(viewport, drag.position, false); touch(viewport, at, false, 1)
		await create_timer(0.2).timeout
		game.set_physics_process(false)
		await save(viewport, prefix + "-play")
		var serial := game.round_serial
		var ball := game.rules.ball
		viewport.size += Vector2i(0, -20)
		await settle()
		if game.round_serial != serial or game.rules.ball != ball: failures.append(prefix + " resize changed round")
		viewport.size = dimensions
		game.level = 8; game.new_round()
		game.rules.apply_power(0); game.rules.apply_power(2)
		game.rules.launch()
		game.rules.ball = Vector2(235, 260)
		game._collect_events()
		await settle()
		await save(viewport, prefix + "-late")
		game.set_physics_process(true)
		game.pause_game()
		var before := game.rules.ball
		await create_timer(0.15, true).timeout
		if game.rules.ball != before: failures.append("pause moved ball")
		for child in game.get_children():
			if child is GameMenu: child.close()
		game.set_physics_process(false)
		game.new_round()
		if not game.effects.is_empty(): failures.append("restart effects")
		game.set_physics_process(true)
	game.level = 5; game.new_round(); game.set_physics_process(false); game.set_process(false)
	game._start()
	game.rules._hit(1)
	game._collect_events()
	for frame in range(24):
		game._process(1.0 / 30)
		game.rules.step(1.0 / 30)
		game._collect_events()
		await save(viewport, "animation-%02d" % frame)
	viewport.size = Vector2i(440, 956)
	game.offset_top = 44
	game.offset_bottom = -34
	await settle()
	if game.controls.get_global_rect().end.y > 922: failures.append("safe-area dock overflow")
	await save(viewport, "440x956-safe-area")
	viewport.size = Vector2i(500, 375)
	var cover := preload("res://scripts/ui/breakout_arcade_cover.gd").new()
	cover.size = Vector2(500, 375)
	viewport.add_child(cover)
	await settle()
	await save(viewport, "cover")
	print("BREAKOUT RENDER INPUT: ", "PASS" if failures.is_empty() else failures)
	viewport.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArcadeProgress.storage_path))
	quit(0 if failures.is_empty() else 1)

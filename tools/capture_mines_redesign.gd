extends SceneTree
var failures: Array[String] = []
func _init() -> void:
	call_deferred("run")
func settle() -> void:
	for _i in range(10): await process_frame
func touch(viewport: Viewport, at: Vector2, pressed: bool, canceled: bool = false) -> void:
	var e := InputEventScreenTouch.new()
	e.position = at; e.pressed = pressed; e.canceled = canceled
	viewport.push_input(e, true)
func save(viewport: Viewport, label: String) -> void:
	await RenderingServer.frame_post_draw
	viewport.get_texture().get_image().save_png("res://docs/redesign/mines/" + label + ".png")
func run() -> void:
	ArcadeProgress.storage_path = "user://capture_mines_redesign.cfg"
	var vp := SubViewport.new()
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.size = Vector2i(440, 956)
	root.add_child(vp)
	var game := MinesArcadeGame.new()
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vp.add_child(game)
	for dimensions in [Vector2i(440,956), Vector2i(440,780), Vector2i(320,568), Vector2i(320,472), Vector2i(834,1194), Vector2i(507,1024)]:
		vp.size = dimensions
		await settle()
		game.new_round()
		var at := game.field.global_position + game.field.offset + Vector2(72,72)
		touch(vp, at, true); touch(vp, at, false, true)
		if game.rules.started: failures.append("cancel opened")
		touch(vp, at, true); touch(vp, at, false)
		if not game.rules.started: failures.append("touch did not open")
		if game.controls.get_global_rect().end.y > dimensions.y: failures.append("controls overflow " + str(dimensions))
		for b in game.controls.get_children():
			if b.visible and (b.size.x < 44 or b.size.y < 44): failures.append("small target")
		await create_timer(0.3).timeout
		await save(vp, "%dx%d" % [dimensions.x,dimensions.y])
		var serial := game.round_serial
		var cells := game.rules.opened.duplicate()
		vp.size += Vector2i(0,10)
		await settle()
		if game.round_serial != serial or game.rules.opened != cells: failures.append("resize changed state")
		game.pause_game()
		var elapsed := game.elapsed
		await create_timer(0.1, true).timeout
		if game.elapsed != elapsed: failures.append("pause clock")
		if dimensions.x == 320: await save(vp, "menu-%d" % dimensions.y)
		for child in game.get_children():
			if child is GameMenu: child.close()
		await settle()
	game.mode = 2
	game.new_round()
	var at := game.field.global_position + Vector2(200,200)
	touch(vp,at,true)
	var drag := InputEventScreenDrag.new()
	drag.position = at - Vector2(120,120)
	vp.push_input(drag,true)
	touch(vp,drag.position,false)
	if game.field.offset.x >= 12 or game.rules.started: failures.append("pan failed")
	game.play(119,false)
	await save(vp,"medium")
	game.new_round()
	game.play(119,false)
	for frame in range(12):
		await save(vp,"animation-%02d" % frame)
		await create_timer(0.025).timeout
	for i in range(game.rules.width * game.rules.height):
		if i not in game.rules.mines: game.play(i,false)
	await settle()
	if not game.round_over: failures.append("win did not finish")
	await save(vp,"win")
	print("MINES RENDER INPUT: ", "PASS" if failures.is_empty() else failures)
	vp.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArcadeProgress.storage_path))
	quit(0 if failures.is_empty() else 1)

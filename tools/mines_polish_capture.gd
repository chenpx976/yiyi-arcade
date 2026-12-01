extends SceneTree
var failures: Array[String] = []
var back_count := 0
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
	viewport.get_texture().get_image().save_png("res://docs/polish/mines/" + label + ".png")
func run() -> void:
	ArcadeProgress.storage_path = "user://mines_polish_capture.cfg"
	MinesArcadeGame.SessionStore.clear(ArcadeProgress.storage_path + ".mines-session")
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
	for child in game.get_children():
		if child is GameMenu: child.close()
	await settle()
	game.new_round()
	await settle()
	game.play(119, false)
	var hit: int = game.rules.mines[0]
	game.play(hit, false)
	await settle()
	await save(vp, "loss")
	for child in game.get_children():
		if child is GameMenu: child.close()
	await settle()
	game.field.offset = game.field.size / 2 - (Vector2(hit % game.rules.width, hit / game.rules.width) + Vector2.ONE * 0.5) * game.field.cell
	game.field.constrain()
	game.field.queue_redraw()
	await save(vp, "review")
	if not game.rules.ended: failures.append("review mutated result")
	game.new_round()
	await settle()
	game._start_practice()
	await settle()
	var target := game.field.global_position + game.field.offset + Vector2(24,24)
	touch(vp, target, true)
	game.field.held = 0.5
	touch(vp, target, false)
	if 0 not in game.rules.flags: failures.append("practice flag")
	await save(vp, "practice")
	var opened_before := game.rules.opened.size()
	target += Vector2(game.field.cell, 0)
	touch(vp, target, true)
	touch(vp, target, false)
	if game.rules.opened.size() <= opened_before: failures.append("practice chord")
	game.new_round()
	game.play(20, false)
	game._save_session()
	var saved := game.SessionStore.read_data(game._session_path())
	if saved.get("mines", []) != game.rules.mines: failures.append("save mines")
	var old_mines := game.rules.mines.duplicate()
	game.queue_free()
	await settle()
	game = MinesArcadeGame.new()
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vp.add_child(game)
	await settle()
	if game.rules.mines != old_mines or paused or not game.awaiting_resume: failures.append("restore frozen")
	await save(vp, "restored")
	var frozen_time := game.elapsed
	var frozen_opened := game.rules.opened.duplicate()
	target = game.field.global_position + game.field.offset + Vector2(24,24)
	touch(vp, target, true); touch(vp, target, false)
	game._hint()
	await create_timer(0.15).timeout
	if game.elapsed != frozen_time or game.rules.opened != frozen_opened or game.assisted:
		failures.append("frozen board or clock mutated")
	game.back_requested.connect(func(): back_count += 1)
	var back := game.find_child("NavigateBack", true, false) as Button
	click(vp, back.get_global_rect().get_center())
	if back_count != 1 or not game.awaiting_resume: failures.append("frozen direct back")
	var more := game.find_child("MoreActions", true, false) as Button
	click(vp, more.get_global_rect().get_center())
	await settle()
	if not paused: failures.append("frozen more inaccessible")
	for child in game.get_children():
		if child is GameMenu: child.close()
	await settle()
	if not game.awaiting_resume: failures.append("menu bypassed resume")
	click(vp, game.flag_button.get_global_rect().get_center())
	await create_timer(0.1).timeout
	if game.awaiting_resume or game.elapsed <= frozen_time: failures.append("continue did not resume")
	var covered := -1
	for i in range(game.rules.width * game.rules.height):
		if i not in game.rules.opened and i not in game.rules.flags:
			covered = i
			break
	game.field.offset = game.field.size / 2 - (Vector2(covered % game.rules.width, covered / game.rules.width) + Vector2.ONE * 0.5) * game.field.cell
	game.field.constrain()
	target = game.field.global_position + game.field.offset + (Vector2(covered % game.rules.width, covered / game.rules.width) + Vector2.ONE * 0.5) * game.field.cell
	touch(vp, target, true)
	game.field.held = 0.5
	touch(vp, target, false)
	if covered not in game.rules.flags: failures.append("post-resume input")
	await save(vp, "resumed")
	print("MINES RENDER INPUT: ", "PASS" if failures.is_empty() else failures)
	vp.queue_free()
	await process_frame
	MinesArcadeGame.SessionStore.clear(ArcadeProgress.storage_path + ".mines-session")
	DirAccess.remove_absolute(ArcadeProgress.storage_path + ".mines-session.records")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArcadeProgress.storage_path))
	quit(0 if failures.is_empty() else 1)

func click(viewport: Viewport, at: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		viewport.push_input(event, true)

extends SceneTree
const IDS := ["bubble","breakout","sokoban","link","spot","mole","mines"]
var failures: Array[String] = []
func _init() -> void: call_deferred("run")
func settle() -> void:
	for _i in range(12): await process_frame
func save(vp: Viewport, label: String) -> void:
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png("res://docs/redesign/integration/"+label+".png")
func tap(vp: Viewport, button: Button) -> void:
	for pressed in [true,false]:
		var e := InputEventScreenTouch.new()
		e.position = button.get_global_rect().get_center()
		e.pressed = pressed
		vp.push_input(e,true)
func run() -> void:
	ArcadeProgress.storage_path = "user://capture_redesign_integration.cfg"
	SpotArcadeGame.save_path = "user://capture_redesign_integration_spot.cfg"
	DirAccess.make_dir_recursive_absolute("res://docs/redesign/integration")
	var vp := SubViewport.new()
	vp.size = Vector2i(440,956)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var main: Control = preload("res://scenes/main.tscn").instantiate()
	main.store.file_path = "user://capture_redesign_integration_library.cfg"
	vp.add_child(main)
	await settle()
	main.screen.scroll_vertical = 1800
	await settle()
	await save(vp,"home")
	for id in IDS:
		main.apply_game_route(id)
		await settle()
		var game: ArcadeGame = main.screen
		if game.get_script().resource_path != "res://scripts/games/"+id+"_arcade_game.gd": failures.append("old route " + id)
		for dimensions in [Vector2i(440,956),Vector2i(440,780),Vector2i(320,568),Vector2i(834,1194),Vector2i(507,1024)]:
			vp.size = dimensions
			main.apply_safe_area(Rect2i(Vector2i(0,24),dimensions-Vector2i(0,58)),dimensions)
			await settle()
			for button in game.controls.get_children():
				if button.visible and (button.get_global_rect().end.y > dimensions.y-33.9 or button.get_global_rect().end.x > dimensions.x): failures.append("dock overflow " + id + str(dimensions))
			if dimensions.x == 320 or dimensions == Vector2i(440,956): await save(vp,id+"-%dx%d" % [dimensions.x,dimensions.y])
		var serial := game.round_serial
		main.set_rotation_blocked(true)
		vp.size = Vector2i(956,440)
		await settle()
		vp.size = Vector2i(440,956)
		main.apply_safe_area(Rect2i(Vector2i.ZERO,vp.size),vp.size)
		main.set_rotation_blocked(false)
		await settle()
		if game.round_serial != serial: failures.append("rotation reset " + id)
		tap(vp,game.get_node("NavigationSurface/NavigationBar/MoreActions"))
		if not paused: failures.append("pause tap " + id)
		for child in game.get_children():
			if child is GameMenu: child.close()
		await settle()
		tap(vp,game.get_node("NavigationSurface/NavigationBar/NavigateBack"))
		await settle()
		if not main.screen is ScrollContainer: failures.append("back tap " + id)
	print("REDESIGN INTEGRATION RENDER: ", "PASS" if failures.is_empty() else failures)
	vp.queue_free()
	await process_frame
	for name in ["capture_redesign_integration.cfg","capture_redesign_integration_spot.cfg","capture_redesign_integration_sokoban_v2.cfg","capture_redesign_integration_library.cfg"]:
		for suffix in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path("user://"+name+suffix))
	quit(0 if failures.is_empty() else 1)

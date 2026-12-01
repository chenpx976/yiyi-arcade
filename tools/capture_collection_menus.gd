extends "res://tools/capture_game_menus.gd"
func swipe(scroll: ScrollContainer) -> void:
	var origin := scroll.get_global_rect().get_center() + Vector2(0,80)
	var down := InputEventScreenTouch.new()
	down.position = origin
	down.pressed = true
	vp.push_input(down,true)
	for step in range(1,9):
		var drag := InputEventScreenDrag.new()
		drag.position = origin - Vector2(0,step*24)
		drag.relative = Vector2(0,-24)
		vp.push_input(drag,true)
		await process_frame
	var up := InputEventScreenTouch.new()
	up.position = origin - Vector2(0,192)
	vp.push_input(up,true)
	await settle()
func run() -> void:
	ArcadeProgress.storage_path = "user://menu_collection.cfg"
	SpotArcadeGame.save_path = "user://menu_collection_spot.cfg"
	vp = SubViewport.new()
	vp.size = Vector2i(320,568)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	app = preload("res://scenes/main.tscn").instantiate()
	app.store.file_path = "user://menu_collection_library.cfg"
	vp.add_child(app)
	await settle()
	app.open_game("memory")
	app.screen.choose_mode()
	await settle()
	var map: MemoryJourneyMenu = app.screen.get_child(app.screen.get_child_count()-1)
	var scroll: ScrollContainer = map.get_child(1)
	await capture("memory-map-top")
	await swipe(scroll)
	if scroll.scroll_vertical < 60: failures.append("map did not scroll")
	await capture("memory-map-scrolled")
	scroll.scroll_vertical = 0
	map.show_level(1)
	await settle()
	var detail: GameMenu = map.get_child(map.get_child_count()-1)
	await swipe(detail.get_child(1))
	if scroll.scroll_vertical != 0: failures.append("nested detail scrolled background map")
	await tap(detail.get_node("DismissMenu"))
	if not paused: failures.append("detail lost map pause")
	await tap(map.get_node("NavigationBar/MoreActions"))
	if paused: failures.append("map close failed")
	app.show_home()
	app.open_game("spot")
	app.screen._open_album()
	await settle()
	var album: GameMenu = app.screen.get_child(app.screen.get_child_count()-1)
	scroll = album.get_child(1)
	await swipe(scroll)
	if scroll.scroll_vertical < 60: failures.append("album did not scroll")
	await capture("spot-album-scrolled")
	await tap(album.get_node("DismissMenu"))
	if paused: failures.append("album close failed")
	print("COLLECTION MENU REVIEW: ", "PASS" if failures.is_empty() else failures)
	paused = false
	vp.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)

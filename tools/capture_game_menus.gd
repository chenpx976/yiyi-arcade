extends SceneTree

var failures: Array[String] = []
var vp: SubViewport
var app: Control
const OUT := "res://docs/menu-review/"
func _init() -> void: call_deferred("run")
func settle() -> void:
	for i in range(10): await process_frame
func tap(control: Control) -> void:
	for down in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = control.get_global_rect().get_center()
		event.pressed = down
		vp.push_input(event, true)
	await settle()
func capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(OUT + label + ".png")
func check(menu: GameMenu, label: String) -> void:
	await settle()
	var panel: Control = menu.content.get_parent()
	if panel.size.x > menu.size.x - 12: failures.append(label + " width " + str(panel.size))
	var scroll: ScrollContainer = menu.get_child(1)
	scroll.scroll_vertical = 9999
	await settle()
	if panel.get_global_rect().end.y > menu.get_global_rect().end.y + 1: failures.append(label + " bottom unreachable")
	for button in menu.content.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and (button.size.x < 44 or button.size.y < 44): failures.append(label + " small " + button.text)
	scroll.scroll_vertical = 0
	await settle()
func run() -> void:
	ArcadeProgress.storage_path = "user://menu_review.cfg"
	ChessGame.settings_path = "user://menu_review_chess.cfg"
	SpotArcadeGame.save_path = "user://menu_review_spot.cfg"
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("menu_review"): DirAccess.remove_absolute("user://" + file)
	DirAccess.make_dir_recursive_absolute(OUT)
	vp = SubViewport.new()
	vp.size = Vector2i(440,956)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	app = preload("res://scenes/main.tscn").instantiate()
	app.store.file_path = "user://menu_review_library.cfg"
	vp.add_child(app)
	await settle()
	# A tap on the cover, outside its Start button, opens the launch screen.
	var first: Control = app.home_grid.get_child(0)
	await tap(first.get_meta("layout")[1])
	if app.current_game_id != "memory": failures.append("cover did not open memory")
	app.apply_game_route("")
	await settle()
	for id in app.GAMES:
		app.enter_game(id)
		await settle()
		var game: Control = app.screen
		if game is UnoGame:
			await tap(game.find_child("StartUno", true, false))
		else:
			var entry: GameMenu = game.get_node("GameEntry")
			for dimensions in [Vector2i(440,956),Vector2i(320,568),Vector2i(440,780),Vector2i(834,1194),Vector2i(507,768)]:
				vp.size = dimensions
				app.apply_safe_area(Rect2i(Vector2i(0,24),dimensions-Vector2i(0,58)),dimensions)
				await check(entry, id + " entry " + str(dimensions))
				if dimensions.x == 320: await capture(id + "-entry-small")
			var scroll: ScrollContainer = entry.get_child(1)
			scroll.scroll_vertical = 9999
			await settle()
			await tap(entry.find_child("StartGame", true, false))
			if game.has_node("GameEntry"): failures.append(id + " entry start tap failed")
		vp.size = Vector2i(440,956)
		await settle()
		await tap(game.get_node("NavigationSurface/NavigationBar/MoreActions"))
		var menu: GameMenu = game.get_child(game.get_child_count()-1)
		if not menu is GameMenu:
			failures.append(id + " menu failed")
			continue
		for dimensions in [Vector2i(440,956),Vector2i(320,568),Vector2i(440,780),Vector2i(834,1194),Vector2i(507,768)]:
			vp.size = dimensions
			app.apply_safe_area(Rect2i(Vector2i(0,24),dimensions-Vector2i(0,58)),dimensions)
			await check(menu, id + " menu " + str(dimensions))
			if dimensions.x in [320,440] and dimensions.y != 780: await capture(id + "-menu-" + str(dimensions.x))
		await tap(menu.get_node("DismissMenu"))
		if paused: failures.append(id + " close did not resume")
		await tap(game.get_node("NavigationSurface/NavigationBar/NavigateBack"))
		if not app.screen is ScrollContainer: failures.append(id + " back failed")
		await settle()
	print("MENU REVIEW: ", "PASS" if failures.is_empty() else failures)
	paused = false
	vp.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)

extends SceneTree
const OUT := "res://docs/immersive-review/complete/"
var failures: Array[String] = []
var vp: SubViewport
var app: Control
func _init() -> void: call_deferred("run")
func settle() -> void:
	for i in range(10): await process_frame
func touch(at: Vector2, down: bool, canceled: bool = false) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = down
	event.canceled = canceled
	vp.push_input(event,true)
func tap(control: Control) -> void:
	var at := control.get_global_rect().get_center()
	touch(at,true)
	touch(at,false)
	await settle()
func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message); push_error(message)
func capture(label: String) -> void:
	await process_frame
	RenderingServer.force_draw()
	vp.get_texture().get_image().save_png(OUT+label+".png")
func resize(dimensions: Vector2i) -> void:
	vp.size = dimensions
	app.apply_safe_area(Rect2i(Vector2i(0,24),dimensions-Vector2i(0,58)),dimensions)
	await settle()
func run() -> void:
	ArcadeProgress.storage_path = "user://yiyi_immersive_complete.cfg"
	ChessGame.settings_path = "user://yiyi_immersive_complete_chess.cfg"
	SpotArcadeGame.save_path = "user://yiyi_immersive_complete_spot.cfg"
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("yiyi_immersive_complete"): DirAccess.remove_absolute("user://"+file)
	DirAccess.make_dir_recursive_absolute(OUT)
	vp = SubViewport.new()
	vp.size = Vector2i(440,956)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	app = preload("res://scenes/main.tscn").instantiate()
	app.store.file_path = "user://yiyi_immersive_complete_library.cfg"
	vp.add_child(app)
	await settle()
	var requested := OS.get_cmdline_user_args()
	for id in app.GAMES:
		if not requested.is_empty() and id not in requested: continue
		await resize(Vector2i(440,956))
		app.open_game(id)
		await settle()
		var game: Control = app.screen
		check(preload("res://scripts/ui/game_atmosphere.gd").supports(id), id + " missing scene coverage")
		check(game.has_meta("immersive_scene"), id + " scene was not installed")
		if id in ["memory", "mole"]:
			var entry := preload("res://scripts/ui/game_entry.gd").open(game, id, app.GAMES[id].title, app.GAMES[id].desc)
			await settle()
			var easy: Button
			for button in entry.find_children("*", "Button", true, false):
				if button.text == "简单": easy = button
			check(is_instance_valid(easy), id + " entry has no easy option")
			if id == "memory": check(game.difficulty == 0 and easy.button_pressed, "memory did not select easy")
			if id == "mole": await tap(easy)
			await capture(id + "-entry-easy")
			await tap(entry.find_child("StartGame", true, false))
			if id == "memory":
				for tick in range(200):
					if not game.locked: break
					await create_timer(0.1).timeout
				check(not game.locked, "memory easy preview did not finish")
			if id == "mole":
				check(game.rules.difficulty == 0 and game.rules.running, "mole entry difficulty not applied")
				game.new_round()
		if id == "uno": await tap(game.find_child("StartUno",true,false))
		if id == "tetris":
			var point: Vector2 = game.hold_button.get_global_rect().get_center()
			touch(point,true); touch(point,false,true)
			await settle()
			check(not game.running and not game.rules.hold_used,"tetris canceled hold activated")
			await tap(game.start_button)
			check(game.running,"tetris scene start did not start")
			var kind: int = game.rules.kind
			await tap(game.hold_button)
			check(game.rules.held == kind and game.rules.hold_used,"tetris hold hotspot missed")
			check(not game.start_button.visible,"tetris start obscures active well")
		if id == "mole":
			check(game.difficulty_choices.visible, "mole difficulty selector missing")
			await tap(game.difficulty_buttons[0])
			check(game.rules.difficulty == 0 and not game.rules.running, "mole easy choice started round")
			await capture("mole-difficulty")
			await tap(game.start_button)
			check(game.rules.running,"mole scene start missed")
			check(not game.start_button.visible,"mole start obscures holes")
			check(not game.difficulty_choices.visible, "mole choices obscure holes")
			game.rules.spawn(4, 0)
			game.rules.ages[4] = 0.3
			var hole: Vector2 = game.board.global_position + game.board.hole(4) - Vector2(0, 12)
			touch(hole, true); touch(hole, false)
			check(game.rules.hits == 1, "mole touch did not score")
			check(not game.board.effects.is_empty(), "mole hammer did not animate")
			await capture("mole-hammer-contact")
			await create_timer(0.12).timeout
			await capture("mole-hammer-recoil")
			game.rules.running = false
			game.rules.intermission = true
			game._refresh()
			await settle()
			await tap(game.start_button)
			check(game.rules.wave == 2 and game.rules.running,"mole next-wave scene button missed")
			check(game.rules.difficulty == 0 and game.rules.quota == 9, "mole next wave lost easy difficulty")
		if id == "breakout":
			var point: Vector2 = game.board.get_global_rect().get_center()
			touch(point,true); touch(point,false)
			await settle()
			check(game.rules.flying,"breakout board tap no longer launches")
		app.set_rotation_blocked(true)
		var serial: int = game.round_serial if game is ArcadeGame else -1
		for dimensions in [Vector2i(440,956),Vector2i(440,780),Vector2i(320,568),Vector2i(834,1194),Vector2i(507,768)]:
			await resize(dimensions)
			check(paused,id+" resize resumed a paused round")
			if game is ArcadeGame: check(game.round_serial==serial,id+" resize restarted round")
			var frame := game.get_global_rect().grow(1)
			for button in game.find_children("*","Button",true,false):
				if not button.is_visible_in_tree(): continue
				if button is UnoCard and button.disabled and button.face_down: continue
				check(button.size.x>=44 and button.size.y>=44,id+" small target "+button.text+str(button.size))
				check(frame.encloses(button.get_global_rect()),id+" clipped button "+button.text+str(button.get_global_rect()))
			if game is ArcadeGame: check(frame.encloses(game.board.get_global_rect()),id+" clipped board "+str(dimensions))
			await capture(id+"-"+str(dimensions.x)+"x"+str(dimensions.y))
		print("MENU BEGIN ",id)
		app.set_rotation_blocked(false)
		await tap(game.get_node("NavigationSurface/NavigationBar/MoreActions"))
		var menu: GameMenu = game.get_child(game.get_child_count()-1)
		check(menu is GameMenu,id+" more tap missed")
		print("MENU RESIZE ",id)
		await resize(Vector2i(320,568))
		print("MENU CAPTURE ",id)
		await capture(id+"-menu-small")
		app.set_rotation_blocked(true);app.set_rotation_blocked(false)
		check(paused,id+" orientation closed existing menu pause")
		await tap(menu.get_node("DismissMenu"))
		check(not paused,id+" menu failed to resume")
		await tap(game.get_node("NavigationSurface/NavigationBar/NavigateBack"))
		check(app.screen is ScrollContainer,id+" back missed")
		print("IMMERSIVE CHECKED ",id)
	print("IMMERSIVE REVIEW: ","PASS" if failures.is_empty() else failures)
	paused = false
	vp.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)

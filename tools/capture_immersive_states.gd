extends "res://tools/validate_immersive_scene.gd"
# Late-game fixtures exercise the real controls and result/replay path. These
# captures are labelled fixtures, not presented as full human playthroughs.
func run() -> void:
	ArcadeProgress.storage_path = "user://immersive_states.cfg"
	vp = SubViewport.new()
	vp.size = Vector2i(440,780)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	app = preload("res://scenes/main.tscn").instantiate()
	app.store.file_path = "user://immersive_states_library.cfg"
	vp.add_child(app)
	await settle()
	app.open_game("tetris")
	await settle()
	var game: TetrisArcadeGame = app.screen
	game.new_round()
	game.mode = 1
	game.rules.lines = 36
	game.rules.cells.fill(1)
	for i in range(160): game.rules.cells[i] = 0
	for y in range(16,20): game.rules.cells[y*10+4] = 0
	game.rules.kind = 0
	game.rules.piece.assign([Vector2i(1,0),Vector2i(1,1),Vector2i(1,2),Vector2i(1,3)])
	game.rules.origin = Vector2i(3,4)
	game._refresh()
	await capture("tetris-four-line-fixture")
	for button in game.side.find_children("*","Button",true,false):
		if button.text == "落下 ↓": await tap(button); break
	check(game.rules.lines==40,"fixture hard-drop did not clear four lines")
	await create_timer(0.6).timeout
	await capture("tetris-victory")
	check(game.round_over,"tetris victory result missing")
	var result: GameMenu = game.get_child(game.get_child_count()-1)
	for button in result.content.get_children():
		if button is Button and button.text == "再来一局": await tap(button);break
	check(not game.round_over and game.rules.lines==0,"tetris result replay failed")
	check(game.start_button.visible,"tetris replay lost scene start")
	await capture("tetris-replay")
	app.open_game("mole")
	await settle()
	var mole: MoleArcadeGame = app.screen
	mole.new_round()
	mole.rules.wave = 3
	mole.rules.running = true
	mole.rules.wave_hits = mole.rules.quota-1
	mole.rules.spawn(0,0)
	mole.rules.ages[0] = 0.3
	mole._refresh()
	var target: Vector2 = mole.board.get_global_transform_with_canvas() * (mole.board.hole(0)-Vector2(0,mole.board.size.x*0.045))
	touch(target,true);touch(target,false)
	check(mole.rules.wave_hits==mole.rules.quota,"mole target touch blocked")
	mole.rules.remaining = 0.01
	await create_timer(0.3).timeout
	await capture("mole-third-wave-victory")
	check(mole.round_over and mole.rules.won,"mole third wave result missing")
	result = mole.get_child(mole.get_child_count()-1)
	for button in result.content.get_children():
		if button is Button and button.text == "再来一局": await tap(button);break
	check(not mole.round_over and mole.rules.wave==1,"mole result replay failed")
	check(mole.start_button.visible,"mole replay lost scene start")
	await capture("mole-replay")
	for id in ["ludo","link"]:
		app.open_game(id)
		await resize(Vector2i(320,568))
		var chosen := [-1]
		var picker := preload("res://scripts/ui/monster_picker.gd").choose(app.screen,"选择伙伴",17,func(value: int): chosen[0]=value)
		await settle()
		await capture(id+"-character-picker")
		await tap(picker.find_child("Character16",true,false))
		check(chosen[0]==16 and not paused,id+" character tap failed")
	print("IMMERSIVE LATE STATES: ","PASS" if failures.is_empty() else failures)
	paused = false
	vp.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)

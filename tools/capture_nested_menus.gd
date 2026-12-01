extends "res://tools/capture_game_menus.gd"

func run() -> void:
	ArcadeProgress.storage_path = "user://menu_nested.cfg"
	ChessGame.settings_path = "user://menu_nested_chess.cfg"
	SpotArcadeGame.save_path = "user://menu_nested_spot.cfg"
	vp = SubViewport.new()
	vp.size = Vector2i(320,568)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	app = preload("res://scenes/main.tscn").instantiate()
	app.store.file_path = "user://menu_nested_library.cfg"
	vp.add_child(app)
	await settle()
	for item in [["tetris","_mode_menu"],["gomoku","_choose_mode"],["gomoku","_difficulty_menu"],["gomoku","_placement_menu"],["gomoku","_character_menu"],["ludo","_mode"],["ludo","_journey_menu"],["bubble","_level_menu"],["breakout","_level_menu"],["sokoban","_level_menu"],["link","_mode_menu"],["mole","_records"],["mines","_show_records"],["snake","_speed_menu"],["snake","_boundary_menu"],["jigsaw","_difficulty"],["tap_match","_level_menu"],["dice","_show_history"]]:
		app.open_game(item[0])
		await settle()
		app.screen.call(item[1])
		var menu: GameMenu = app.screen.get_child(app.screen.get_child_count()-1)
		await check(menu,str(item))
		await capture("nested-"+item[0]+item[1])
		var scroll: ScrollContainer = menu.get_child(1)
		if scroll.get_v_scroll_bar().max_value > scroll.size.y + 20:
			var point := scroll.get_global_rect().get_center()
			var down := InputEventScreenTouch.new()
			down.position = point
			down.pressed = true
			vp.push_input(down,true)
			for step in range(1,6):
				var drag := InputEventScreenDrag.new()
				drag.position = point - Vector2(0,step*24)
				drag.relative = Vector2(0,-24)
				vp.push_input(drag,true)
				await process_frame
			var up := InputEventScreenTouch.new()
			up.position = point - Vector2(0,120)
			vp.push_input(up,true)
			await settle()
			if scroll.scroll_vertical <= 0: failures.append(str(item)+" touch did not scroll")
			if not is_instance_valid(menu) or menu.is_queued_for_deletion(): failures.append(str(item)+" drag triggered a button")
		# Scroll to the last action and check the fixed close remains usable.
		menu.get_child(1).scroll_vertical = 9999
		await settle()
		await tap(menu.get_node("DismissMenu"))
		if paused: failures.append(str(item)+" failed close")
		app.show_home()
		await settle()
	app.open_game("ludo")
	await settle()
	var picker := preload("res://scripts/ui/monster_picker.gd").choose(app.screen,"红方角色",17,func(_id: int): pass)
	await check(picker,"character picker")
	await capture("nested-character-picker")
	await tap(picker.get_node("DismissMenu"))
	print("NESTED MENU REVIEW: ", "PASS" if failures.is_empty() else failures)
	paused = false
	vp.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)

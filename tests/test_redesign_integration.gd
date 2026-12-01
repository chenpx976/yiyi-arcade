class_name TestRedesignIntegration
extends GdUnitTestSuite

const IDS := ["bubble", "breakout", "sokoban", "link", "spot", "mole", "mines"]
const PROFILE := "user://test_redesign_integration.cfg"
var previous_spot_path := ""

func before_test() -> void:
	ArcadeProgress.storage_path = PROFILE
	previous_spot_path = SpotArcadeGame.save_path
	SpotArcadeGame.save_path = "user://test_redesign_integration_spot.cfg"

func after_test() -> void:
	get_tree().paused = false
	ArcadeProgress.storage_path = "user://arcade_progress.cfg"
	SpotArcadeGame.save_path = previous_spot_path
	for path in [PROFILE, "user://test_redesign_integration_spot.cfg", "user://test_redesign_integration_sokoban_v2.cfg", "user://test_redesign_integration_library.cfg"]:
		for suffix in ["", ".bak", ".tmp"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))

func settle() -> void:
	for _i in range(12): await get_tree().process_frame

func app() -> Control:
	var viewport := auto_free(SubViewport.new()) as SubViewport
	viewport.size = Vector2i(440,956)
	add_child(viewport)
	var result: Control = preload("res://scenes/main.tscn").instantiate()
	result.store.file_path = "user://test_redesign_integration_library.cfg"
	viewport.add_child(result)
	await settle()
	return result

func test_production_routes_resize_safe_areas_pause_and_return() -> void:
	var main := await app()
	for id in IDS:
		main.screen.scroll_vertical = 620
		await settle()
		var scroll: int = main.screen.scroll_vertical
		main.apply_game_route(id)
		await settle()
		var game: ArcadeGame = main.screen
		if game.has_node("GameEntry"):
			var entry: GameMenu = game.get_node("GameEntry")
			var resume := entry.find_child("ContinueGame", true, false) as Button
			if resume: resume.pressed.emit()
			else: entry.find_child("StartGame", true, false).pressed.emit()
			await settle()
		assert_str(game.get_script().resource_path).is_equal("res://scripts/games/" + id + "_arcade_game.gd")
		var serial := game.round_serial
		var rules_id: int = game.rules.get_instance_id()
		for dimensions in [Vector2i(440,956),Vector2i(440,780),Vector2i(320,568),Vector2i(834,1194),Vector2i(507,1024)]:
			main.get_viewport().size = dimensions
			main.apply_safe_area(Rect2i(Vector2i(0,24),dimensions-Vector2i(0,58)),dimensions)
			await settle()
			assert_int(game.round_serial).is_equal(serial)
			assert_int(game.rules.get_instance_id()).is_equal(rules_id)
			var bar: Control = game.get_node("NavigationSurface/NavigationBar")
			assert_float(bar.global_position.y).is_greater_equal(24)
			for button in game.controls.get_children():
				if button.visible:
					assert_float(button.size.x).is_greater_equal(44)
					assert_float(button.size.y).is_greater_equal(44)
					assert_float(button.get_global_rect().end.x).is_less_equal(dimensions.x)
					assert_float(button.get_global_rect().end.y).is_less_equal(dimensions.y-34)
		game.board.touch_id = 0
		main.set_rotation_blocked(true)
		assert_bool(get_tree().paused).is_true()
		assert_int(game.board.touch_id).is_equal(-1)
		main.set_rotation_blocked(false)
		assert_bool(get_tree().paused).is_false()
		game.pause_game()
		main.set_rotation_blocked(true)
		main.set_rotation_blocked(false)
		assert_bool(get_tree().paused).is_true()
		for child in game.get_children():
			if child is GameMenu: child.close()
		await settle()
		main.apply_safe_area(Rect2i(Vector2i.ZERO,Vector2i(440,956)),Vector2i(440,956))
		main.get_viewport().size = Vector2i(440,956)
		await settle()
		game.get_node("NavigationSurface/NavigationBar/NavigateBack").pressed.emit()
		await settle()
		assert_bool(main.screen is ScrollContainer).is_true()
		assert_int(main.screen.scroll_vertical).is_equal(scroll)
		assert_str(main.current_game_id).is_empty()

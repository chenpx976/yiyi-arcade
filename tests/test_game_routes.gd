class_name TestGameRoutes
extends GdUnitTestSuite

func before_test() -> void:
	ArcadeProgress.storage_path = "user://test_routes.cfg"

func after_test() -> void:
	get_tree().paused = false
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_routes_memory_campaign.cfg" + suffix))
	ArcadeProgress.storage_path = "user://arcade_progress.cfg"

func test_each_route_opens_game_and_invalid_route_returns_home() -> void:
	var viewport := auto_free(SubViewport.new()) as SubViewport
	viewport.size = Vector2i(440, 956)
	add_child(viewport)
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	viewport.add_child(app)
	for id in app.GAMES:
		app.apply_game_route(id)
		await get_tree().process_frame
		assert_str(app.current_game_id).is_equal(id)
		assert_bool(app.screen is ScrollContainer).is_false()
		var game: Control = app.screen
		app.apply_game_route(id)
		assert_object(app.screen).is_same(game)
	app.apply_game_route("unknown")
	assert_str(app.current_game_id).is_empty()
	assert_bool(app.screen is ScrollContainer).is_true()

func test_browser_navigation_clears_old_menu_pause_ownership() -> void:
	var viewport := auto_free(SubViewport.new()) as SubViewport
	viewport.size = Vector2i(440, 956)
	add_child(viewport)
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	viewport.add_child(app)
	app.apply_game_route("uno")
	app.screen.restart()
	app.screen.pause_game()
	assert_bool(get_tree().paused).is_true()
	app.apply_game_route("dice")
	# The new launch panel owns its own pause, independent of the old game.
	assert_bool(get_tree().paused).is_true()
	await get_tree().process_frame
	assert_bool(get_tree().paused).is_true()
	app.screen.get_node("GameEntry").find_child("StartGame", true, false).pressed.emit()
	assert_bool(get_tree().paused).is_false()
	app.screen.pause_game()
	await get_tree().process_frame
	# Deleting the previous paused game must not resume the new pause menu.
	assert_bool(get_tree().paused).is_true()
	app.apply_game_route("")
	await get_tree().process_frame
	assert_bool(get_tree().paused).is_false()
	assert_bool(app.screen is ScrollContainer).is_true()

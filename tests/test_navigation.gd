class_name TestNavigation
extends GdUnitTestSuite

func before_test() -> void:
	ArcadeProgress.storage_path = "user://test_navigation.cfg"

func after_test() -> void:
	get_tree().paused = false
	ArcadeProgress.storage_path = "user://arcade_progress.cfg"
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_navigation_memory_campaign.cfg" + suffix))

func _app() -> Control:
	var viewport := auto_free(SubViewport.new()) as SubViewport
	viewport.size = Vector2i(390, 844)
	viewport.world_2d = World2D.new()
	add_child(viewport)
	var app: Control = load("res://scenes/main.tscn").instantiate()
	viewport.add_child(app)
	await _settle()
	return app

func _settle() -> void:
	for frame in range(12):
		await get_tree().process_frame

func test_all_games_have_separate_pinned_back_and_pause_controls() -> void:
	var app := await _app()
	for id in LibraryStore.IDS:
		app.open_game(id)
		await _settle()
		var game: Control = app.screen
		var bar: Control = game.get_node("NavigationSurface/NavigationBar")
		var back: Button = bar.get_node("NavigateBack")
		var pause: Button = bar.get_node("PauseGame")
		assert_float(back.size.x).is_greater_equal(44)
		assert_float(back.size.y).is_greater_equal(44)
		assert_float(pause.size.x).is_greater_equal(44)
		if game is MemoryGame:
			assert_float(game.stats.global_position.y).is_greater_equal(bar.global_position.y + bar.size.y)
		var y := bar.global_position.y
		game.get_node("PageScroll").scroll_vertical = 100
		await _settle()
		assert_float(bar.global_position.y).is_equal(y)
		back.pressed.emit()
		assert_bool(game.has_node("ReturnConfirmation")).is_true()
		assert_bool(get_tree().paused).is_true()
		var dialog := game.get_node("ReturnConfirmation") as GameMenu
		dialog.find_child("KeepPlaying", true, false).pressed.emit()
		assert_bool(get_tree().paused).is_false()
		assert_object(app.screen).is_same(game)
		await _settle()

func test_confirm_return_restores_list_position_and_focus() -> void:
	var app := await _app()
	app.screen.scroll_vertical = 400
	await _settle()
	var previous: int = app.screen.scroll_vertical
	app.open_game("snake")
	await _settle()
	GameMenu.request_return(app.screen)
	app.screen.get_node("ReturnConfirmation").find_child("ConfirmReturn", true, false).pressed.emit()
	await _settle()
	assert_bool(app.screen is ScrollContainer).is_true()
	assert_bool(get_tree().paused).is_false()
	assert_int(app.screen.scroll_vertical).is_equal(previous)
	assert_bool(app.screen.find_child("Play_snake", true, false).has_focus()).is_true()

func test_pause_is_distinct_from_return_and_cancels_fruit_drag() -> void:
	var app := await _app()
	app.open_game("watermelon")
	await _settle()
	app.screen.board.pointer_down = true
	app.screen.board.active_touch = 1
	app.screen.get_node("NavigationSurface/NavigationBar/PauseGame").pressed.emit()
	assert_bool(app.screen.has_node("ReturnConfirmation")).is_false()
	assert_bool(app.screen.board.pointer_down).is_false()
	assert_int(app.screen.board.active_touch).is_equal(-1)
	(app.screen.get_child(app.screen.get_child_count() - 1) as GameMenu).close()

func test_rotation_pause_preserves_round_and_existing_menu() -> void:
	var app := await _app()
	app.open_game("watermelon")
	await _settle()
	var game: WatermelonGame = app.screen
	game.board.pointer_down = true
	var generation := game.board.generation
	app.set_rotation_blocked(true)
	assert_bool(get_tree().paused).is_true()
	assert_bool(game.board.pointer_down).is_false()
	app.set_rotation_blocked(false)
	assert_bool(get_tree().paused).is_false()
	assert_int(game.board.generation).is_equal(generation)
	game.pause_game()
	app.set_rotation_blocked(true)
	app.set_rotation_blocked(false)
	assert_bool(get_tree().paused).is_true()
	(game.get_child(game.get_child_count() - 1) as GameMenu).close()

func test_portrait_controls_use_bottom_of_available_screen() -> void:
	var app := await _app()
	for id in ["gomoku", "reversi", "ludo", "2048", "snake", "tap_match", "jigsaw"]:
		app.open_game(id)
		await _settle()
		var game: ArcadeGame = app.screen
		assert_float(game.side.global_position.y + game.side.size.y).is_greater_equal(810)
		assert_float(game.board.size.x).is_greater_equal(300)
		assert_float(game.board.global_position.y).is_greater_equal(120)

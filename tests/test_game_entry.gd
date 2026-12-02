class_name TestGameEntry
extends GdUnitTestSuite

const Entry = preload("res://scripts/ui/game_entry.gd")
var app: Control
var viewport: SubViewport
func before_test() -> void:
	ArcadeProgress.storage_path = "user://test_game_entry.cfg"
	ChessGame.settings_path = "user://test_game_entry_chess.cfg"
	SpotArcadeGame.save_path = "user://test_game_entry_spot.cfg"
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("test_game_entry"): DirAccess.remove_absolute("user://" + file)
	viewport = SubViewport.new()
	viewport.size = Vector2i(320,568)
	add_child(viewport)
	app = preload("res://scenes/main.tscn").instantiate()
	app.store.file_path = "user://test_game_entry_library.cfg"
	viewport.add_child(app)
	await settle()
func after_test() -> void:
	get_tree().paused = false
	viewport.queue_free()
	await get_tree().process_frame
	ArcadeProgress.storage_path = "user://arcade_progress.cfg"
	ChessGame.settings_path = "user://chess_settings.cfg"
	SpotArcadeGame.save_path = ""
func settle() -> void:
	for i in range(8): await get_tree().process_frame
func test_new_launch_freezes_game_and_applies_only_confirmed_options() -> void:
	app.enter_game("snake")
	await settle()
	var game: SnakeGame = app.screen.game
	var entry: GamePreparation = app.screen
	assert_bool(get_tree().paused).is_false()
	assert_bool(game.can_process()).is_false()
	assert_bool(game.running).is_false()
	for button in entry.content.find_children("*", "Button", true, false):
		if button.text == "敏捷": button.pressed.emit()
	assert_float(game.speed).is_equal(0.16)
	entry.find_child("StartGame", true, false).pressed.emit()
	await settle()
	assert_float(game.speed).is_equal(0.11)
	assert_bool(game.running).is_true()
	assert_bool(get_tree().paused).is_false()
func test_resume_keeps_restored_tetris_layout() -> void:
	app.open_game("tetris")
	var game: TetrisArcadeGame = app.screen
	game._start()
	game._drop()
	game.session.checkpoint(game)
	app.show_home()
	await settle()
	app.enter_game("tetris")
	await settle()
	game = app.screen.game
	var entry: GamePreparation = app.screen
	var cells: Array = game.rules.cells.duplicate()
	var score: int = game.rules.score
	assert_bool(entry.find_child("PreparationBack", true, false) != null).is_true()
	entry.find_child("ContinueGame", true, false).pressed.emit()
	await settle()
	assert_array(game.rules.cells).is_equal(cells)
	assert_int(game.rules.score).is_equal(score)
	assert_bool(game.running).is_true()
func test_launch_cancel_returns_without_starting() -> void:
	app.enter_game("snake")
	await settle()
	app.screen.find_child("PreparationBack", true, false).pressed.emit()
	await settle()
	assert_bool(app.screen is ScrollContainer).is_true()
	assert_bool(get_tree().paused).is_false()
func test_nested_menu_does_not_steal_existing_pause() -> void:
	app.open_game("snake")
	var outer := GameMenu.open(app.screen, "outer", "", Callable(), Callable())
	var inner := GameMenu.open(app.screen, "inner", "", Callable(), Callable())
	inner.close()
	await settle()
	assert_bool(get_tree().paused).is_true()
	outer.close()
	await settle()
	assert_bool(get_tree().paused).is_false()
func test_card_drag_cancel_does_not_launch_and_tap_does() -> void:
	var card: Control = app.home_grid.get_child(0)
	var point := Vector2(24,24)
	card._begin(point)
	card._finish(point + Vector2(0,50), false)
	assert_bool(app.screen is ScrollContainer).is_true()
	card._begin(point)
	card._finish(point, true)
	assert_bool(app.screen is ScrollContainer).is_true()
	card._begin(point)
	card._finish(point, false)
	await settle()
	assert_str(app.current_game_id).is_equal("memory")
	assert_bool(app.screen is GamePreparation).is_true()

func test_long_menu_touch_drag_scrolls_without_activating_buttons() -> void:
	app.open_game("ludo")
	app.screen.pause_game()
	await settle()
	var menu: GameMenu = app.screen.get_child(app.screen.get_child_count() - 1)
	var scroll: ScrollContainer = menu.get_child(1)
	var origin := scroll.get_global_rect().get_center()
	var down := InputEventScreenTouch.new()
	down.position = origin
	down.pressed = true
	viewport.push_input(down, true)
	for step in range(1, 6):
		var drag := InputEventScreenDrag.new()
		drag.position = origin - Vector2(0, step * 24)
		drag.relative = Vector2(0, -24)
		viewport.push_input(drag, true)
		await get_tree().process_frame
	var up := InputEventScreenTouch.new()
	up.position = origin - Vector2(0, 120)
	viewport.push_input(up, true)
	await settle()
	assert_int(scroll.scroll_vertical).is_greater(60)
	assert_bool(menu.is_queued_for_deletion()).is_false()
	assert_str(app.current_game_id).is_equal("ludo")
	assert_bool(get_tree().paused).is_true()

func test_home_without_script_supports_rotation_and_shared_route() -> void:
	assert_bool(app.screen is ScrollContainer).is_true()
	assert_str(GameSessions.identity(app.screen)).is_empty()
	app.set_rotation_blocked(true)
	assert_bool(get_tree().paused).is_true()
	app.set_rotation_blocked(false)
	assert_bool(get_tree().paused).is_false()
	app.apply_game_route("memory")
	await settle()
	assert_bool(app.screen is GamePreparation).is_true()
	assert_str(app.current_game_id).is_equal("memory")

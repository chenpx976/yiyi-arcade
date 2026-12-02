class_name TestPreparationLifecycle
extends GdUnitTestSuite

var app: Control
var viewport: SubViewport
var previous_progress: String
var previous_chess: String
var previous_spot: String

func before_test() -> void:
	previous_progress = ArcadeProgress.storage_path
	previous_chess = ChessGame.settings_path
	previous_spot = SpotArcadeGame.save_path
	ArcadeProgress.storage_path = "user://test_preparation_lifecycle.cfg"
	ChessGame.settings_path = "user://test_preparation_lifecycle_chess.cfg"
	SpotArcadeGame.save_path = "user://test_preparation_lifecycle_spot.cfg"
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("test_preparation_lifecycle"): DirAccess.remove_absolute("user://" + file)
	viewport = SubViewport.new()
	viewport.size = Vector2i(440, 956)
	add_child(viewport)
	app = preload("res://scenes/main.tscn").instantiate()
	app.store.file_path = "user://test_preparation_lifecycle_library.cfg"
	viewport.add_child(app)
	await settle()

func after_test() -> void:
	get_tree().paused = false
	viewport.queue_free()
	await get_tree().process_frame
	ArcadeProgress.storage_path = previous_progress
	ChessGame.settings_path = previous_chess
	SpotArcadeGame.save_path = previous_spot

func settle() -> void:
	for frame in range(4): await get_tree().process_frame

func test_backgrounding_preparation_does_not_pause_behind_the_page() -> void:
	for id in LibraryStore.IDS:
		app.enter_game(id)
		await settle()
		get_tree().notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		get_tree().notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		get_tree().notification(Node.NOTIFICATION_APPLICATION_RESUMED)
		await settle()
		assert_bool(get_tree().paused).override_failure_message(id + " preparation must remain usable after background").is_false()
		assert_bool(app.screen.can_process()).override_failure_message(id + " preparation input must process").is_true()
		assert_int(get_tree().get_nodes_in_group("game_menus").size()).override_failure_message(id + " must not open a hidden pause menu").is_equal(0)
		get_tree().paused = false
		app.show_home()
		await settle()

func test_started_memory_still_saves_and_pauses_in_background() -> void:
	app.enter_game("memory")
	app.screen.find_child("StartGame", true, false).pressed.emit()
	var game: MemoryGame = app.screen
	game.locked = false
	game.moves = 3
	game.elapsed = 4.0
	game.has_flipped = true
	get_tree().notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_int(game.journey.saved_round().moves).is_equal(3)
	get_tree().notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await settle()
	assert_bool(get_tree().paused).is_true()
	assert_int(get_tree().get_nodes_in_group("game_menus").size()).is_equal(1)
	assert_bool(get_tree().get_nodes_in_group("game_menus")[0].is_visible_in_tree()).is_true()

func test_background_pause_from_old_round_does_not_pause_restarted_round() -> void:
	app.enter_game("memory")
	app.screen.find_child("StartGame", true, false).pressed.emit()
	var game: MemoryGame = app.screen
	get_tree().notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	game.restart()
	await settle()
	assert_bool(get_tree().paused).is_false()
	assert_int(get_tree().get_nodes_in_group("game_menus").size()).is_equal(0)

func test_background_pause_does_not_follow_navigation_to_library() -> void:
	app.enter_game("memory")
	app.screen.find_child("StartGame", true, false).pressed.emit()
	get_tree().notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	app.show_home()
	await settle()
	assert_bool(get_tree().paused).is_false()
	assert_bool(app.screen is ScrollContainer).is_true()
	assert_int(get_tree().get_nodes_in_group("game_menus").size()).is_equal(0)

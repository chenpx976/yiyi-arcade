class_name TestLudoPolish
extends GdUnitTestSuite

func before() -> void:
	ArcadeProgress.storage_path = "user://test_ludo_polish.cfg"

func after() -> void:
	get_tree().paused = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArcadeProgress.storage_path))
	ArcadeProgress.storage_path = "user://arcade_progress.cfg"

func game_screen() -> LudoGame:
	var viewport := auto_free(SubViewport.new()) as SubViewport
	viewport.size = Vector2i(390, 844)
	add_child(viewport)
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	viewport.add_child(app)
	app.open_game("ludo")
	await get_tree().create_timer(0.1).timeout
	var game: LudoGame = app.screen
	game.ai_enabled = false
	game.muted = true
	return game

func test_express_launches_on_five_without_bonus_turn() -> void:
	var rules := LudoRules.new()
	rules.launch_min = 5
	rules.finish_goal = 2
	rules.start()
	rules.roll(5)
	assert_bool(rules.play(0)).is_true()
	assert_int(rules.planes[0][0]).is_equal(0)
	assert_int(rules.turn).is_equal(1)
	var classic := LudoRules.new()
	classic.start()
	classic.roll(5)
	assert_bool(classic.play(0)).is_false()

func test_express_finishes_at_two_and_classic_requires_four() -> void:
	for goal in [2, 4]:
		var rules := LudoRules.new()
		rules.finish_goal = goal
		rules.start()
		rules.planes[0] = [57, 56, -1, -1]
		rules.roll(1)
		rules.play(1)
		assert_int(rules.winner).is_equal(0 if goal == 2 else -1)

func test_center_die_rolls_once_and_resets_on_restart() -> void:
	var game := await game_screen()
	game.board.tapped.emit(Vector2.ONE * 0.5)
	assert_bool(game.busy).is_true()
	assert_bool(game.board.rolling).is_true()
	game.board.tapped.emit(Vector2.ONE * 0.5)
	assert_float(game.roll_age).is_less_equal(0.55)
	game.new_round()
	await get_tree().create_timer(0.7).timeout
	assert_int(game.rules.die).is_equal(0)
	assert_bool(game.board.rolling).is_false()

func test_capture_return_is_locked_and_pauses_with_game() -> void:
	var game := await game_screen()
	game.rules.planes[0][0] = 0
	game.rules.planes[1][0] = 40
	game.rules.roll(1)
	game._choose(0)
	assert_int(game.board.captured.size()).is_equal(1)
	assert_int(game.rules.planes[1][0]).is_equal(-1)
	await get_tree().create_timer(0.4).timeout
	assert_bool(game.busy).is_true()
	game.pause_game()
	var progress: float = game.board.return_progress
	await get_tree().create_timer(0.2).timeout
	assert_float(game.board.return_progress).is_equal(progress)
	var menu := game.get_child(game.get_child_count() - 1) as GameMenu
	menu.close()
	await get_tree().create_timer(0.6).timeout
	assert_bool(game.busy).is_false()
	assert_float(game.board.return_progress).is_equal(1.0)

func test_restart_clears_capture_flight_and_old_completion() -> void:
	var game := await game_screen()
	game.rules.planes[0][0] = 0
	game.rules.planes[1][0] = 40
	game.rules.roll(1)
	game._choose(0)
	game.express = true
	game.new_round()
	await get_tree().create_timer(1).timeout
	assert_bool(game.busy).is_false()
	assert_int(game.board.captured.size()).is_equal(0)
	assert_int(game.rules.finish_goal).is_equal(2)
	assert_str(game.game_id).is_equal("ludo_express")
	assert_int(game.rules.planes[0][0]).is_equal(-1)

func test_art_atlases_are_loaded_with_transparent_sprite_padding() -> void:
	var game := await game_screen()
	assert_int(game.board.plane_textures.size()).is_equal(4)
	assert_int(game.board.tile_textures.size()).is_equal(16)
	assert_int(game.board.dice_textures.size()).is_equal(6)
	for texture in [LudoBoard.PLANE_ATLAS, LudoBoard.TILE_ATLAS, LudoBoard.DICE_ATLAS]:
		var img: Image = texture.get_image()
		assert_int(img.get_width()).is_greater_equal(1024)
		assert_float(img.get_pixel(0, 0).a).is_less(0.02)
		assert_bool(img.has_mipmaps()).is_true()

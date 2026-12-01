extends GdUnitTestSuite

func before() -> void:
	ChessGame.settings_path = "user://test_character_skins_%d.cfg" % OS.get_process_id()
	ArcadeProgress.storage_path = "user://test_character_progress_%d.cfg" % OS.get_process_id()

func after() -> void:
	get_tree().paused = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ChessGame.settings_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArcadeProgress.storage_path))
	ChessGame.settings_path = "user://chess_settings.cfg"
	ArcadeProgress.storage_path = "user://arcade_progress.cfg"

func make_game(script: Script) -> Control:
	var game: Control = auto_free(script.new())
	game.size = Vector2(440, 956)
	add_child(game)
	game.muted = true
	for i in range(6): await get_tree().process_frame
	return game

func test_changing_characters_preserves_round_and_placement_preference() -> void:
	var game: ChessGame = await make_game(preload("res://scripts/games/chess_game.gd"))
	game.ai_enabled = false
	game._set_placement_mode(true)
	game._play(112)
	game._select(game.board.point_at(113) / game.board.size)
	var cells: Array = game.rules.cells.duplicate()
	var serial := game.round_serial
	game._set_character(0, 17)
	game._set_character(1, 86)
	assert_array(game.rules.cells).is_equal(cells)
	assert_int(game.selected).is_equal(113)
	assert_int(game.round_serial).is_equal(serial)
	var restored: ChessGame = await make_game(preload("res://scripts/games/chess_game.gd"))
	assert_array(restored.character_ids).is_equal([17, 86])
	assert_bool(restored.confirm_moves).is_true()
	game._set_character(0, -1)
	assert_object(game.board.character_textures[0]).is_null()
	assert_int(game.character_ids[1]).is_equal(86)

func test_invalid_saved_characters_fall_back_to_classic() -> void:
	var config := ConfigFile.new()
	config.set_value("gomoku", "character_0", 104)
	config.set_value("gomoku", "character_1", "17")
	config.save(ChessGame.settings_path)
	var game: ChessGame = await make_game(preload("res://scripts/games/chess_game.gd"))
	assert_array(game.character_ids).is_equal([-1, -1])

func test_link_characters_stay_fixed_through_shuffle_and_complete_all_modes() -> void:
	var game: LinkArcadeGame = await make_game(preload("res://scripts/games/link_arcade_game.gd"))
	game.set_process(false)
	for mode in range(3):
		for level in [1, 4, 9]:
			game.mode = mode
			game.level = level
			game.new_round()
			var roster := game.character_ids.duplicate()
			var categories := {}
			for id in roster:
				assert_bool(categories.has(MonsterCatalog.CATEGORIES[id])).is_false()
				categories[MonsterCatalog.CATEGORIES[id]] = true
			var before := game.rules.cells.duplicate()
			before.sort()
			game._shuffle()
			var after := game.rules.cells.duplicate()
			after.sort()
			assert_array(after).is_equal(before)
			for pair_index in range(18):
				if game.rules.won: break
				var pair := game.rules.hint()
				assert_int(pair.size()).is_equal(2)
				if pair.size() != 2: break
				game._tap(game.board.point_at(pair[0]))
				game._tap(game.board.point_at(pair[1]))
				game.rules.settle()
				game.pending_settle = false
				assert_array(game.character_ids).is_equal(roster)
			assert_bool(game.rules.won).is_true()

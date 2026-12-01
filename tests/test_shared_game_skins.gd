extends GdUnitTestSuite
const Style = preload("res://scripts/ui/game_character_style.gd")

func before() -> void:
	ArcadeProgress.storage_path = "user://test_shared_skins_%d.cfg" % OS.get_process_id()
	ChessGame.settings_path = "user://test_shared_chess_%d.cfg" % OS.get_process_id()

func after() -> void:
	get_tree().paused = false
	for path in [Style.settings_path(), ArcadeProgress.storage_path, ChessGame.settings_path, ArcadeProgress.storage_path.get_basename() + "_sokoban_v2.cfg"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	ArcadeProgress.storage_path = "user://arcade_progress.cfg"
	ChessGame.settings_path = "user://chess_settings.cfg"

func make_game(script: Script) -> ArcadeGame:
	var game: ArcadeGame = auto_free(script.new())
	game.size = Vector2(440, 956)
	add_child(game)
	game.muted = true
	for i in range(6): await get_tree().process_frame
	return game

func test_reversi_uses_own_preferences_and_flips_to_new_owner_portrait() -> void:
	var game := auto_free(ChessGame.new()) as ChessGame
	game.reversi = true
	game.size = Vector2(440, 956)
	add_child(game)
	game.ai_enabled = false
	game.muted = true
	game._set_character(0, 17)
	game._set_character(1, 86)
	var move: int = game.rules.legal_moves(1)[0]
	game._play(move)
	for index in game.rules.flipped:
		assert_int(game.board.cells[index]).is_equal(1)
	assert_int(game.rules.history.size()).is_equal(1)
	var config := ConfigFile.new()
	config.load(ChessGame.settings_path)
	assert_int(config.get_value("reversi", "character_0", -1)).is_equal(17)
	assert_int(config.get_value("gomoku", "character_0", -1)).is_equal(-1)

func test_theme_switches_preserve_active_rules() -> void:
	var bubble: BubbleArcadeGame = await make_game(preload("res://scripts/games/bubble_arcade_game.gd"))
	bubble.set_process(false)
	var cells: Array = bubble.rules.cells.duplicate()
	bubble._fire(Vector2(200, 60))
	var ball: Vector2 = bubble.rules.ball
	var shots: int = bubble.rules.shots_left
	bubble.board.character_theme = false
	assert_array(bubble.rules.cells).is_equal(cells)
	assert_vector(bubble.rules.ball).is_equal(ball)
	assert_int(bubble.rules.shots_left).is_equal(shots)
	assert_bool(bubble.rules.flying).is_true()
	var mole: MoleArcadeGame = await make_game(preload("res://scripts/games/mole_arcade_game.gd"))
	mole.set_process(false)
	mole.rules.running = true
	mole.rules.spawn(0, 2)
	mole.rules.ages[0] = 0.3
	mole.rules.hit(0)
	mole.board.character_theme = false
	assert_int(mole.rules.armor[0]).is_equal(1)
	assert_bool(mole.rules.hit(0)).is_true()
	assert_int(mole.rules.hits).is_equal(1)

func test_ludo_and_sokoban_load_independent_choices_without_affecting_rules() -> void:
	var config := ConfigFile.new()
	config.set_value("ludo", "side_0", 9)
	config.set_value("ludo", "side_1", -1)
	config.set_value("sokoban", "worker", 86)
	config.set_value("bubble", "theme", -1)
	config.save(Style.settings_path())
	var ludo: LudoGame = await make_game(preload("res://scripts/games/ludo_game.gd"))
	ludo.ai_enabled = false
	assert_object(ludo.board.character_textures[0].atlas).is_same(MonsterCatalog.ATLASES[1])
	assert_object(ludo.board.character_textures[1]).is_null()
	assert_array(ludo.rules.planes[0]).is_equal([-1, -1, -1, -1])
	ludo.rules.roll(6)
	ludo._choose(0)
	assert_int(ludo.rules.planes[0][0]).is_equal(0)
	var sokoban: SokobanArcadeGame = await make_game(preload("res://scripts/games/sokoban_arcade_game.gd"))
	assert_object(sokoban.board.character_texture.atlas).is_same(MonsterCatalog.ATLASES[10])
	var before: Array = sokoban.rules.boxes.duplicate()
	sokoban.board.character_texture = MonsterCatalog.portrait(17)
	assert_array(sokoban.rules.boxes).is_equal(before)
	var bubble: BubbleArcadeGame = await make_game(preload("res://scripts/games/bubble_arcade_game.gd"))
	assert_bool(bubble.board.character_theme).is_false()

func test_invalid_choices_fall_back_and_namespaces_stay_separate() -> void:
	var config := ConfigFile.new()
	config.set_value("sokoban", "worker", "86")
	config.set_value("ludo", "side_0", 104)
	config.save(Style.settings_path())
	assert_int(Style.read_choice("sokoban", "worker", 8)).is_equal(8)
	assert_int(Style.read_choice("ludo", "side_0", 17)).is_equal(17)
	assert_int(Style.read_choice("bubble", "theme", 1)).is_equal(1)

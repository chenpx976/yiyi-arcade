extends GdUnitTestSuite

const Game = preload("res://scripts/games/sokoban_arcade_game.gd")
const PATH := "/tmp/sokoban-polish-store.cfg"

func before_test() -> void:
	ArcadeProgress.storage_path = "user://sokoban_polish_test_profile.cfg"
	for suffix in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(PATH + suffix)

func after_test() -> void:
	for suffix in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(PATH + suffix)
	ArcadeProgress.storage_path = "user://arcade_progress.cfg"

func test_legacy_route_and_record_remain_readable() -> void:
	var game = auto_free(Game.new())
	var old := ConfigFile.new()
	old.set_value("session", "level", 2)
	old.set_value("session", "route", "03")
	old.set_value("level_1", "pushes", 1)
	old.set_value("level_1", "moves", 1)
	assert_bool(game._valid_journal(old)).is_true()
	old.save(PATH)
	game.save_path = PATH
	game._load_journal()
	assert_str(game.journal.get_value("session", "route")).is_equal("03")
	assert_int(game.journal.get_value("level_1", "pushes")).is_equal(1)

func test_invalid_routes_types_and_post_win_moves_are_rejected() -> void:
	var game = auto_free(Game.new())
	for route in ["x", "11", "00000", 42]:
		var file := ConfigFile.new()
		file.set_value("session", "route", route)
		assert_bool(game._valid_journal(file)).is_false()
	var wrong := ConfigFile.new()
	wrong.set_value("session", "level", 13)
	assert_bool(game._valid_journal(wrong)).is_false()
	wrong.set_value("session", "level", 1)
	wrong.set_value("level_1", "pushes", "bad")
	assert_bool(game._valid_journal(wrong)).is_false()

func test_corrupt_primary_falls_back_without_overwriting_good_backup() -> void:
	var good := ConfigFile.new()
	good.set_value("session", "level", 2)
	good.set_value("session", "route", "03")
	good.save(PATH + ".bak")
	var bad := ConfigFile.new()
	bad.set_value("session", "level", "wrong")
	bad.save(PATH)
	var game = auto_free(Game.new())
	game.save_path = PATH
	game._load_journal()
	assert_int(game.journal.get_value("session", "level")).is_equal(2)
	game.level = 2
	game.route = "03"
	game._save()
	var backup := ConfigFile.new()
	backup.load(PATH + ".bak")
	assert_bool(game._valid_journal(backup)).is_true()
	assert_str(backup.get_value("session", "route")).is_equal("03")
	assert_int(game.save_error).is_equal(OK)
	assert_bool(FileAccess.file_exists(PATH + ".tmp")).is_false()

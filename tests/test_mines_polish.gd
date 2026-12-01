extends GdUnitTestSuite
const Store = preload("res://scripts/rules/mines_session_store.gd")
const PATH := "/tmp/mines_polish_store_test.cfg"

func after_test() -> void:
	Store.clear(PATH)

func test_backup_validation_and_first_click() -> void:
	var d := {"mode": 1, "elapsed": 0.0, "started": false, "assisted": false, "flag_mode": true, "mines": [], "opened": [], "flags": [3]}
	assert_bool(Store.valid(d)).is_true()
	Store.write_data(PATH, d)
	d.assisted = true
	Store.write_data(PATH, d)
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("broken")
	file.close()
	assert_bool(Store.read_data(PATH).assisted).is_false()
	d.opened = [0]
	assert_bool(Store.valid(d)).is_false()

func test_reject_invalid_board_and_preserve_assistance() -> void:
	var r := ClassicMinesRules.new()
	r.start(2)
	r.reveal(100)
	var d := {"mode": 2, "elapsed": 12.5, "started": true, "assisted": true, "flag_mode": false, "mines": r.mines, "opened": r.opened, "flags": []}
	Store.write_data(PATH, d)
	var loaded := Store.read_data(PATH)
	assert_array(loaded.mines).is_equal(r.mines)
	assert_array(loaded.opened).is_equal(r.opened)
	assert_bool(loaded.assisted).is_true()
	d.flags = [r.opened[0]]
	assert_bool(Store.valid(d)).is_false()

func test_recovered_backup_survives_save_and_second_corruption() -> void:
	var original := {"mode": 1, "elapsed": 0.0, "started": false, "assisted": true, "flag_mode": true, "mines": [], "opened": [], "flags": [3]}
	Store.write_data(PATH, original)
	Store.write_data(PATH, original)
	_corrupt_primary()
	var recovered := Store.read_data(PATH)
	assert_bool(recovered.is_empty()).is_false()
	recovered.elapsed = 5.0
	Store.write_data(PATH, recovered)
	assert_float(Store.read_data(PATH).elapsed).is_equal(5.0)
	_corrupt_primary()
	var again := Store.read_data(PATH)
	assert_bool(again.is_empty()).is_false()
	assert_bool(again.assisted).is_true()
	assert_array(again.flags).is_equal([3])
	assert_float(again.elapsed).is_equal(0.0)

func _corrupt_primary() -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("broken")
	file.close()

func test_record_values_reject_bad_types_and_nonfinite_numbers() -> void:
	for bad in [null, "12", {}, [], true, -1, INF, -INF, NAN]:
		assert_float(Store.record_seconds(bad)).is_equal(-1.0)
	assert_float(Store.record_seconds(0)).is_equal(0.0)
	assert_float(Store.record_seconds(12.5)).is_equal(12.5)

func test_exit_saves_to_captured_path_after_global_path_changes() -> void:
	var previous_path := ArcadeProgress.storage_path
	var initial := "/tmp/mines_polish_capture_origin.cfg"
	var changed := "/tmp/mines_polish_capture_changed.cfg"
	Store.clear(initial + ".mines-session")
	Store.clear(changed + ".mines-session")
	ArcadeProgress.storage_path = initial
	var game := MinesArcadeGame.new()
	add_child(game)
	game.play(20, false)
	# The exit save must persist this state, not merely leave the prior save intact.
	game.elapsed = 123.0
	var expected_mines := game.rules.mines.duplicate()
	ArcadeProgress.storage_path = changed
	remove_child(game)
	game.free()
	ArcadeProgress.storage_path = previous_path
	var restored := Store.read_data(initial + ".mines-session")
	assert_bool(restored.is_empty()).is_false()
	assert_float(restored.get("elapsed", -1.0)).is_equal(123.0)
	assert_array(restored.get("mines", [])).is_equal(expected_mines)
	for suffix in ["", ".bak", ".tmp", ".bak.tmp", ".records"]:
		assert_bool(FileAccess.file_exists(changed + ".mines-session" + suffix)).is_false()
	Store.clear(initial + ".mines-session")
	Store.clear(changed + ".mines-session")

extends GdUnitTestSuite
const Store = preload("res://scripts/games/spot_journal_store.gd")
const PATH := "user://spot_polish_store_test.cfg"

func snapshot() -> ConfigFile:
	var data := ConfigFile.new()
	data.set_value("scene", "level", 5)
	data.set_value("scene", "found", [0, 3])
	data.set_value("scene", "elapsed", 12.5)
	return data

func after_test() -> void:
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + suffix))

func test_legacy_snapshot_and_additive_best_awards() -> void:
	var store := Store.new()
	store.path = PATH
	assert_bool(store.valid(snapshot())).is_true()
	store.record(5, 3)
	store.record(5, 1)
	store.save(snapshot())
	assert_int(store.last_error).is_equal(OK)
	var resumed := Store.new()
	resumed.path = PATH
	var data := resumed.load_data()
	assert_array(data.get_value("scene", "found")).is_equal([0, 3])
	assert_int(resumed.stars[4]).is_equal(3)

func test_semantic_corruption_recovers_and_does_not_poison_backup() -> void:
	var store := Store.new()
	store.path = PATH
	store.record(5, 2)
	store.save(snapshot())
	store.save(snapshot())
	var bad := snapshot()
	bad.set_value("scene", "found", [99])
	bad.save(PATH)
	var recovered := Store.new()
	recovered.path = PATH
	var data := recovered.load_data()
	assert_bool(recovered.recovered).is_true()
	assert_array(data.get_value("scene", "found")).is_equal([0, 3])
	recovered.save(data)
	var backup := ConfigFile.new()
	backup.load(PATH + ".bak")
	assert_bool(recovered.valid(backup)).is_true()
	assert_int(recovered.stars[4]).is_equal(2)

func test_invalid_variants_rejected_without_conversion() -> void:
	var store := Store.new()
	for pair in [["level", "five"], ["found", [0, 0]], ["misses", {}], ["hints", -1], ["elapsed", NAN]]:
		var data := snapshot()
		data.set_value("scene", pair[0], pair[1])
		assert_bool(store.valid(data)).is_false()
	var wrong_album := snapshot()
	wrong_album.set_value("album", "stars", [4, 0, 0, 0, 0, 0])
	assert_bool(store.valid(wrong_album)).is_false()

func test_original_six_round_ids_and_album_migrate() -> void:
	var data := snapshot()
	data.set_value("album", "stars", [3, 2, 1, 0, 3, 2])
	data.save(PATH)
	var store := Store.new()
	store.path = PATH
	store.load_data()
	assert_array(store.stars).is_equal([3, 2, 1, 0, 3, 2, 0, 0, 0, 0])
	assert_array(ClassicSpotRules.SCENE_ORDER.slice(0, 6)).is_equal([0, 1, 0, 1, 0, 1])

func test_new_scene_hit_targets_all_sizes() -> void:
	var rules := ClassicSpotRules.new()
	for stage in [9, 10]:
		rules.start(stage)
		for dimensions in [Vector2(228, 152), Vector2(424, 282.667), Vector2(640, 426.667)]:
			for index in range(6):
				var center := rules.hotspot(index).get_center()
				assert_int(rules.hit(center, dimensions)).is_equal(index)
				assert_int(rules.hit(center + Vector2(20, 0) / dimensions, dimensions)).is_equal(index)

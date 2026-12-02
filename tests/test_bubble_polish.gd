extends GdUnitTestSuite
const Store = preload("res://scripts/core/bubble_campaign_store.gd")
const Rules = preload("res://scripts/rules/classic_bubble_rules.gd")
const PATH := "/tmp/test_bubble_polish_store.cfg"

func after_test() -> void:
	for suffix in ["", ".tmp", ".bak"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + suffix))

func test_resume_preserves_next_shot_and_random_sequence() -> void:
	var r := Rules.new()
	r.campaign = true
	r.start(8)
	r.shoot(Vector2(100, 150))
	r.step(10)
	var store := Store.new(PATH)
	store.snapshot(r)
	var restored := Rules.new()
	restored.campaign = true
	assert_bool(Store.new(PATH).restore(restored)).is_true()
	assert_array(restored.cells).is_equal(r.cells)
	assert_int(restored.shots_left).is_equal(r.shots_left)
	assert_int(restored.rng.state).is_equal(r.rng.state)
	for i in range(3):
		r.shoot(Vector2(200, 100))
		restored.shoot(Vector2(200, 100))
		r.step(10)
		restored.step(10)
		assert_array(restored.cells).is_equal(r.cells)
		assert_int(restored.upcoming).is_equal(r.upcoming)

func test_in_flight_save_continues_the_same_shot() -> void:
	var r := Rules.new()
	r.start(1)
	var store := Store.new(PATH)
	store.snapshot(r)
	r.shoot(Vector2(180, 100))
	store.snapshot(r)
	var restored := Rules.new()
	Store.new(PATH).restore(restored)
	assert_int(restored.shots_used).is_equal(1)
	assert_bool(restored.flying).is_true()
	r.step(10)
	restored.step(10)
	assert_array(restored.cells).is_equal(r.cells)
	assert_int(restored.shots_left).is_equal(r.shots_left)
	assert_int(restored.score).is_equal(r.score)

func test_corruption_recovers_backup_and_records_never_regress() -> void:
	var r := Rules.new()
	r.start(1)
	var store := Store.new(PATH)
	store.record(1, 3, 3)
	store.snapshot(r)
	store.record(1, 1, 6)
	store.snapshot(r)
	assert_int(store.stars(1)).is_equal(3)
	assert_int(store.data.records["1"].shots).is_equal(3)
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("broken")
	file.close()
	var recovered := Store.new(PATH)
	assert_int(recovered.stars(1)).is_equal(3)
	assert_bool(recovered.restore(Rules.new())).is_true()

func test_rejects_invalid_cells_ammo_targets_and_version() -> void:
	var r := Rules.new()
	r.start(3)
	var store := Store.new(PATH)
	store.snapshot(r)
	for key in ["cells", "targets", "shots_left", "current", "won"]:
		var bad: Dictionary = store.data.round.duplicate(true)
		match key:
			"cells": bad.cells[0] = 9
			"targets": bad.targets.append(87)
			"shots_left": bad.shots_left = 999
			"current": bad.current = -1
			"won": bad.won = true
		assert_bool(Store.valid_round(bad)).is_false()

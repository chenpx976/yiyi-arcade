extends GdUnitTestSuite
const Store = preload("res://scripts/games/link_session_store.gd")
const Rules = preload("res://scripts/rules/classic_link_rules.gd")
const PATH := "/tmp/test_link_polish_session.cfg"

func after_test() -> void:
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + suffix))

func snapshot() -> Dictionary:
	var rules := Rules.new()
	rules.start_mode(1, 3)
	var pair := rules.hint()
	rules.select(pair[0])
	rules.select(pair[1])
	var ids: Array[int] = []
	for i in range(rules.cells.max()): ids.append(i)
	return {"mode": 1, "level": 3, "score": 100, "moves": 1, "rescues": 0,
		"helps": 0, "best_combo": 1, "pairs_total": 16, "cleared": 0, "elapsed": 12.5,
		"begun": true, "pending": true, "cells": rules.cells, "characters": ids}

func test_round_trip_preserves_mapping_and_pending_gravity() -> void:
	var store := Store.new(PATH)
	var saved := snapshot()
	store.write(saved, {"1:3": 2})
	assert_int(store.last_error).is_equal(OK)
	var restored := Store.new(PATH)
	assert_dict(restored.data.round).is_equal(saved)
	assert_dict(restored.data.records).is_equal({"1:3": 2})

func test_corrupt_primary_recovers_validated_backup() -> void:
	var store := Store.new(PATH)
	var saved := snapshot()
	store.write(saved, {})
	store.write(saved, {})
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("broken")
	file.close()
	var restored := Store.new(PATH)
	assert_dict(restored.data.round).is_equal(saved)
	# A subsequent write must not replace a good backup with corrupt bytes.
	restored.write(saved, {})
	assert_int(restored.last_error).is_equal(OK)

func test_completion_marker_does_not_revive_previous_round() -> void:
	var store := Store.new(PATH)
	store.write(snapshot(), {})
	store.write({}, {"1:3": 3})
	assert_dict(Store.new(PATH).data.round).is_empty()

func test_invalid_mapping_odd_counts_and_nonfinite_clock_rejected() -> void:
	var base := {"version": 1, "round": snapshot()}
	assert_bool(Store.valid(base)).is_true()
	for key in ["characters", "cells", "elapsed", "moves", "pending"]:
		var invalid := base.duplicate(true)
		match key:
			"characters": invalid.round.characters[1] = invalid.round.characters[0]
			"cells": invalid.round.cells[0] = 99
			"elapsed": invalid.round.elapsed = NAN
			"moves": invalid.round.moves = 500
			"pending": invalid.round.pending = "yes"
		assert_bool(Store.valid(invalid)).is_false()

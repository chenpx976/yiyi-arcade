extends GdUnitTestSuite

func test_chapters_exact_masks_unique_completion() -> void:
	var rules := ClassicSpotRules.new()
	for level in range(1, ClassicSpotRules.CHAPTERS.size() + 1):
		rules.start(level)
		assert_int(rules.differences.size()).is_between(3, 6)
		for index in range(12):
			assert_bool(rules.base[index] != rules.changed[index]).is_equal(index in rules.differences)
		for index in rules.differences:
			assert_bool(rules.select(index)).is_true()
			assert_bool(rules.select(index)).is_false()
		assert_bool(rules.won).is_true()
		rules.start(level)
		assert_array(rules.found).is_empty()

func test_hotspots_scale_and_have_44_point_targets() -> void:
	var rules := ClassicSpotRules.new()
	rules.start(6)
	for dimensions in [Vector2(260, 173.333), Vector2(424, 282.667), Vector2(800, 533.333)]:
		for index in range(6):
			var center: Vector2 = rules.hotspot(index).get_center()
			assert_int(rules.hit(center, dimensions)).is_equal(index)
			assert_int(rules.hit(center + Vector2(20, 0) / dimensions, dimensions)).is_equal(index)
	assert_int(rules.hit(Vector2(0.01, 0.98), Vector2(424, 282.667))).is_equal(-1)

func test_hint_does_not_solve_and_rating_has_no_failure() -> void:
	var rules := ClassicSpotRules.new()
	rules.start(6)
	assert_int(rules.hint()).is_equal(0)
	assert_array(rules.found).is_empty()
	rules.select(0)
	assert_int(rules.hint()).is_equal(1)
	rules.misses = 100
	rules.hints_used = 100
	assert_int(rules.rating()).is_equal(1)
	rules.start(1)
	assert_int(rules.rating()).is_equal(3)
	assert_int(rules.misses).is_equal(0)

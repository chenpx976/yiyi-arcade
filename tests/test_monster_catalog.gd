class_name TestMonsterCatalog
extends GdUnitTestSuite

func test_catalog_has_104_named_usable_portraits() -> void:
	assert_int(MonsterCatalog.NAMES.size()).is_equal(104)
	assert_int(MonsterCatalog.FAMILIES.size()).is_equal(104)
	assert_int(MonsterCatalog.REGIONS.size()).is_equal(104)
	var names := {}
	for id in range(104):
		assert_bool(names.has(MonsterCatalog.NAMES[id])).is_false()
		names[MonsterCatalog.NAMES[id]] = true
		var portrait := MonsterCatalog.portrait(id)
		assert_float(portrait.region.size.x).is_greater(20)
		assert_float(portrait.region.size.y).is_greater(20)
		var dimensions := portrait.atlas.get_size()
		var start := Vector2(roundi((id % 4) * dimensions.x / 4.0), roundi(floori(float(id % 8) / 4.0) * dimensions.y / 2.0))
		var end := Vector2(roundi((id % 4 + 1) * dimensions.x / 4.0), roundi((floori(float(id % 8) / 4.0) + 1) * dimensions.y / 2.0))
		var cell := Rect2(start, end - start)
		assert_bool(cell.encloses(portrait.region)).is_true()

func test_rounds_use_distinct_silhouettes_and_valid_pairs() -> void:
	for level in [1, 21, 41, 61, 81, 100]:
		var spec := MemoryLevels.level(level)
		var deck := MemoryLevels.make_deck(spec)
		var families := {}
		for id in MemoryLevels.order_for(spec):
			assert_int(id).is_between(0, 103)
			assert_int(deck.count(id)).is_equal(2)
			assert_bool(families.has(MonsterCatalog.FAMILIES[id])).is_false()
			families[MonsterCatalog.FAMILIES[id]] = true
		assert_int(families.size()).is_equal(spec.pairs)

func test_tap_match_shares_catalog_and_remains_solvable_at_every_level() -> void:
	for level in range(1, 5):
		var rules := TapMatchRules.new()
		rules.start(level)
		var kinds := {}
		for tile in rules.tiles:
			assert_int(tile.type).is_between(0, 103)
			kinds[tile.type] = true
		assert_int(kinds.size()).is_equal(5 if level == 1 else 8)
		assert_bool(rules.select(rules.solution[0])).is_true()
		assert_bool(rules.shuffle_remaining()).is_true()
		for tile in rules.tiles: assert_bool(kinds.has(tile.type)).is_true()
		var solution := rules.solution.duplicate()
		for index in solution:
			assert_bool(rules.select(index)).is_true()
		assert_bool(rules.won).is_true()
		assert_array(rules.tray).is_empty()

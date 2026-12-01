class_name TestMonsterCatalog
extends GdUnitTestSuite

func test_catalog_has_104_named_usable_portraits() -> void:
	assert_int(MonsterCatalog.NAMES.size()).is_equal(104)
	assert_int(MonsterCatalog.CATEGORIES.size()).is_equal(104)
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
		var categories := {}
		for id in MemoryLevels.order_for(spec):
			assert_int(id).is_between(0, 103)
			assert_int(deck.count(id)).is_equal(2)
			assert_bool(categories.has(MonsterCatalog.CATEGORIES[id])).is_false()
			categories[MonsterCatalog.CATEGORIES[id]] = true
		assert_int(categories.size()).is_equal(spec.pairs)

func test_categories_group_variants_without_grouping_all_toys() -> void:
	for group in [
		["木妖", "斧木妖", "树叶木妖", "黑斧木妖"],
		["蜗牛", "蓝蜗牛", "红蜗牛", "慢慢螺"],
		["沙鼠", "玩具白鼠", "玩具黑鼠"],
		["玩具蜘蛛", "绿玩具蜘蛛"],
		["石头人", "积木石人", "积木石人王"],
		["花花猪", "漂漂猪", "火野猪", "野猪", "钢甲猪"],
		["玩具机器人", "机器人队长", "积木机器人"]
	]:
		var category: String = MonsterCatalog.CATEGORIES[MonsterCatalog.NAMES.find(group[0])]
		for character_name in group:
			assert_str(MonsterCatalog.CATEGORIES[MonsterCatalog.NAMES.find(character_name)]).is_equal(category)
	var toy_categories := {}
	for character_name in ["玩具白鼠", "玩具蜘蛛", "玩具机器人", "褐色玩具熊", "玩具熊猫", "玩具木马"]:
		toy_categories[MonsterCatalog.CATEGORIES[MonsterCatalog.NAMES.find(character_name)]] = true
	assert_int(toy_categories.size()).is_equal(6)
	# Drawing every category must allow the different toy species together.
	var all_categories := {}
	for category in MonsterCatalog.CATEGORIES:
		assert_bool(category.is_empty()).is_false()
		all_categories[category] = true
	assert_int(MonsterCatalog.sample(all_categories.size()).size()).is_equal(all_categories.size())

func test_large_rounds_keep_16_distinct_categories_and_valid_pairs() -> void:
	for attempt in range(100):
		var spec := MemoryLevels.level(100)
		var deck := MemoryLevels.make_deck(spec)
		var categories := {}
		assert_int(deck.size()).is_equal(32)
		for id in MemoryLevels.order_for(spec):
			var category: String = MonsterCatalog.CATEGORIES[id]
			assert_bool(categories.has(category)).is_false()
			categories[category] = true
			assert_int(deck.count(id)).is_equal(2)
		assert_int(categories.size()).is_equal(16)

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

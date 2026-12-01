extends GdUnitTestSuite
const Rules = preload("res://scripts/rules/classic_link_rules.gd")

func test_all_modes_layouts_complete_and_preserve_even_counts() -> void:
	for mode in range(3):
		for stage in range(1, 10):
			var r := Rules.new()
			r.rng.seed = mode * 100 + stage
			r.start_mode(mode, stage)
			for kind in range(1, 13): assert_int(r.cells.count(kind) % 2).is_equal(0)
			for pair_index in range(18):
				if r.won: break
				var pair := r.hint()
				assert_int(pair.size()).is_equal(2)
				if pair.size() != 2: break
				var path := r.connection(pair[0], pair[1])
				var turns := 0
				for i in range(1, path.size() - 1):
					if path[i] - path[i-1] != path[i+1] - path[i]: turns += 1
				assert_int(turns).is_less_equal(2)
				r.select(pair[0])
				assert_bool(r.select(pair[1])).is_true()
				r.settle()
			assert_bool(r.won).is_true()

func test_blocked_and_outside_paths() -> void:
	var r := Rules.new()
	r.start_mode(0, 1)
	r.cells.fill(2)
	r.cells[7] = 1
	r.cells[28] = 1
	assert_array(r.connection(7, 28)).is_empty()
	r.cells[0] = 3
	r.cells[5] = 3
	var path := r.connection(0, 5)
	assert_array(path).is_not_empty()
	assert_bool(Vector2i(0, -1) in path).is_true()

func test_gravity_compacts_columns_and_shuffle_keeps_multiset() -> void:
	var r := Rules.new()
	r.start_mode(1, 2)
	var pair := r.hint()
	r.cells[pair[0]] = 0
	r.cells[pair[1]] = 0
	var previous := r.cells.duplicate()
	previous.sort()
	r.settle()
	for x in range(6):
		var occupied := false
		for y in range(6):
			if r.cells[y*6+x] != 0: occupied = true
			elif occupied: assert_bool(false).is_true()
	r.shuffle_remaining()
	var after := r.cells.duplicate()
	after.sort()
	assert_array(after).is_equal(previous)
	assert_array(r.hint()).is_not_empty()

func test_sparse_shuffle_always_provides_legal_pair() -> void:
	for seed_value in range(80):
		var r := Rules.new()
		r.rng.seed = seed_value
		r.start_mode(0, 8)
		for i in range(12):
			var pair := r.hint()
			r.select(pair[0])
			r.select(pair[1])
			r.settle()
		var before := r.cells.duplicate()
		before.sort()
		r.shuffle_remaining()
		var after := r.cells.duplicate()
		after.sort()
		assert_array(after).is_equal(before)
		assert_array(r.hint()).is_not_empty()

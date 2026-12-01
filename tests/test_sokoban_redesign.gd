extends GdUnitTestSuite

const Rules = preload("res://scripts/rules/classic_sokoban_rules.gd")

func test_every_authored_level_has_replayable_solution() -> void:
	for level in range(1, Rules.MAPS.size() + 1):
		var r := Rules.new()
		r.start(level)
		assert_int(r.boxes.size()).is_equal(r.goals.size())
		var result := r.solve()
		print("SOKOBAN LEVEL ", level, " ", result)
		assert_str(result.status).is_equal("solved")
		assert_int(r.moves).is_equal(0)
		for digit in result.path:
			assert_bool(r.move(Rules.DIRS[int(digit)])).is_true()
		assert_bool(r.won).is_true()
		assert_int(r.pushes).is_equal(Rules.OPTIMAL_PUSHES[level - 1])
		assert_int(Rules.rating(level, r.pushes)).is_equal(3)
		while r.undo(): pass
		assert_int(r.moves).is_equal(0)
		assert_int(r.pushes).is_equal(0)
		assert_bool(r.won).is_false()

func test_no_pulling_no_double_push_and_undo_restores_pushes() -> void:
	var r := Rules.new()
	r.load_rows(["#######", "#@$$..#", "#     #", "#######"])
	assert_bool(r.move(Vector2i.RIGHT)).is_false()
	assert_int(r.moves).is_equal(0)
	r.start(1)
	var original := r.boxes.duplicate()
	assert_bool(r.move(Vector2i.LEFT)).is_true()
	assert_array(r.boxes).is_equal(original)
	assert_bool(r.undo()).is_true()
	assert_bool(r.move(Vector2i.RIGHT)).is_true()
	assert_bool(r.won).is_true()
	assert_bool(r.undo()).is_true()
	assert_array(r.boxes).is_equal(original)
	assert_int(r.pushes).is_equal(0)

func test_static_dead_squares_and_frozen_cluster() -> void:
	var r := Rules.new()
	r.load_rows(["######", "#$ @ #", "#  . #", "#    #", "######"])
	assert_bool(r.deadlocked()).is_true()
	assert_str(r.solve().status).is_equal("impossible")
	r.load_rows(["#######", "#@    #", "# $$..#", "# $$..#", "#     #", "#######"])
	assert_bool(r.deadlocked()).is_true()
	r.start(12)
	assert_bool(r.deadlocked()).is_false()

func test_invalid_direction_and_search_limit_do_not_mutate() -> void:
	var r := Rules.new()
	r.start(12)
	var player := r.player
	var boxes := r.boxes.duplicate()
	assert_bool(r.move(Vector2i(2, 0))).is_false()
	assert_str(r.solve(0).status).is_equal("limit")
	assert_int(r.player).is_equal(player)
	assert_array(r.boxes).is_equal(boxes)
	assert_int(r.history.size()).is_equal(0)

func test_incremental_hint_yields_and_preserves_live_state() -> void:
	var r := Rules.new()
	r.start(12)
	var job := r.begin_solve()
	var result := r.step_solve(job, 1)
	assert_str(result.status).is_equal("searching")
	assert_int(job.cursor).is_equal(1)
	assert_int(r.moves).is_equal(0)
	assert_int(r.history.size()).is_equal(0)

func test_teaching_hint_identifies_reachable_stance_and_legal_push() -> void:
	for level in range(1, 13):
		var r := Rules.new()
		r.start(level)
		var result := r.solve()
		var lesson := r.teaching_hint(result.path)
		assert_bool(lesson.is_empty()).is_false()
		assert_bool(lesson.box in r.boxes).is_true()
		assert_bool(r.walking_paths(r.player, r.boxes).has(lesson.stand)).is_true()
		assert_int(r.moves).is_equal(0)

func test_rating_rewards_completion_without_punishing_exploration() -> void:
	assert_int(Rules.rating(12, 10)).is_equal(3)
	assert_int(Rules.rating(12, 15)).is_equal(2)
	assert_int(Rules.rating(12, 16)).is_equal(1)

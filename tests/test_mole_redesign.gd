extends GdUnitTestSuite
const Rules = preload("res://scripts/rules/classic_mole_rules.gd")

func test_targets_combo_and_no_double_score() -> void:
	var r := Rules.new()
	r.start()
	r.running = true
	for i in range(5):
		r.spawn(i,0)
		r.ages[i] = 0.3
		assert_bool(r.hit(i)).is_true()
	assert_int(r.score).is_equal(60)
	assert_bool(r.hit(4)).is_false()
	assert_int(r.hits).is_equal(5)
	assert_int(r.combo).is_equal(0)

func test_helmet_and_rabbit() -> void:
	var r := Rules.new()
	r.start()
	r.running = true
	r.spawn(0,2)
	r.ages[0] = 0.3
	assert_bool(r.hit(0)).is_true()
	assert_int(r.hits).is_equal(0)
	assert_bool(r.hit(0)).is_true()
	assert_int(r.hits).is_equal(1)
	r.spawn(1,3)
	r.ages[1] = 0.3
	assert_bool(r.hit(1)).is_false()
	assert_int(r.mistakes).is_equal(1)
	assert_int(r.score).is_equal(0)

func test_three_waves_and_pause() -> void:
	var r := Rules.new()
	r.start()
	r.step(4)
	assert_float(r.remaining).is_equal(18.0)
	for wave in range(1,4):
		assert_int(r.wave).is_equal(wave)
		r.running = true
		r.wave_hits = r.quota
		r.step(18)
		if wave < 3:
			assert_bool(r.intermission).is_true()
			r.next_wave()
	assert_bool(r.won).is_true()
	assert_bool(r.ended).is_true()
	r.start()
	assert_int(r.score).is_equal(0)
	assert_bool(r.ended).is_false()

func test_miss_and_early_touch() -> void:
	var r := Rules.new()
	r.start()
	r.running = true
	r.spawn(0,0)
	assert_bool(r.hit(0)).is_false()
	r.combo = 7
	r.step(2)
	assert_int(r.combo).is_equal(0)
	r.step(20)
	assert_bool(r.won).is_false()
	assert_bool(r.ended).is_true()

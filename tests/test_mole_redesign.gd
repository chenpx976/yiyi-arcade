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
	assert_int(r.combo).is_equal(5)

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

func test_rise_grace_preserves_combo() -> void:
	var r := Rules.new()
	r.start()
	r.running = true
	r.combo = 6
	r.spawn(0, 0)
	assert_bool(r.hit(0)).is_false()
	assert_int(r.combo).is_equal(6)
	r.ages[0] = 0.2
	assert_bool(r.hit(0)).is_true()
	assert_bool(r.hit(0)).is_false()
	assert_int(r.combo).is_equal(7)
	r.spawn_clock = 100
	r.step(0.3)
	assert_bool(r.hit(0)).is_false()
	assert_int(r.combo).is_equal(0)

func test_all_waves_offer_enough_targets() -> void:
	for seed_value in range(30):
		var r := Rules.new()
		r.rng.seed = seed_value
		r.start()
		for stage in range(3):
			r.running = true
			while r.running:
				r.step(0.05)
				for i in range(9):
					if r.active[i] > 0 and r.ages[i] >= 0.25 and r.kinds[i] != 3:
						r.hit(i)
			assert_int(r.wave_hits).is_greater_equal(r.quota)
			if stage < 2: r.next_wave()
		assert_bool(r.won).is_true()
		assert_int(r.mistakes).is_equal(0)

func test_restore_freezes_and_preserves_targets() -> void:
	var r := Rules.new()
	r.start()
	r.running = true
	r.spawn(2, 2)
	r.ages[2] = 0.3
	r.hit(2)
	var state := r.snapshot()
	assert_bool(Rules.valid_snapshot(state)).is_true()
	var restored := Rules.new()
	restored.restore(state)
	restored.step(4)
	assert_float(restored.remaining).is_equal(r.remaining)
	assert_int(restored.armor[2]).is_equal(1)
	restored.running = true
	assert_bool(restored.hit(2)).is_true()
	state.wave = 99
	assert_bool(Rules.valid_snapshot(state)).is_false()

func test_growth_and_corruption_recovery() -> void:
	var previous := ArcadeProgress.storage_path
	ArcadeProgress.storage_path = "/tmp/test_mole_polish_store.cfg"
	var Store = load("res://scripts/rules/mole_progress_store.gd")
	var store = Store.new()
	for suffix in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(store.path + suffix)
	store = Store.new()
	var r := Rules.new()
	r.start()
	r.wave_hits = r.quota + 3
	assert_int(r.wave_stars()).is_equal(3)
	store.record(r)
	store.data.session = r.snapshot()
	store.save()
	store.save()
	var bad := FileAccess.open(store.path, FileAccess.WRITE)
	bad.store_string("broken")
	bad.close()
	var recovered = Store.new()
	assert_int(recovered.data.stars[0]).is_equal(3)
	assert_bool(Rules.valid_snapshot(recovered.data.session)).is_true()
	r.mistakes = 1
	assert_int(r.wave_stars()).is_equal(1)
	store.record(r)
	assert_int(store.data.stars[0]).is_equal(3)
	for suffix in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(store.path + suffix)
	ArcadeProgress.storage_path = previous

func test_difficulty_changes_pace_and_survives_all_waves_and_restore() -> void:
	var normal := Rules.new()
	normal.start(1)
	for level in range(3):
		var r := Rules.new()
		r.start(level)
		assert_int(r.quota).is_equal(10 + Rules.DIFFICULTIES[level].quota)
		if level == 0:
			assert_float(r.interval).is_greater(normal.interval)
			assert_float(r.lifetime).is_greater(normal.lifetime)
		if level == 2:
			assert_float(r.interval).is_less(normal.interval)
			assert_float(r.lifetime).is_less(normal.lifetime)
		for stage in range(1, 4):
			assert_int(r.difficulty).is_equal(level)
			var saved := r.snapshot()
			assert_bool(Rules.valid_snapshot(saved)).is_true()
			var restored := Rules.new()
			restored.restore(saved)
			assert_int(restored.difficulty).is_equal(level)
			assert_float(restored.interval).is_equal(r.interval)
			r.intermission = true
			if stage < 3: r.next_wave()
	var legacy := normal.snapshot()
	legacy.erase("difficulty")
	assert_bool(Rules.valid_snapshot(legacy)).is_true()
	var restored := Rules.new()
	restored.restore(legacy)
	assert_int(restored.difficulty).is_equal(1)

func test_memory_default_is_easy_without_overriding_saved_choice() -> void:
	var store := MemoryCampaignStore.new("user://test_immersive_memory_default.cfg")
	store.config.clear()
	assert_int(store.preview_difficulty()).is_equal(0)
	store.set_preview_difficulty(2)
	var reloaded := MemoryCampaignStore.new(store.path)
	assert_int(reloaded.preview_difficulty()).is_equal(2)
	for suffix in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(store.path + suffix)

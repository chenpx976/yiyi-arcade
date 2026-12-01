extends GdUnitTestSuite
const Rules = preload("res://scripts/rules/classic_breakout_rules.gd")
const Store = preload("res://scripts/core/breakout_campaign_store.gd")

func test_teaching_sequence_and_recovery() -> void:
	var r := Rules.new()
	r.start(1)
	assert_bool(r.kinds.has(2) or r.kinds.has(3) or r.kinds.has(4)).is_false()
	r.start(2)
	assert_bool(r.kinds.has(2)).is_true()
	assert_bool(r.kinds.has(3)).is_false()
	r.start(3)
	assert_bool(r.kinds.has(3)).is_true()
	r.lives = 2
	r.launch()
	assert_float(r.slow_time).is_equal(5.0)

func test_cleanup_is_optional_once_and_points_at_live_brick() -> void:
	var r := Rules.new()
	r.start()
	r.bricks.assign([Rect2(100, 100, 40, 23)])
	r.hp.assign([1]); r.kinds.assign([1]); r.colors.assign([0])
	r.launch()
	r.quiet_time = 7.9
	assert_bool(r.recall()).is_false()
	r.quiet_time = 8
	assert_bool(r.recall()).is_true()
	assert_int(r.lives).is_equal(3)
	r.aim(300)
	assert_vector(r.launch_direction()).is_equal_approx((Vector2(120, 111.5) - r.ball).normalized(), Vector2(0.001, 0.001))
	r.launch()
	assert_bool(r.recall()).is_false()

func test_snapshot_roundtrip_and_invalid_snapshot_is_atomic() -> void:
	var r := Rules.new()
	r.start(5); r._hit(0); r.apply_power(1); r.launch(); r.step(0.05)
	var data := r.snapshot()
	var restored := Rules.new()
	assert_bool(restored.restore(data)).is_true()
	assert_dict(restored.snapshot()).is_equal(data)
	for key in ["health", "ball", "velocity", "lives", "drops"]:
		var invalid := data.duplicate(true)
		invalid[key] = "invalid"
		assert_bool(restored.restore(invalid)).is_false()
		assert_dict(restored.snapshot()).is_equal(data)
	var invalid := data.duplicate(true)
	invalid.ball = Vector2(NAN, 0)
	assert_bool(restored.restore(invalid)).is_false()

func test_backup_recovers_semantic_corruption_and_keeps_best() -> void:
	var old_path := ArcadeProgress.storage_path
	ArcadeProgress.storage_path = "/tmp/breakout_polish_store_test.cfg"
	var store := Store.new()
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path + suffix))
	store = Store.new()
	var r := Rules.new()
	r.start(2)
	store.save_round(r.snapshot())
	assert_int(store.last_error).is_equal(OK)
	store.save_round(r.snapshot())
	assert_int(store.last_error).is_equal(OK)
	var corrupt := ConfigFile.new()
	corrupt.set_value("journey", "round", {"version": 1, "level": 999})
	corrupt.save(store.path)
	var recovered := Store.new()
	assert_int(recovered.saved_round().level).is_equal(2)
	recovered.record(2, 3, 400)
	recovered.record(2, 1, 200)
	var reread := Store.new()
	assert_int(reread.stars(2)).is_equal(3)
	assert_int(reread.best(2)).is_equal(400)
	assert_dict(reread.saved_round()).is_empty()
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path + suffix))
	ArcadeProgress.storage_path = old_path

func test_collisions_at_30_60_120_fps() -> void:
	for fps in [30, 60, 120]:
		var r := Rules.new()
		r.start(8)
		r.bricks.assign([Rect2(170, 150, 60, 23)])
		r.kinds.assign([2]); r.hp.assign([2]); r.colors.assign([0])
		r.ball = Vector2(200, 190); r.velocity = Vector2(0, -350); r.flying = true
		for i in range(fps / 10): r.step(1.0 / fps)
		assert_int(r.hp[0]).is_equal(1)
		assert_float(r.velocity.y).is_greater(0)

func test_all_eight_layouts_can_clear_with_paddle_control() -> void:
	for level in range(1, 9):
		var r := Rules.new()
		r.start(level)
		for frame in range(72000):
			r.aim(r.ball.x + sin(frame * 0.009) * 30)
			if r.can_recall(): r.recall()
			if not r.flying: r.launch()
			r.step(1.0 / 120)
			if r.ended: break
		assert_bool(r.won).override_failure_message("Layout %d failed to clear; %d remain" % [level, r.remaining()]).is_true()

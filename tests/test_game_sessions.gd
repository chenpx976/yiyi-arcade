class_name TestGameSessions
extends GdUnitTestSuite

const Entry = preload("res://scripts/ui/game_entry.gd")
const IDS := ["memory", "watermelon", "uno", "gomoku", "ludo", "2048", "reversi", "tap_match", "snake", "jigsaw", "dice", "tetris", "bubble", "mole", "breakout", "sokoban", "link", "spot", "mines"]
var app: Control
var viewport: SubViewport
var previous_path: String
var previous_chess_path: String
var previous_spot_path: String

func before_test() -> void:
	previous_path = ArcadeProgress.storage_path
	previous_chess_path = ChessGame.settings_path
	previous_spot_path = SpotArcadeGame.save_path
	ChessGame.settings_path = "user://test_game_sessions_chess.cfg"
	SpotArcadeGame.save_path = "user://test_game_sessions_spot.cfg"
	ArcadeProgress.storage_path = "user://test_game_sessions.cfg"
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("test_game_sessions"): DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + file))
	viewport = SubViewport.new()
	viewport.size = Vector2i(320, 568)
	add_child(viewport)
	app = preload("res://scenes/main.tscn").instantiate()
	app.store.file_path = "user://test_game_sessions_library.cfg"
	viewport.add_child(app)
	await settle()

func after_test() -> void:
	get_tree().paused = false
	viewport.queue_free()
	await get_tree().process_frame
	ArcadeProgress.storage_path = previous_path
	ChessGame.settings_path = previous_chess_path
	SpotArcadeGame.save_path = previous_spot_path

func settle() -> void:
	for frame in range(3): await get_tree().process_frame

func launch(id: String) -> Control:
	app.enter_game(id)
	return app.screen.game

func start(game: Control) -> void:
	app.screen.find_child("StartGame", true, false).pressed.emit()

func test_all_nineteen_fresh_launch_cancel_and_started_resume() -> void:
	for id in IDS:
		var game := launch(id)
		assert_bool(Entry.has_saved_round(game, id)).override_failure_message("fresh " + id).is_false()
		app.screen.find_child("PreparationBack", true, false).pressed.emit()
		await settle()
		game = launch(id)
		assert_bool(Entry.has_saved_round(game, id)).override_failure_message("cancel " + id).is_false()
		start(game)
		await settle()
		if id == "memory":
			# Native memory checkpoints only stable, fully-dealt state.
			game.locked = false
		GameSessions.save(game)
		app.show_home()
		await settle()
		game = launch(id)
		assert_bool(Entry.has_saved_round(game, id)).override_failure_message("resume " + id).is_true()
		assert_bool(game.can_process()).is_false()
		app.show_home()
		await settle()

func test_progressed_adapters_preserve_rules_options_and_pending_actions() -> void:
	for id in GameSessions.RULE_FIELDS:
		var game := launch(id)
		start(game)
		await settle()
		get_tree().paused = true
		match id:
			"gomoku": game.rules.play(112)
			"reversi": game.rules.play(game.rules.legal_moves(game.rules.turn)[0])
			"2048":
				game.rules.move(Vector2i.LEFT)
				game.pending_moves.assign([Vector2i.DOWN])
			"snake":
				game.rules.step()
				game.rules.steer(Vector2i.DOWN)
			"ludo":
				game.rules.planes[0][0] = 12
				game.rules.die = 4
			"jigsaw": game.rules.drop(game.rules.order[0], 0)
			"tap_match":
				for index in range(game.rules.tiles.size()):
					if game.rules.available(index):
						game.rules.select(index)
						break
			"uno": game.rules.draw_turn()
		var expected := GameSessions.capture(game, id)
		GameSessions.save(game)
		app.show_home()
		await settle()
		game = launch(id)
		assert_bool(game.get_meta("session_restored", false)).override_failure_message(id).is_true()
		var actual := GameSessions.capture(game, id)
		assert_str(var_to_str(actual.rules)).override_failure_message(id + " rules").is_equal(var_to_str(expected.rules))
		assert_str(var_to_str(actual.game)).override_failure_message(id + " options").is_equal(var_to_str(expected.game))
		assert_int(actual.rng).is_equal(expected.rng)
		app.show_home()
		await settle()

func test_invalid_permutations_indices_and_completed_records_are_rejected() -> void:
	for id in ["jigsaw", "snake", "uno", "gomoku"]:
		var game := launch(id)
		start(game)
		var record := GameSessions.capture(game, id)
		match id:
			"jigsaw": record.rules.order[0] = record.rules.order[1]
			"snake": record.rules.body[0] = Vector2i(-1, 3)
			"uno": record.rules.drawn_index = 10000
			"gomoku": record.rules.history.append(10000)
		assert_bool(GameSessions.valid(record, game, id)).is_false()
		record = GameSessions.capture(game, id)
		record.state = "completed"
		assert_bool(GameSessions.valid(record, game, id)).is_false()
		app.show_home()
		await settle()

func test_corrupt_primary_recovers_backup_and_cancel_preserves_bytes() -> void:
	var game := launch("jigsaw")
	start(game)
	GameSessions.save(game)
	GameSessions.save(game)
	app.show_home()
	await settle()
	var file := FileAccess.open(GameSessions.path("jigsaw"), FileAccess.WRITE)
	file.store_string("broken checkpoint")
	file.close()
	game = launch("jigsaw")
	assert_bool(game.get_meta("session_restored", false)).is_true()
	var backup := FileAccess.get_file_as_bytes(GameSessions.path("jigsaw") + ".bak")
	app.screen.find_child("PreparationBack", true, false).pressed.emit()
	await settle()
	assert_array(FileAccess.get_file_as_bytes(GameSessions.path("jigsaw") + ".bak")).is_equal(backup)

func test_menu_back_is_inside_card_and_closing_parent_preserves_child_pause() -> void:
	var game := launch("snake")
	start(game)
	var outer := GameMenu.open(game, "Pause", "", Callable(), Callable())
	await settle()
	var dismiss: Control = outer.get_node("DismissMenu")
	assert_bool(outer.content.get_global_rect().encloses(dismiss.get_global_rect())).is_true()
	var nested := GameMenu.open(game, "Details", "Details", Callable(), Callable())
	outer.close()
	assert_bool(get_tree().paused).is_true()
	nested.close()
	assert_bool(get_tree().paused).is_false()

func test_ludo_pending_skip_roll_and_express_identity_resume() -> void:
	var game: LudoGame = launch("ludo")
	start(game)
	game.express = true
	game.new_round()
	game.rules.die = 2
	game._skip()
	game._process(0.3)
	GameSessions.save(game)
	app.show_home()
	await settle()
	game = launch("ludo")
	assert_str(game.game_id).is_equal("ludo_express")
	assert_float(game.skip_wait).is_equal_approx(0.5, 0.001)
	assert_bool(game.busy).is_true()
	game._process(0.51)
	assert_int(game.rules.turn).is_equal(1)
	assert_int(game.rules.die).is_equal(0)
	assert_bool(game.busy).is_false()

func test_physics_restores_actual_pose_and_velocity_without_result_correction() -> void:
	for id in ["watermelon", "dice"]:
		var game := launch(id)
		start(game)
		await settle()
		get_tree().paused = true
		if id == "watermelon":
			var fruit: FruitBody = game.board.spawn(3, Vector2(145, 220))
			fruit.linear_velocity = Vector2(25, 37)
			fruit.angular_velocity = 0.75
		else:
			game.board.physics.bodies[0].transform = Transform3D(Basis.from_euler(Vector3(0.2, 0.4, 0.7)), Vector3(0.5, 2, 0.2))
			game.board.physics.bodies[0].linear_velocity = Vector3(1, 2, 3)
			game.board.physics.bodies[0].angular_velocity = Vector3(3, 2, 1)
			game.board.physics.bodies[0].freeze = false
			game.rolling = true
			game.board.physics.rolling = true
		var expected := GameSessions.capture(game, id)
		GameSessions.save(game)
		app.show_home()
		await settle()
		game = launch(id)
		assert_bool(game.get_meta("session_restored", false)).is_true()
		get_tree().paused = false
		await get_tree().create_timer(0.25).timeout
		var actual := GameSessions.capture(game, id)
		assert_str(var_to_str(actual.bodies)).override_failure_message(id).is_equal(var_to_str(expected.bodies))
		if id == "dice":
			assert_bool(game.rolling).is_true()
			assert_bool(game.has_result).is_false()
		app.show_home()
		await settle()

func test_native_bubble_in_flight_snapshot_continues_same_shot() -> void:
	var game: BubbleArcadeGame = launch("bubble")
	start(game)
	game.rules.shoot(Vector2(100, 100))
	game.phase = "flight"
	GameSessions.save(game)
	var ball: Vector2 = game.rules.ball
	var path: PackedVector2Array = game.rules.shot_path
	app.show_home()
	await settle()
	game = launch("bubble")
	assert_bool(game.rules.flying).is_true()
	assert_str(game.phase).is_equal("flight")
	assert_vector(game.rules.ball).is_equal(ball)
	assert_array(game.rules.shot_path).is_equal(path)

func saved_files() -> Dictionary:
	var files := {}
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("test_game_sessions"):
			files[file] = FileAccess.get_file_as_bytes("user://" + file)
	return files

func test_preparation_is_read_only_and_frozen_for_every_game() -> void:
	for id in IDS:
		var before := saved_files()
		var game := launch(id)
		await settle()
		assert_bool(app.screen is GamePreparation).is_true()
		assert_bool(game.is_visible_in_tree()).is_false()
		assert_bool(game.can_process()).is_false()
		var initial := staged_state(game, id)
		await get_tree().create_timer(0.2).timeout
		assert_str(staged_state(game, id)).override_failure_message(id + " progressed before Start").is_equal(initial)
		assert_bool(get_tree().paused).is_false()
		app.screen._back()
		await settle()
		assert_dict(saved_files()).override_failure_message(id + " wrote on preparation/cancel").is_equal(before)

func test_saved_round_survives_new_game_setup_cancel() -> void:
	for id in IDS:
		var game := launch(id)
		start(game)
		await settle()
		if id == "memory": game.locked = false
		GameSessions.save(game)
		app.show_home()
		await settle()
		var before := saved_files()
		game = launch(id)
		assert_bool(app.screen.has_saved).override_failure_message(id).is_true()
		var stable := staged_state(game, id)
		await get_tree().create_timer(0.2).timeout
		assert_str(staged_state(game, id)).override_failure_message(id + " progressed before Continue").is_equal(stable)
		app.screen.configure.pressed.emit()
		assert_bool(app.screen.options.visible).is_true()
		await get_tree().create_timer(0.1).timeout
		app.screen._back()
		await settle()
		assert_dict(saved_files()).override_failure_message(id + " replaced save while configuring").is_equal(before)

func test_completed_native_rounds_still_prepare_without_result_or_save() -> void:
	for id in ["bubble", "sokoban", "spot"]:
		var game := launch(id)
		start(game)
		await settle()
		match id:
			"bubble":
				game.rules.cells.fill(0)
				game.rules.ended = true
				game.rules.won = true
				game.journey.snapshot(game.rules)
			"sokoban":
				game.rules.move(Vector2i.RIGHT)
				game.route = "1"
				game._save()
			"spot":
				for index in ClassicSpotRules.CHAPTERS[0]: game.rules.select(index)
				game._save_progress()
		app.show_home()
		await settle()
		var before := saved_files()
		game = launch(id)
		await settle()
		assert_bool(app.screen is GamePreparation).is_true()
		assert_bool(game.round_over).override_failure_message(id + " fixture not terminal").is_true()
		assert_bool(app.screen.has_saved).override_failure_message(id + " offers terminal Continue").is_false()
		assert_bool(get_tree().paused).override_failure_message(id + " paused preparation").is_false()
		assert_object(game.find_child("GameMenu", true, false)).is_null()
		app.screen._back()
		await settle()
		assert_dict(saved_files()).override_failure_message(id + " changed completed save").is_equal(before)

func staged_state(game: Control, id: String) -> String:
	if game is MemoryGame:
		var cards := []
		for card in game.cards: cards.append([card.scale, card.rotation, card.modulate])
		return var_to_str([game.elapsed, game.moves, game.preview_done, game.locked, game.opened, cards, game.audio.playing])
	var state := {"session": GameSessions.capture(game, id)}
	for property in game.get_property_list():
		if property.type in [TYPE_BOOL, TYPE_INT, TYPE_FLOAT]: state[property.name] = game.get(property.name)
		if property.name == "rules":
			var rules: Object = game.get(property.name)
			var values := {}
			for field in rules.get_property_list():
				if field.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and field.type != TYPE_OBJECT:
					values[field.name] = rules.get(field.name)
			state.rules = values
	return var_to_str(state)

func write_record(id: String, record: Dictionary) -> void:
	var config := ConfigFile.new()
	var payload := var_to_str(record)
	config.set_value("session", "payload", payload)
	config.set_value("session", "checksum", payload.sha256_text())
	assert_int(config.save(GameSessions.path(id))).is_equal(OK)

func test_invalid_chess_characters_fall_back_before_loading_portraits() -> void:
	var game: ChessGame = launch("gomoku")
	start(game)
	game.character_ids.assign([-1, MonsterCatalog.NAMES.size() - 1])
	GameSessions.save(game)
	GameSessions.save(game)
	var valid := GameSessions.capture(game, "gomoku")
	assert_bool(GameSessions.valid(valid, game, "gomoku")).is_true()
	app.show_home()
	await settle()
	for invalid in [-2, MonsterCatalog.NAMES.size(), "0"]:
		var malformed := valid.duplicate(true)
		malformed.game.character_ids = [invalid, -1]
		write_record("gomoku", malformed)
		game = launch("gomoku")
		assert_bool(game.get_meta("session_restored", false)).is_true()
		assert_array(game.character_ids).is_equal([-1, MonsterCatalog.NAMES.size() - 1])
		assert_bool(game.board.character_textures[0] == null).is_true()
		assert_bool(game.board.character_textures[1] is AtlasTexture).is_true()
		app.show_home()
		await settle()

func test_invalid_reversi_undo_history_recovers_usable_backup() -> void:
	var game: ChessGame = launch("reversi")
	start(game)
	var opening: Array = game.rules.cells.duplicate()
	game.rules.play(game.rules.legal_moves(1)[0])
	GameSessions.save(game)
	GameSessions.save(game)
	var valid := GameSessions.capture(game, "reversi")
	assert_bool(GameSessions.valid(valid, game, "reversi")).is_true()
	var upper_bound := valid.duplicate(true)
	upper_bound.rules.history[0].last_move = 63
	assert_bool(GameSessions.valid(upper_bound, game, "reversi")).is_true()
	app.show_home()
	await settle()
	for invalid in [null, -2, 64, "0"]:
		var malformed := valid.duplicate(true)
		if invalid == null: malformed.rules.history[0].erase("last_move")
		else: malformed.rules.history[0].last_move = invalid
		write_record("reversi", malformed)
		game = launch("reversi")
		assert_bool(game.get_meta("session_restored", false)).is_true()
		assert_int(game.rules.history[0].last_move).is_equal(-1)
		game.rules.undo()
		assert_array(game.rules.cells).is_equal(opening)
		assert_int(game.rules.last_move).is_equal(-1)
		app.show_home()
		await settle()

func test_invalid_dice_array_elements_recover_without_partial_assignment() -> void:
	var game: DiceGame = launch("dice")
	start(game)
	game._set_count(3)
	game.values.assign([1, 3, 6])
	game.history.assign(["1+3+6=10"])
	GameSessions.save(game)
	GameSessions.save(game)
	var valid := GameSessions.capture(game, "dice")
	app.show_home()
	await settle()
	for field in ["values", "history"]:
		var malformed := valid.duplicate(true)
		malformed.game[field] = ["six"] if field == "values" else [10]
		write_record("dice", malformed)
		game = launch("dice")
		assert_bool(game.get_meta("session_restored", false)).is_true()
		assert_array(game.values).is_equal([1, 3, 6])
		assert_array(game.history).is_equal(["1+3+6=10"])
		assert_int(game.board.physics.bodies.size()).is_equal(3)
		app.show_home()
		await settle()

func test_recovered_backup_survives_first_save_and_next_primary_corruption() -> void:
	for id in ["reversi", "dice"]:
		var game := launch(id)
		start(game)
		if id == "reversi":
			game.ai_enabled = false
			game.rules.play(game.rules.legal_moves(1)[0])
		else:
			game._set_count(3)
			game.values.assign([1, 3, 6])
		GameSessions.save(game)
		GameSessions.save(game)
		var valid := GameSessions.capture(game, id)
		app.show_home()
		await settle()
		var backup := FileAccess.get_file_as_bytes(GameSessions.path(id) + ".bak")
		var malformed := valid.duplicate(true)
		malformed.game.erase("ai_enabled" if id == "reversi" else "count")
		write_record(id, malformed)
		game = launch(id)
		assert_bool(game.get_meta("session_restored", false)).is_true()
		assert_str(game.get_meta("session_primary_checksum", "")).is_empty()
		app.screen.primary.pressed.emit()
		GameSessions.save(game)
		assert_array(FileAccess.get_file_as_bytes(GameSessions.path(id) + ".bak")).is_equal(backup)
		var file := FileAccess.open(GameSessions.path(id), FileAccess.WRITE)
		file.store_string("corrupted after one recovery checkpoint")
		file.close()
		game.set_meta("session_started", false)
		app.show_home()
		await settle()
		game = launch(id)
		assert_bool(game.get_meta("session_restored", false)).is_true()
		if id == "reversi": assert_array(game.rules.cells).is_equal(valid.rules.cells)
		else: assert_array(game.values).is_equal(valid.game.values)
		app.screen.primary.pressed.emit()
		GameSessions.save(game)
		var restored_primary := FileAccess.get_file_as_bytes(GameSessions.path(id))
		if id == "reversi": game.rules.play(game.rules.legal_moves(game.rules.turn)[0])
		else: game.values.assign([6, 6, 6])
		GameSessions.save(game)
		assert_array(FileAccess.get_file_as_bytes(GameSessions.path(id) + ".bak")).is_equal(restored_primary)
		app.show_home()
		await settle()

func test_completed_checkpoint_remains_backup_when_starting_next_round() -> void:
	var game: ChessGame = launch("gomoku")
	start(game)
	game.ai_enabled = false
	game.rules.play(112)
	GameSessions.save(game)
	GameSessions.save(game)
	game.rules.winner = 1
	GameSessions.save(game)
	var completed := FileAccess.get_file_as_bytes(GameSessions.path("gomoku"))
	game.set_meta("session_started", false)
	app.show_home()
	await settle()
	game = launch("gomoku")
	assert_bool(app.screen.has_saved).is_false()
	assert_str(game.get_meta("session_primary_checksum", "")).is_not_empty()
	start(game)
	GameSessions.save(game)
	assert_array(FileAccess.get_file_as_bytes(GameSessions.path("gomoku") + ".bak")).is_equal(completed)
	var file := FileAccess.open(GameSessions.path("gomoku"), FileAccess.WRITE)
	file.store_string("corrupt new round")
	file.close()
	game.set_meta("session_started", false)
	app.show_home()
	await settle()
	game = launch("gomoku")
	assert_bool(app.screen.has_saved).is_false()
	assert_array(game.rules.history).is_empty()

func test_wrong_completed_envelope_does_not_hide_healthy_backup() -> void:
	var game: ChessGame = launch("gomoku")
	start(game)
	game.ai_enabled = false
	game.rules.play(112)
	GameSessions.save(game)
	GameSessions.save(game)
	var valid := GameSessions.capture(game, "gomoku")
	app.show_home()
	await settle()
	for field in ["version", "id"]:
		var malformed := valid.duplicate(true)
		malformed.state = "completed"
		malformed[field] = 999 if field == "version" else "reversi"
		write_record("gomoku", malformed)
		game = launch("gomoku")
		assert_bool(app.screen.has_saved).is_true()
		assert_array(game.rules.history).is_equal([112])
		app.show_home()
		await settle()

func test_failed_checkpoint_rename_preserves_primary_provenance() -> void:
	var game: ChessGame = launch("gomoku")
	start(game)
	game.ai_enabled = false
	GameSessions.save(game)
	var marker: String = game.get_meta("session_primary_checksum", "")
	var path := GameSessions.path("gomoku")
	assert_int(DirAccess.rename_absolute(path, path + ".saved")).is_equal(OK)
	assert_int(DirAccess.make_dir_absolute(path)).is_equal(OK)
	game.rules.play(112)
	GameSessions.save(game)
	assert_str(game.get_meta("session_primary_checksum", "")).is_equal(marker)
	assert_bool(FileAccess.file_exists(path + ".tmp")).is_true()
	assert_int(DirAccess.remove_absolute(path)).is_equal(OK)
	assert_int(DirAccess.rename_absolute(path + ".saved", path)).is_equal(OK)

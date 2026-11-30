class_name TestNewGames
extends GdUnitTestSuite

func before() -> void:
	ArcadeProgress.storage_path = "user://test_new_games.cfg"

func after() -> void:
	get_tree().paused = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArcadeProgress.storage_path))
	ArcadeProgress.storage_path = "user://arcade_progress.cfg"

func test_gomoku_four_directions_and_no_row_wrap() -> void:
	for direction in [1, 15, 16, 14]:
		var rules := GomokuRules.new()
		rules.start()
		var origin := 30 if direction != 14 else 40
		for i in range(4):
			rules.cells[origin + i * direction] = 1
		assert_bool(rules.play(origin + 4 * direction)).is_true()
		assert_int(rules.winner).is_equal(1)
		assert_int(rules.winning_line.size()).is_equal(5)
	var rules := GomokuRules.new()
	rules.start()
	for i in [13, 14, 15, 16]:
		rules.cells[i] = 1
	rules.play(17)
	assert_int(rules.winner).is_equal(-1)

func test_gomoku_ai_wins_blocks_and_undo_restores_turn() -> void:
	var rules := GomokuRules.new()
	rules.start()
	for index in [108, 109, 110, 111]:
		rules.cells[index] = 1
		rules.history.append(index)
	rules.turn = 2
	assert_bool(rules.best_move() in [107, 112]).is_true()
	rules.turn = 1
	var pick := rules.best_move()
	rules.play(pick)
	assert_int(rules.winner).is_equal(1)
	rules.undo()
	assert_int(rules.winner).is_equal(-1)
	assert_int(rules.turn).is_equal(1)
	assert_int(rules.cells[pick]).is_equal(0)

func test_reversi_opening_captures_undo_and_terminal_score() -> void:
	var rules := ReversiRules.new()
	rules.start()
	assert_array(rules.legal_moves(1)).is_equal([19, 26, 37, 44])
	assert_bool(rules.play(0)).is_false()
	assert_bool(rules.play(19)).is_true()
	assert_int(rules.count(1)).is_equal(4)
	assert_int(rules.count(2)).is_equal(1)
	rules.undo()
	assert_int(rules.count(1)).is_equal(2)
	assert_int(rules.turn).is_equal(1)
	rules.cells.fill(1)
	rules.cells[0] = 0
	rules.cells[1] = 2
	rules.play(0)
	assert_int(rules.winner).is_equal(1)
	assert_int(rules.count(1)).is_equal(64)

func test_reversi_complete_games_only_make_legal_moves() -> void:
	for _game in range(4):
		var rules := ReversiRules.new()
		rules.start()
		var moves := 0
		while rules.winner == -1 and moves < 64:
			var legal := rules.legal_moves(rules.turn)
			assert_bool(legal.is_empty()).is_false()
			if legal.is_empty():
				break
			rules.play(legal.pick_random())
			moves += 1
		assert_int(rules.winner).is_not_equal(-1)
		assert_int(rules.count(1) + rules.count(2)).is_less_equal(64)

func test_2048_merge_once_and_undo_replays_same_random_spawn() -> void:
	var rules := Merge2048Rules.new()
	rules.start()
	rules.cells = [2, 2, 2, 2, 4, 4, 8, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	assert_bool(rules.move(Vector2i.LEFT)).is_true()
	assert_int(rules.cells[0]).is_equal(4)
	assert_int(rules.cells[1]).is_equal(4)
	assert_int(rules.cells[4]).is_equal(8)
	assert_int(rules.cells[5]).is_equal(8)
	assert_int(rules.score).is_equal(16)
	var first := rules.cells.duplicate()
	rules.undo()
	assert_int(rules.score).is_equal(0)
	rules.move(Vector2i.LEFT)
	assert_array(rules.cells).is_equal(first)

func test_2048_invalid_moves_do_not_spawn_and_full_board_can_merge() -> void:
	var rules := Merge2048Rules.new()
	rules.start()
	rules.cells = [2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	assert_bool(rules.move(Vector2i.LEFT)).is_false()
	assert_int(rules.cells.count(0)).is_equal(15)
	rules.cells = [2, 4, 2, 4, 4, 2, 4, 2, 2, 4, 2, 4, 4, 2, 4, 2]
	assert_bool(rules.has_moves()).is_false()
	rules.cells[0] = 4
	assert_bool(rules.has_moves()).is_true()

func test_snake_turn_queue_growth_and_tail_vacancy() -> void:
	var rules := SnakeRules.new()
	rules.start()
	assert_bool(rules.steer(Vector2i.LEFT)).is_false()
	assert_bool(rules.steer(Vector2i.UP)).is_true()
	assert_bool(rules.steer(Vector2i.LEFT)).is_true()
	assert_bool(rules.steer(Vector2i.DOWN)).is_false()
	rules.food = Vector2i(8, 8)
	assert_bool(rules.step()).is_true()
	assert_int(rules.body.size()).is_equal(4)
	assert_int(rules.score).is_equal(10)
	rules.step()
	assert_vector(rules.direction).is_equal(Vector2i.LEFT)
	rules.body = [Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 2), Vector2i(2, 1)]
	rules.direction = Vector2i.RIGHT
	rules.food = Vector2i(10, 10)
	rules.step()
	assert_bool(rules.ended).is_false()
	assert_vector(rules.body[0]).is_equal(Vector2i(2, 1))

func test_snake_walls_and_food_never_on_body() -> void:
	var rules := SnakeRules.new()
	rules.start()
	for _i in range(100):
		rules.spawn_food()
		assert_bool(rules.food in rules.body).is_false()
	rules.body = [Vector2i(17, 1), Vector2i(16, 1)]
	rules.step()
	assert_bool(rules.ended).is_true()

func test_tap_match_generated_layers_have_a_valid_solution() -> void:
	for level in [1, 2]:
		for _attempt in range(8):
			var rules := TapMatchRules.new()
			rules.start(level)
			assert_int(rules.tiles.size()).is_equal(30 if level == 1 else 54)
			var solution := rules.solution.duplicate()
			for index in solution:
				assert_bool(rules.available(index)).is_true()
				assert_bool(rules.select(index)).is_true()
			assert_bool(rules.won).is_true()
			assert_int(rules.tray.size()).is_equal(0)

func test_tap_match_shuffle_preserves_counts_and_resolves_tray() -> void:
	var rules := TapMatchRules.new()
	rules.start(2)
	var first := rules.solution[0]
	rules.select(first)
	var before := rules.tiles.size()
	assert_bool(rules.undo()).is_true()
	assert_bool(rules.tiles[first].removed).is_false()
	assert_int(rules.undos).is_equal(2)
	rules.select(first)
	assert_bool(rules.shuffle_remaining()).is_true()
	assert_int(rules.tiles.size()).is_equal(before)
	for index in rules.solution.duplicate():
		assert_bool(rules.select(index)).is_true()
	assert_bool(rules.won).is_true()

func test_jigsaw_swap_preserves_tiles_locks_matches_and_completes() -> void:
	var rules := JigsawRules.new()
	for n in [3, 4, 5]:
		rules.start(n)
		assert_int(rules.placed.size()).is_equal(0)
		assert_bool(rules.drop(-1, 0)).is_false()
		var first := rules.order[0]
		assert_bool(rules.drop(first, 0)).is_false()
		assert_bool(rules.drop(first, first)).is_true()
		assert_bool(first in rules.placed).is_true()
		assert_bool(rules.drop(first, 0)).is_false()
		for piece in rules.remaining():
			if piece not in rules.placed: rules.drop(piece, piece)
		assert_bool(rules.complete()).is_true()
		for i in range(n * n): assert_int(rules.order[i]).is_equal(i)

func test_ludo_takeoff_bonus_capture_home_and_bounce() -> void:
	var rules := LudoRules.new()
	rules.start()
	rules.roll(5)
	assert_array(rules.legal_pieces()).is_empty()
	rules.pass_turn()
	assert_int(rules.turn).is_equal(1)
	rules.roll(6)
	rules.play(0)
	assert_int(rules.planes[1][0]).is_equal(0)
	assert_int(rules.turn).is_equal(1)
	rules.planes[1][0] = 1
	rules.planes[2][0] = 41 # absolute 15, yellow moves from 14 to 15.
	rules.roll(1)
	rules.play(0)
	assert_int(rules.planes[2][0]).is_equal(-1)
	rules.turn = 0
	rules.planes[0][0] = 56
	rules.roll(3)
	rules.play(0)
	assert_int(rules.planes[0][0]).is_equal(55)
	rules.turn = 0
	rules.planes[0] = [57, 57, 57, 56]
	rules.roll(1)
	rules.play(3)
	assert_int(rules.winner).is_equal(0)

func test_ludo_complete_ai_game_progress_and_legal_moves() -> void:
	var rules := LudoRules.new()
	rules.start()
	rules.rng.seed = 4702
	for _i in range(3000):
		if rules.winner >= 0:
			break
		assert_bool(rules.roll()).is_true()
		if rules.legal_pieces().is_empty():
			rules.pass_turn()
		else:
			assert_bool(rules.play(rules.best_piece())).is_true()
		for player in rules.planes:
			for progress in player:
				assert_int(progress).is_between(-1, 57)
	assert_int(rules.winner).is_greater_equal(0)

func test_tap_match_full_tray_shuffle_completes_pair_first() -> void:
	for slots in [[0, 1, 2, 3, 4, 5], [0, 0, 1, 2, 3, 4]]:
		var rules := TapMatchRules.new()
		rules.start(2)
		var roster: Array[int] = []
		for tile in rules.tiles:
			if not tile.type in roster: roster.append(tile.type)
		var tray: Array[int] = []
		for slot in slots: tray.append(roster[slot])
		rules.tray.assign(tray)
		for kind in tray:
			for tile in rules.tiles:
				if not tile.removed and tile.type == kind:
					tile.removed = true
					break
		if tray[0] != tray[1]:
			assert_bool(rules.shuffle_remaining()).is_false()
			assert_int(rules.shuffles).is_equal(2)
		else:
			assert_bool(rules.shuffle_remaining()).is_true()
			assert_int(rules.tiles[rules.solution[0]].type).is_equal(tray[0])
			for index in rules.solution.duplicate():
				assert_bool(rules.select(index)).is_true()
			assert_bool(rules.won).is_true()

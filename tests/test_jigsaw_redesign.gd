class_name TestJigsawRedesign
extends GdUnitTestSuite

func _game() -> JigsawGame:
	var viewport := auto_free(SubViewport.new()) as SubViewport
	viewport.size = Vector2i(440, 956)
	viewport.world_2d = World2D.new()
	add_child(viewport)
	var game := JigsawGame.new()
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport.add_child(game)
	for frame in range(10): await get_tree().process_frame
	game.muted = true
	game.rules.order.assign([1, 2, 3, 4, 5, 6, 7, 8, 0])
	return game

func test_two_taps_swap_tiles_and_locked_tiles_cannot_move() -> void:
	var game := await _game()
	var board := game.board as JigsawBoard
	game._tap(board.cell_rect(0).get_center() / board.size)
	assert_int(game.selected).is_equal(1)
	game._tap(board.cell_rect(1).get_center() / board.size)
	assert_int(game.rules.order[1]).is_equal(1)
	assert_int(game.rules.order[0]).is_equal(2)
	assert_bool(1 in game.rules.placed).is_true()
	assert_int(game.rules.moves).is_equal(1)
	board._process(0.3)
	game._tap(board.cell_rect(1).get_center() / board.size)
	assert_int(game.selected).is_equal(-1)
	assert_bool(game.rules.drop(2, 1)).is_false()
	assert_int(game.rules.moves).is_equal(1)

func test_invalid_drop_and_reference_preserve_board_and_hint_can_finish() -> void:
	var game := await _game()
	var board := game.board as JigsawBoard
	var previous: Array[int] = game.rules.order.duplicate()
	game.selected = 1
	game._drop(Vector2(-1,-1))
	assert_array(game.rules.order).is_equal(previous)
	assert_int(game.rules.moves).is_equal(0)
	game._preview()
	game._tap(board.cell_rect(0).get_center() / board.size)
	game._hint()
	assert_array(game.rules.order).is_equal(previous)
	assert_int(game.assists).is_equal(0)
	game._preview()
	# Stop before the completion dialog; exercise every remaining permutation step.
	for step in range(9):
		if game.rules.remaining().size() <= 2: break
		game._hint()
		board._process(0.3)
	var piece: int = game.rules.remaining()[0]
	assert_bool(game.rules.drop(piece, piece)).is_true()
	assert_bool(game.rules.complete()).is_true()

func test_nonmatching_swap_is_allowed_and_preserves_all_pieces() -> void:
	var rules := JigsawRules.new()
	rules.start(3)
	rules.order.assign([1, 2, 3, 4, 5, 6, 7, 8, 0])
	assert_bool(rules.drop(1, 3)).is_true()
	assert_int(rules.placed.size()).is_equal(0)
	assert_int(rules.moves).is_equal(1)
	var sorted: Array[int] = rules.order.duplicate()
	sorted.sort()
	assert_array(sorted).is_equal([0,1,2,3,4,5,6,7,8])

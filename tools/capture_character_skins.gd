extends SceneTree

var viewport: SubViewport
var game: Control
const OUTPUT := "/tmp/yiyi-character-review"

func _init() -> void:
	call_deferred("run")

func settle() -> void:
	for i in range(3): await process_frame

func screenshot(label: String) -> void:
	await settle()
	RenderingServer.force_draw()
	viewport.get_texture().get_image().save_png(OUTPUT.path_join(label + ".png"))

func touch_at(point: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = point
		event.pressed = pressed
		viewport.push_input(event, true)

func click(button: Button) -> void:
	assert(button != null)
	var point := button.get_global_rect().get_center()
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		viewport.push_input(event, true)
	await settle()

func find_button(node: Node, prefix: String) -> Button:
	if node is Button and (node.text.begins_with(prefix) or node.name == prefix): return node
	for child in node.get_children():
		var found := find_button(child, prefix)
		if found != null: return found
	return null

func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	ArcadeProgress.storage_path = "user://capture_character_progress.cfg"
	ChessGame.settings_path = "user://capture_character_settings.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ChessGame.settings_path))
	viewport = SubViewport.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.size = Vector2i(440, 956)
	viewport.world_2d = World2D.new()
	root.add_child(viewport)
	for dimensions in [Vector2i(440,956), Vector2i(440,780), Vector2i(320,568), Vector2i(834,1194), Vector2i(390,780)]:
		viewport.size = dimensions
		var suffix := "%dx%d" % [dimensions.x, dimensions.y]
		game = ChessGame.new()
		game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		game.theme = ArcadeUI.make_theme()
		viewport.add_child(game)
		game.muted = true
		game.ai_enabled = false
		game.confirm_moves = false
		await settle()
		game._character_menu()
		await settle()
		await click(find_button(game, "黑棋 ·"))
		await screenshot("picker-" + suffix)
		# Browse every page, then return to recommended characters.
		if dimensions == Vector2i(440, 956):
			for page in range(11): await click(find_button(game, "下一页"))
			assert(find_button(game, "下一页").disabled)
			for page in range(11): await click(find_button(game, "上一页"))
		await click(find_button(game, "Character17"))
		assert(game.character_ids[0] == 17)
		assert(not paused)
		game._character_menu()
		await settle()
		await click(find_button(game, "白棋 ·"))
		await click(find_button(game, "Character86"))
		assert(game.character_ids[1] == 86)
		# Actual injected board taps, dense mid-game, with neither side making five.
		for index in [112,113,97,98,127,128,111,114,96,99,126,129,82,83,140,141,110,115]:
			touch_at(game.board.global_position + game.board.point_at(index))
			await settle()
		assert(game.rules.history.size() == 18)
		await screenshot("gomoku-" + suffix)
		var cells: Array = game.rules.cells.duplicate()
		viewport.size = Vector2i(dimensions.x, dimensions.y - 60)
		await settle()
		assert(game.rules.cells == cells)
		viewport.size = dimensions
		# A dense fixture checks adjacent silhouettes without changing game rules.
		for y in range(3, 12):
			for x in range(3, 12):
				game.rules.cells[y * 15 + x] = 1 + (x + y / 2) % 2
		game.rules.winning_line.assign([112, 113, 114, 115, 116])
		for index in game.rules.winning_line: game.rules.cells[index] = 1
		game._refresh()
		await screenshot("gomoku-dense-" + suffix)
		game.free()
		viewport.size = dimensions
		game = LinkArcadeGame.new()
		game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		game.theme = ArcadeUI.make_theme()
		viewport.add_child(game)
		game.muted = true
		await settle()
		for stage in [1, 9]:
			game.level = stage
			game.new_round()
			await screenshot("link-%d-%s" % [stage, suffix])
			var roster: Array = game.character_ids.duplicate()
			for pair_index in range(5):
				var pair: Array = game.rules.hint()
				assert(pair.size() == 2)
				for index in pair:
					touch_at(game.board.global_position + game.board.point_at(index) * game.board.size)
					await settle()
				await create_timer(0.6).timeout
			assert(game.rules.moves == 5)
			assert(game.character_ids == roster)
			await screenshot("link-%d-mid-%s" % [stage, suffix])
			# Advance to the final pair, preserving the same roster.
			while game.rules.cells.count(0) < 34:
				var pair: Array = game.rules.hint()
				assert(pair.size() == 2)
				game.rules.select(pair[0])
				game.rules.select(pair[1])
				game.rules.settle()
			game.board.queue_redraw()
			await screenshot("link-%d-late-%s" % [stage, suffix])
		game.free()
	viewport.free()
	await settle()
	for path in [ArcadeProgress.storage_path, ChessGame.settings_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("CHARACTER REVIEW PASS: picker pagination, selection, taps, mid-game and resize; ", OUTPUT)
	quit()

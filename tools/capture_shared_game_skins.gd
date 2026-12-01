extends "res://tools/capture_character_skins.gd"

const MORE_OUTPUT := "/tmp/yiyi-shared-game-skins"
const Style = preload("res://scripts/ui/game_character_style.gd")

func screenshot(label: String) -> void:
	await settle()
	RenderingServer.force_draw()
	viewport.get_texture().get_image().save_png(MORE_OUTPUT.path_join(label + ".png"))

func choose_role(label: String, character: int) -> void:
	# Open the same action exposed through the more menu, then click the picker.
	find_button(game.controls, label).pressed.emit()
	await settle()
	await click(find_button(game, "Character%d" % character))
	assert(not paused)

func run() -> void:
	create_timer(240).timeout.connect(func():
		push_error("Shared character review timed out")
		quit(2)
	)
	DirAccess.make_dir_recursive_absolute(MORE_OUTPUT)
	ArcadeProgress.storage_path = "user://capture_shared_skin_progress.cfg"
	ChessGame.settings_path = "user://capture_shared_skin_chess.cfg"
	for path in [Style.settings_path(), ChessGame.settings_path, ArcadeProgress.storage_path.get_basename() + "_sokoban_v2.cfg"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	viewport = SubViewport.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.size = Vector2i(440, 956)
	viewport.world_2d = World2D.new()
	root.add_child(viewport)
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	viewport.add_child(app)
	await settle()
	await screenshot("home")
	for dimensions in [Vector2i(440,956), Vector2i(440,780), Vector2i(320,568), Vector2i(834,1194), Vector2i(390,780)]:
		viewport.size = dimensions
		var suffix := "%dx%d" % [dimensions.x, dimensions.y]
		for id in ["reversi", "ludo", "mole", "bubble", "sokoban"]:
			app.open_game(id)
			await settle()
			game = app.screen
			game.muted = true
			match id:
				"reversi":
					game.ai_enabled = false
					game.confirm_moves = false
					game._character_menu()
					await settle()
					await click(find_button(game, "黑棋 ·"))
					await click(find_button(game, "Character17"))
					game._set_character(1, 86)
					await screenshot(id + "-early-" + suffix)
					var legal: Array = game.rules.legal_moves(1)
					touch_at(game.board.global_position + game.board.point_at(legal[0]))
					assert(game.rules.history.size() == 1)
					await create_timer(0.4).timeout
					for step in range(40):
						legal = game.rules.legal_moves(game.rules.turn)
						if legal.is_empty() or game.rules.winner != -1: break
						game.rules.play(legal[0])
					game._refresh()
				"ludo":
					game.ai_enabled = false
					await choose_role("红方角色", 9)
					await screenshot(id + "-early-" + suffix)
					game.rules.roll(6)
					game._refresh()
					var point: Vector2 = game.board.global_position + game.board.position_for(0, 0, -1)
					touch_at(point)
					touch_at(point)
					assert(game.rules.planes[0][0] == 0)
					await create_timer(0.7).timeout
					for player in range(4): game.rules.planes[player] = [3, 3, 50, 57]
					game.board.reset_effects()
					game._refresh()
				"mole":
					game.set_process(false)
					await click(game.start_button)
					assert(game.rules.running)
					await check_theme_switch()
					game.rules.wave = 3
					for index in range(9):
						game.rules.spawn(index, index % 4)
						game.rules.ages[index] = 0.3
					game._refresh()
					await screenshot(id + "-early-" + suffix)
					var point: Vector2 = game.board.global_position + game.board.hole(2) - Vector2(0, game.board.size.x * 0.045)
					touch_at(point)
					assert(game.rules.armor[2] == 1)
					touch_at(point)
					assert(game.rules.hits == 1)
					touch_at(game.board.global_position + game.board.hole(3) - Vector2(0, game.board.size.x * 0.045))
					assert(game.rules.last_result == "rabbit")
					game.rules.remaining = 1.0
					game._refresh()
				"bubble":
					game.level = 8
					game.new_round()
					await settle()
					await screenshot(id + "-early-" + suffix)
					await check_theme_switch()
					var current: int = game.rules.current
					var upcoming: int = game.rules.upcoming
					await click(game.swap_button)
					assert(game.rules.current == upcoming and game.rules.upcoming == current)
					var point: Vector2 = game.board.global_position + game.board.offset() + Vector2(200, 70) * game.board.factor()
					touch_at(point)
					assert(game.rules.shots_used == 1)
					await create_timer(1.7).timeout
				"sokoban":
					game.level = 1
					game.new_round()
					await choose_role("搬运伙伴", 86)
					await screenshot(id + "-early-" + suffix)
					var solution: Dictionary = game.rules.solve()
					assert(solution.status == "solved")
					for digit in solution.path:
						var direction: Vector2i = ClassicSokobanRules.DIRS[int(digit)]
						var player: int = game.rules.player
						var target: int = player + direction.x + direction.y * game.rules.width
						touch_at(game.board.global_position + game.board.cell_center(target))
						await create_timer(0.18).timeout
					assert(game.rules.won)
			await screenshot(id + "-late-" + suffix)
			var serial: int = game.round_serial
			viewport.size = Vector2i(dimensions.x, dimensions.y - 45)
			await settle()
			assert(game.round_serial == serial)
			viewport.size = dimensions
			await settle()
	viewport.free()
	await settle()
	for path in [Style.settings_path(), ArcadeProgress.storage_path, ChessGame.settings_path, ArcadeProgress.storage_path.get_basename() + "_sokoban_v2.cfg"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("SHARED GAME SKINS PASS: five games, five sizes, selection, native injected input and resize; ", MORE_OUTPUT)
	quit()

func check_theme_switch() -> void:
	var serial: int = game.round_serial
	find_button(game.controls, "角色主题").pressed.emit()
	await settle()
	await click(find_button(game, "经典图案"))
	assert(not game.board.character_theme)
	find_button(game.controls, "角色主题").pressed.emit()
	await settle()
	await click(find_button(game, "森林伙伴"))
	assert(game.board.character_theme)
	assert(game.round_serial == serial)
	assert(not paused)

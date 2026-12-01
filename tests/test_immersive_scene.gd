class_name TestImmersiveScene
extends GdUnitTestSuite
var app: Control
var vp: SubViewport
func before_test() -> void:
	ArcadeProgress.storage_path = "user://test_immersive_scene.cfg"
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("test_immersive_scene"): DirAccess.remove_absolute("user://"+file)
	vp = SubViewport.new()
	vp.size = Vector2i(320,568)
	add_child(vp)
	app = preload("res://scenes/main.tscn").instantiate()
	app.store.file_path = "user://test_immersive_scene_library.cfg"
	vp.add_child(app)
	await settle()
func after_test() -> void:
	get_tree().paused = false
	vp.queue_free()
	await get_tree().process_frame
	ArcadeProgress.storage_path = "user://arcade_progress.cfg"
func settle() -> void:
	for i in range(10): await get_tree().process_frame
func touch(button: Control, canceled: bool = false) -> void:
	for down in [true,false]:
		var event := InputEventScreenTouch.new()
		event.position = button.get_global_rect().get_center()
		event.pressed = down
		event.canceled = canceled and not down
		vp.push_input(event,true)
	await settle()
func test_scene_hold_is_one_action_and_cancel_does_nothing() -> void:
	app.open_game("tetris")
	await settle()
	var game: TetrisArcadeGame = app.screen
	await touch(game.hold_button,true)
	assert_bool(game.rules.hold_used).is_false()
	assert_bool(game.running).is_false()
	await touch(game.start_button)
	assert_bool(game.running).is_true()
	var kind: int = game.rules.kind
	await touch(game.hold_button)
	assert_int(game.rules.held).is_equal(kind)
	assert_bool(game.rules.hold_used).is_true()
	assert_bool(game.hold_button.disabled).is_true()
	var next_kind: int = game.rules.kind
	await touch(game.hold_button)
	assert_int(game.rules.kind).is_equal(next_kind)
	assert_bool(game.start_button.visible).is_false()
	# Releasing a board drag over the hold button must clear mouse capture.
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.position = Vector2(30,100)
	mouse.pressed = true
	game.board._gui_input(mouse)
	mouse.position = game.hold_button.position+game.hold_button.size/2
	mouse.pressed = false
	game.board._gui_input(mouse)
	assert_bool(game.board.mouse_down).is_false()
func test_scene_mole_next_wave_keeps_touch_out_of_holes() -> void:
	app.open_game("mole")
	await settle()
	var game: MoleArcadeGame = app.screen
	await touch(game.start_button)
	assert_bool(game.rules.running).is_true()
	assert_int(game.rules.combo).is_equal(0)
	assert_bool(game.start_button.visible).is_false()
	game.rules.running = false
	game.rules.intermission = true
	game._refresh()
	await settle()
	await touch(game.start_button)
	assert_int(game.rules.wave).is_equal(2)
	assert_bool(game.rules.running).is_true()
func test_safe_area_dice_controls_fit_and_settings_preserve_count() -> void:
	app.apply_safe_area(Rect2i(0,24,320,510),Vector2i(320,568))
	app.open_game("dice")
	await settle()
	var game: DiceGame = app.screen
	assert_bool(game.get_global_rect().encloses(game.roll_button.get_global_rect())).is_true()
	assert_bool(game.count_choices[0].is_visible_in_tree()).is_false()
	game._set_count(3)
	game._count_menu()
	await settle()
	var menu: GameMenu = game.get_child(game.get_child_count()-1)
	assert_bool(get_tree().paused).is_true()
	menu.close()
	await settle()
	assert_int(game.count).is_equal(3)

func test_portrait_selection_keeps_its_visual_state_and_callback() -> void:
	for id in ["ludo","link"]:
		app.open_game(id)
		await settle()
		var chosen := [-1]
		var picker := preload("res://scripts/ui/monster_picker.gd").choose(app.screen,"角色",17,func(value: int): chosen[0]=value)
		await settle()
		if id == "link":
			var caption: Label = picker.content.get_child(1)
			var foreground := caption.get_theme_color("font_color").srgb_to_linear().get_luminance()
			var background := picker.paper.srgb_to_linear().get_luminance()
			assert_float((foreground+0.05)/(background+0.05)).is_greater_equal(4.5)
		var selected: Button = picker.find_child("Character17",true,false)
		var other: Button = picker.find_child("Character16",true,false)
		var selected_style := selected.get_theme_stylebox("normal") as StyleBoxFlat
		var other_style := other.get_theme_stylebox("normal") as StyleBoxFlat
		assert_object(selected_style).is_not_null()
		assert_object(other_style).is_not_null()
		assert_bool(selected_style.bg_color != other_style.bg_color).is_true()
		await touch(other)
		assert_int(chosen[0]).is_equal(16)

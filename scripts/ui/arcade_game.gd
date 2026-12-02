class_name ArcadeGame
extends Control

signal back_requested
var game_id := ""
var game_title := ""
var tagline := ""
var instructions := ""
var board: BoardCanvas
var page: VBoxContainer
var body: BoxContainer
var center: CenterContainer
var side: VBoxContainer
var controls: GridContainer
var status_label: Label
var score_label: Label
var best_label: Label
var round_over := false
var profile := ArcadeProgress.new()
var audio: AudioStreamPlayer
var muted := false
var round_serial := 0

func _ready() -> void:
	page = ArcadeUI.play_page(self)
	page.add_theme_constant_override("separation", 8)
	ArcadeUI.play_heading(page, game_title, pause_game)
	body = BoxContainer.new()
	body.add_theme_constant_override("separation", 22)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(body)
	center = CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(center)
	center.draw.connect(func():
		if has_meta("scene_palette"): return
		center.draw_style_box(ArcadeUI.style(Color("eef2e8"), 24), Rect2(Vector2.ZERO, center.size))
	)
	center.resized.connect(center.queue_redraw)
	board = make_board()
	center.add_child(board)
	if game_id in ["2048", "snake"]:
		board.gesture_surface = center
		center.mouse_filter = Control.MOUSE_FILTER_STOP
		center.gui_input.connect(func(event: InputEvent):
			if event is InputEventMouse:
				var local_event := event.duplicate() as InputEventMouse
				local_event.position = board.get_global_transform_with_canvas().affine_inverse() * (center.get_global_transform_with_canvas() * event.position)
				board._gui_input(local_event)
		)
	side = ArcadeUI.column(6)
	side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	body.add_child(side)
	score_label = ArcadeUI.label("", 20, ArcadeUI.GREEN)
	score_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(score_label)
	page.move_child(score_label, 1)
	best_label = ArcadeUI.label("", 13)
	side.add_child(best_label)
	status_label = ArcadeUI.wrapped("", 15)
	status_label.custom_minimum_size.y = 34
	page.add_child(status_label)
	page.move_child(status_label, 2)
	controls = GridContainer.new()
	controls.columns = 2
	controls.add_theme_constant_override("h_separation", 8)
	controls.add_theme_constant_override("v_separation", 8)
	side.add_child(controls)
	audio = AudioStreamPlayer.new()
	audio.volume_db = -17
	add_child(audio)
	configure_controls()
	resized.connect(_layout)
	new_round()
	_layout()

func make_board() -> BoardCanvas:
	return BoardCanvas.new()

func configure_controls() -> void:
	pass

func add_action(title: String, action: Callable, primary: bool = false) -> Button:
	var button := ArcadeUI.button(title, action, primary)
	button.custom_minimum_size.y = 44
	button.add_theme_font_size_override("font_size", 17)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(button)
	return button

func add_menu_action(title: String, action: Callable) -> Button:
	var button := add_action(title, action)
	button.set_meta("menu_action", true)
	button.hide()
	return button

func new_round() -> void:
	round_serial += 1
	round_over = false
	best_label.text = LocaleText.text("最佳 %d · 已完成 %d 局") % [profile.value(game_id, "best_score"), profile.value(game_id, "played")]

func _layout() -> void:
	if not is_instance_valid(board):
		return
	board.cancel_gesture()
	if has_meta("scene_table") and size.x < size.y:
		_layout_scene_table()
		return
	body.alignment = BoxContainer.ALIGNMENT_BEGIN
	for label in [score_label, status_label]: label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	# Orientation matters even on a phone: short landscape windows need a side dock.
	var compact := size.x < 600 or size.y >= size.x
	body.vertical = compact
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.size_flags_vertical = Control.SIZE_SHRINK_END
	var stats_parent: Node = page if compact else side
	for label in [score_label, status_label]:
		if label.get_parent() != stats_parent:
			label.reparent(stats_parent)
	body.move_child(side, 1)
	if compact:
		page.move_child(score_label, 1)
		page.move_child(status_label, 2)
	else:
		side.move_child(score_label, 0)
		side.move_child(status_label, 1)
	best_label.visible = not compact and size.y > 500
	status_label.custom_minimum_size.y = 0
	score_label.add_theme_font_size_override("font_size", 18)
	body.add_theme_constant_override("separation", 8 if compact else 12)
	var dock_width := 220.0
	side.custom_minimum_size.x = 0 if compact else dock_width
	var aspect := 1.44 if game_id == "jigsaw" else 1.0
	var board_width := size.x - 16 - (0.0 if compact else dock_width + 12)
	var board_height: float = size.y - (160 + side.get_combined_minimum_size().y if compact else 80)
	var edge := minf(board_width, maxf(180 if game_id == "jigsaw" else 220, board_height / aspect))
	board.custom_minimum_size = Vector2(edge, edge * aspect)

func sound(kind: String = "flip", pitch: float = 1.0) -> void:
	if muted:
		return
	audio.stream = MemoryGame.SOUNDS[kind]
	audio.pitch_scale = pitch
	audio.play()

func pause_game() -> void:
	board.cancel_gesture()
	var menu := GameMenu.open(self, game_title, instructions, new_round, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	for child in controls.get_children():
		if child.has_meta("menu_action"):
			var source: Button = child
			var proxy := ArcadeUI.button(source.text, func():
				menu.close()
				source.pressed.emit()
			)
			proxy.disabled = source.disabled
			col.add_child(proxy)
	var toggle := ArcadeUI.button(LocaleText.text("音效：") + (LocaleText.text("关") if muted else LocaleText.text("开")), func():
		muted = not muted
		menu.close()
	)
	col.add_child(toggle)
	menu.organize(instructions)

func finish(title: String, detail: String, score: int, won: bool) -> void:
	if round_over:
		return
	round_over = true
	profile.record(game_id, score, won)
	sound("win" if won else "miss")
	show_finish.call_deferred(title, detail, round_serial)

func show_finish(title: String, detail: String, serial: int) -> void:
	if not is_inside_tree() or serial != round_serial or not round_over:
		return
	GameMenu.result(self, title, detail + LocaleText.text("\n最佳成绩 %d · 共完成 %d 局") % [profile.value(game_id, "best_score"), profile.value(game_id, "played")], new_round, back_requested.emit)

func _layout_scene_table() -> void:
	body.vertical = true
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_theme_constant_override("separation", 10)
	center.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	side.custom_minimum_size.x = 0
	best_label.hide()
	for label in [score_label, status_label]:
		if label.get_parent() != body: label.reparent(body)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.custom_minimum_size.y = 0
	body.move_child(score_label, 0)
	body.move_child(status_label, 1)
	body.move_child(center, 2)
	body.move_child(side, 3)
	score_label.add_theme_font_size_override("font_size", 20)
	status_label.add_theme_font_size_override("font_size", 14)
	var aspect := 1.44 if game_id == "jigsaw" else 1.0
	var margins := page.get_parent() as MarginContainer
	var occupied := margins.get_theme_constant("margin_top") + margins.get_theme_constant("margin_bottom") + 40.0
	for child in page.get_children():
		if child is Control and child.visible and child != body: occupied += child.get_combined_minimum_size().y + page.get_theme_constant("separation")
	occupied += score_label.get_combined_minimum_size().y + status_label.get_combined_minimum_size().y + side.get_combined_minimum_size().y
	var edge := minf(size.x - 16, maxf(180, (size.y - occupied) / aspect))
	board.custom_minimum_size = Vector2(edge, edge * aspect)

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
	ArcadeUI.play_heading(page, game_title, pause_game)
	body = BoxContainer.new()
	body.add_theme_constant_override("separation", 22)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(body)
	center = CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(center)
	board = make_board()
	center.add_child(board)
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
	button.add_theme_font_size_override("font_size", 15)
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
	best_label.text = "最佳 %d · 已完成 %d 局" % [profile.value(game_id, "best_score"), profile.value(game_id, "played")]

func _layout() -> void:
	if not is_instance_valid(board):
		return
	var compact := size.x < 900
	body.vertical = compact
	body.move_child(side, 1)
	best_label.visible = not compact
	body.add_theme_constant_override("separation", 8 if compact else 22)
	side.custom_minimum_size.x = 0 if compact else 260
	var count := 0
	for child in controls.get_children():
		if child.visible:
			count += 1
	var rows := ceili(float(count) / controls.columns)
	var available := minf(size.x - (16 if compact else 310), size.y - (180 + rows * 52 if compact else 180))
	var edge := clampf(available, minf(260, size.x - 16), 860)
	board.custom_minimum_size = Vector2.ONE * edge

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
	var toggle := ArcadeUI.button("音效：" + ("关" if muted else "开"), func():
		muted = not muted
		menu.close()
	)
	col.add_child(toggle)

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
	GameMenu.result(self, title, detail + "\n最佳成绩 %d · 共完成 %d 局" % [profile.value(game_id, "best_score"), profile.value(game_id, "played")], new_round, back_requested.emit)

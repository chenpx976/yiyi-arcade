extends Control

# Scenery lives behind the existing input/layout tree. Physics, saved rounds and
# board coordinates remain owned by each game; scenery never intercepts input.
const NATIVE_SCENES := ["memory", "bubble"]
const TABLE_SCENES := ["gomoku", "reversi", "2048", "snake", "tap_match", "ludo", "jigsaw"]
const THEMES := {
	"tetris": ["101c2c", "e6edf7", "59d7c1", "console"],
	"breakout": ["101c31", "e0edf8", "58dacb", "orbit"],
	"sokoban": ["182f36", "e1e6d8", "efbd65", "warehouse"],
	"mines": ["122c39", "deedf1", "76c9d4", "chart"],
	"mole": ["163b36", "f6e9c5", "efbd62", "orchard"],
	"link": ["193e40", "f0eed9", "a5d4b0", "woodland"],
	"dice": ["1b302a", "f0ead8", "d3b978", "felt"],
	"gomoku": ["dfb878", "463c2b", "79613c", "wood"],
	"reversi": ["244d38", "f1efdc", "9dc99b", "felt"],
	"2048": ["e9ddc3", "4c3924", "916432", "wood"],
	"snake": ["eaf0db", "254b35", "49754a", "orchard"],
	"tap_match": ["dce8c8", "284b38", "49754a", "woodland"],
	"ludo": ["d4e4c2", "294b34", "49754a", "woodland"],
	"jigsaw": ["e9dfca", "4a4437", "7b6548", "paper"],
	"spot": ["eee8dc", "454b40", "6a795c", "paper"],
	"watermelon": ["f0efd8", "365744", "557c48", "orchard"],
	"uno": ["eee1d0", "4d3d2d", "9c5143", "felt"],
}
var game_id := ""
var ground: Color
var ink: Color
var accent: Color
var motif := ""

static func supports(id: String) -> bool:
	return THEMES.has(id) or id in NATIVE_SCENES

static func install(game: Control, id: String) -> void:
	if id in NATIVE_SCENES:
		game.set_meta("immersive_scene", id)
		return
	if not THEMES.has(id) or game.has_node("GameAtmosphere"): return
	var scene := preload("res://scripts/ui/game_atmosphere.gd").new()
	scene.name = "GameAtmosphere"
	scene.game_id = id
	scene.ground = Color(THEMES[id][0])
	scene.ink = Color(THEMES[id][1])
	scene.accent = Color(THEMES[id][2])
	scene.motif = THEMES[id][3]
	scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game.set_meta("immersive_scene", id)
	game.add_child(scene)
	game.move_child(scene, 0)
	game.set_meta("button_art_family", preload("res://scripts/ui/game_button_art.gd").family(id))
	game.set_meta("scene_palette", [scene.accent, scene.ground.lightened(0.045), scene.ink])
	scene.resized.connect(scene.queue_redraw)
	scene.apply_chrome(game)
	if game.has_method("install_scene_actions"): game.install_scene_actions()
	if id in TABLE_SCENES:
		game.set_meta("scene_table", true)
		game._layout.call_deferred()

func apply_chrome(game: Control) -> void:
	var surface := game.get_node_or_null("NavigationSurface") as PanelContainer
	if surface:
		var panel := surface.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
		panel.bg_color = Color.TRANSPARENT
		if game_id == "ludo": panel.bg_color = Color(ground, 0.92)
		panel.set_border_width_all(0)
		surface.add_theme_stylebox_override("panel", panel)
		for label in surface.find_children("*", "Label", true, false): label.add_theme_color_override("font_color", ink)
		for button in surface.find_children("*", "Button", true, false):
			style_button(button)
	if GameSessions.identity(game) == "dice":
		game.count_choices[0].get_parent().hide()
		game._layout.call_deferred()
	if game is ArcadeGame:
		game.board.set_meta("immersive_scene", true)
		game.center.queue_redraw()
		game.score_label.add_theme_color_override("font_color", ink)
		game.status_label.add_theme_color_override("font_color", ink.lerp(ground, 0.22))
		game.best_label.add_theme_color_override("font_color", ink.lerp(ground, 0.22))
		for button in game.side.find_children("*", "Button", true, false): style_button(button)
	elif GameSessions.identity(game) == "uno":
		for button in [game.draw_button,game.pass_button,game.uno_button,game.hand_previous,game.hand_next]: style_button(button)
		if is_instance_valid(game.setup_panel):
			for button in game.setup_panel.find_children("*", "Button", true, false): style_button(button)
	elif GameSessions.identity(game) == "watermelon":
		game.board.set_meta("immersive_scene", true)
		game.board.queue_redraw()
		# The next fruit and score sit above the same vessel, without a white card.
		var stats_panel := game.stats.get_parent() as PanelContainer
		stats_panel.add_theme_stylebox_override("panel", ArcadeUI.style(Color.TRANSPARENT, 0))

func style_button(button: Button) -> void:
	preload("res://scripts/ui/game_button_art.gd").apply(button, preload("res://scripts/ui/game_button_art.gd").family(game_id))

func _draw() -> void:
	# Paint through safe-area gutters; interactive controls remain inset.
	draw_rect(Rect2(-global_position, get_viewport_rect().size), ground)
	if game_id == "ludo":
		var texture := load("res://assets/ludo/forest-background.png") as Texture2D
		var frame := Rect2(-global_position, get_viewport_rect().size)
		draw_texture_rect(texture, frame, false)
	var detail := Color(accent, 0.035)
	match motif:
		"console":
			for x in [3.0, size.x - 3.0]:
				draw_line(Vector2(x, 64), Vector2(x, size.y - 12), detail, 1)
				for y in range(80, int(size.y), 60): draw_circle(Vector2(x,y), 2, detail)
		"orbit":
			for i in range(55):
				var p := Vector2(fmod(i * 137.3 + 17,size.x), fmod(i * 97.7 + 69,size.y))
				draw_circle(p, 0.8 if i % 3 else 1.3, Color(accent,0.14))
		"warehouse", "chart":
			for x in range(0,int(size.x),32): draw_line(Vector2(x,60),Vector2(x,size.y),detail,1)
			for y in range(60,int(size.y),32): draw_line(Vector2(0,y),Vector2(size.x,y),detail,1)
		"wood":
			for i in range(16):
				var y := size.y * i / 15.0
				draw_polyline(PackedVector2Array([Vector2(0,y),Vector2(size.x*.3,y+4),Vector2(size.x*.7,y-3),Vector2(size.x,y+1)]),detail,1,true)
		"felt", "paper":
			for i in range(130):
				var p := Vector2(fmod(i*73.3,size.x),fmod(i*113.7,size.y))
				draw_line(p,p+Vector2(2,1),detail,1)
		"orchard", "woodland":
			# Small edge foliage leaves the board and all targets unobscured.
			for side in [0,1]:
				for i in range(7):
					var p := Vector2(4 if side == 0 else size.x-4,96+i*(size.y-110)/7)
					var direction := Vector2(12 if side == 0 else -12,-15)
					draw_line(p,p+direction,Color(accent,0.16),2,true)
					draw_circle(p+direction,5,detail)

class_name GameCover
extends Control

const IMAGES := {
 "memory": preload("res://assets/covers/memory.jpg"),
 "watermelon": preload("res://assets/covers/watermelon.jpg"),
 "uno": preload("res://assets/covers/uno.jpg"),
 "gomoku": preload("res://assets/covers/gomoku.jpg"),
 "ludo": preload("res://assets/covers/ludo.jpg"),
 "2048": preload("res://assets/covers/2048.jpg"),
 "reversi": preload("res://assets/covers/reversi.jpg"),
 "tap_match": preload("res://assets/covers/tap_match.jpg"),
 "snake": preload("res://assets/covers/snake.jpg"),
 "jigsaw": preload("res://assets/covers/jigsaw.jpg"),
 "dice": preload("res://assets/covers/dice.jpg"),
 "tetris": preload("res://assets/classics/v2/cover_tetris.jpg"),
 "bubble": preload("res://assets/classics/v2/cover_bubble.jpg"),
 "mole": preload("res://assets/classics/v2/cover_mole.jpg"),
 "breakout": preload("res://assets/classics/v2/cover_breakout.jpg"),
 "sokoban": preload("res://assets/classics/v2/cover_sokoban.jpg"),
 "link": preload("res://assets/classics/v2/cover_link.jpg"),
 "spot": preload("res://assets/classics/v2/cover_spot.jpg"),
 "mines": preload("res://assets/classics/v2/cover_mines.jpg"),
}
const REDESIGNED := {
	"tetris": "res://scripts/ui/tetris_arcade_cover.gd",
	"bubble": "res://scripts/ui/bubble_arcade_cover.gd",
	"mole": "res://scripts/ui/mole_arcade_cover.gd",
	"breakout": "res://scripts/ui/breakout_arcade_cover.gd",
	"sokoban": "res://scripts/ui/sokoban_arcade_cover.gd",
	"link": "res://scripts/ui/link_arcade_cover.gd",
	"spot": "res://scripts/ui/spot_arcade_cover.gd",
	"mines": "res://scripts/ui/mines_arcade_cover.gd",
}
var game_id := "memory"

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	if REDESIGNED.has(game_id) and (not OS.has_feature("web") or get_node("/root/WebPacks").available(game_id)):
		var cover: Control = load(REDESIGNED[game_id]).new()
		cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(cover)
		resized.connect(queue_redraw)
		return
	var picture := TextureRect.new()
	picture.texture = IMAGES[game_id]
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(picture)
	resized.connect(queue_redraw)

func _draw() -> void:
	var mask := ArcadeUI.style(Color.WHITE, 16)
	draw_style_box(mask, Rect2(Vector2.ZERO, size))

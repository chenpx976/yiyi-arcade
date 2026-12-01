class_name BubbleArcadeCover
extends Control
const Board = preload("res://scripts/ui/bubble_arcade_board.gd")
var portraits: Array[AtlasTexture] = [MonsterCatalog.portrait(16), MonsterCatalog.portrait(17), MonsterCatalog.portrait(9)]
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
func _draw() -> void:
	var s := size / Vector2(400, 400)
	draw_set_transform(Vector2.ZERO, 0, s)
	draw_style_box(ArcadeUI.style(Color("102a3d"), 24), Rect2(0, 0, 400, 400))
	for x in [22, 378]: draw_line(Vector2(x, 45), Vector2(x, 330), Color("357380"), 2, true)
	for row in range(4):
		for col in range(6):
			if row == 3 and col in [0, 5]: continue
			var p := Vector2(62 + col * 49 + (row % 2) * 24, 65 + row * 43)
			var c: Color = Board.COLORS[1 + (col / 2 + row / 2) % 3]
			draw_circle(p + Vector2(0, 3), 22, Color("061b2a"), true, -1, true)
			draw_circle(p, 21, c.darkened(0.35), true, -1, true)
			draw_circle(p + Vector2(0, -1), 18, c, true, -1, true)
			draw_arc(p, 14, 3.5, 5.1, 16, Color("f4faf4"), 2, true)
			portrait_at(p, (col / 2 + row / 2) % 3, 31)
			if row == 3: draw_arc(p, 24, 0, TAU, 40, Color("f4ce7b"), 2, true)
	var path := PackedVector2Array([Vector2(200, 354), Vector2(25, 270), Vector2(130, 203)])
	for i in range(1, path.size()):
		for n in range(0, int(path[i].distance_to(path[i - 1])), 13):
			draw_circle(path[i - 1].move_toward(path[i], n), 2, Color("c0d9d8"), true, -1, true)
	draw_arc(Vector2(200, 354), 31, PI, TAU, 40, Color("c0d9d8"), 2, true)
	draw_circle(Vector2(200, 354), 20, Board.COLORS[1], true, -1, true)
	draw_arc(Vector2(200, 354), 14, 3.5, 5.1, 16, Color.WHITE, 2, true)
	portrait_at(Vector2(200, 354), 0, 30)
	draw_set_transform(Vector2.ZERO)

func portrait_at(p: Vector2, kind: int, edge: float) -> void:
	var portrait := portraits[kind]
	var fitted := portrait.get_size() * (edge / maxf(portrait.get_width(), portrait.get_height()))
	draw_texture_rect(portrait, Rect2(p - fitted * 0.5, fitted), false)

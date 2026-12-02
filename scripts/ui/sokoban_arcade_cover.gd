class_name SokobanArcadeCover
extends "res://scripts/ui/sokoban_arcade_board.gd"

var cover_portrait := MonsterCatalog.portrait(8)

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process_input(false)
	resized.connect(queue_redraw)

func _draw() -> void:
	slab(Rect2(Vector2.ZERO, size), Color("182f36"), 18)
	var unit := minf(size.x, size.y) / 300.0
	draw_set_transform(Vector2(size.x / 2, size.y / 2), -0.10, Vector2(unit, unit))
	for y in range(-1, 2):
		for x in range(-2, 3):
			slab(Rect2(Vector2(x * 48 - 23, y * 48 - 23), Vector2(46, 46)), Color("cbd4c7") if (x + y) % 2 else Color("d9dfd2"), 4)
	for x in [-1, 0, 1]:
		draw_arc(Vector2(x * 48, -48), 14, 0, TAU, 32, Color("ad8c50"), 2, true)
	crate(Vector2(-48, -48), 52, true, false)
	crate(Vector2(0, 0), 52, false, false)
	crate(Vector2(48, 48), 52, false, false)
	draw_line(Vector2(0, -22), Vector2(0, -58), GOLD, 3, true)
	draw_polyline(PackedVector2Array([Vector2(-7, -51), Vector2(0, -58), Vector2(7, -51)]), GOLD, 3, true)
	var fitted := cover_portrait.get_size() * (42.0 / maxf(cover_portrait.get_width(), cover_portrait.get_height()))
	draw_texture_rect(cover_portrait, Rect2(Vector2(-48, 48) - fitted * 0.5, fitted), false)
	draw_set_transform(Vector2.ZERO)
	text_at("WAREHOUSE", Vector2(size.x / 2, size.y * 0.12), maxi(12, int(18 * unit)), GOLD)
	text_at(LocaleText.text("推箱子 · 配送手册"), Vector2(size.x / 2, size.y * 0.88), maxi(12, int(17 * unit)), Color("e1eee5"))

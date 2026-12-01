class_name LinkArcadeCover
extends "res://scripts/ui/link_arcade_board.gd"

var cover_portraits: Array[AtlasTexture] = []

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for id in [17, 16, 86, 8, 43, 98]:
		cover_portraits.append(MonsterCatalog.portrait(id))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	draw_style_box(ArcadeUI.style(Color("193e40"), 22), Rect2(Vector2.ZERO,size))
	var unit := minf(size.x,size.y) / 4.5
	var origin := size / 2 - Vector2(unit,unit)
	var route := PackedVector2Array([origin,origin-Vector2(unit*0.7,0),origin+Vector2(-unit*0.7,unit*2),origin+Vector2(unit*2,unit*2)])
	draw_polyline(route,Color("e6c675"),3,true)
	for y in range(3):
		for x in range(3):
			if x == 1 and y == 1: continue
			var p := origin + Vector2(x,y)*unit
			draw_style_box(ArcadeUI.style(Color("f4f2e5"),9),Rect2(p-Vector2.ONE*unit*0.42,Vector2.ONE*unit*0.84))
			var portrait := cover_portraits[0 if Vector2i(x,y) in [Vector2i.ZERO,Vector2i(2,2)] else (x+y*3)%6]
			var fitted := portrait.get_size() * (unit * 0.7 / maxf(portrait.get_width(), portrait.get_height()))
			draw_texture_rect(portrait, Rect2(p - fitted * 0.5, fitted), false)

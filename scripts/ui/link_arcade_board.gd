class_name LinkArcadeBoard
extends BoardCanvas

const COLORS := [Color("c95f51"), Color("3d9087"), Color("c99436"), Color("7387b6"), Color("946a99"), Color("497c5a"), Color("bf7751"), Color("528fa7"), Color("a66c78"), Color("827e45"), Color("6267a7"), Color("b98535")]
var game: Control

func grid_rect() -> Rect2:
	return Rect2(Vector2(14, 38), Vector2(size.x - 28, size.y - 66))

func point_at(index: int) -> Vector2:
	var rect := grid_rect()
	return (rect.position + (Vector2(index % 6, index / 6) + Vector2.ONE * 0.5) * rect.size / 6) / size

func index_at(at: Vector2) -> int:
	var rect := grid_rect()
	var p := at * size
	if not rect.has_point(p): return -1
	var cell := Vector2i((p - rect.position) / (rect.size / 6))
	return cell.y * 6 + cell.x

func _draw() -> void:
	if game == null: return
	var rect := grid_rect()
	var cell_size := rect.size / 6
	var step := minf(cell_size.x, cell_size.y)
	draw_style_box(ArcadeUI.style(Color("193e40"), 22, Color("426363")), Rect2(Vector2.ZERO, size))
	text_at("ENAMEL GARDEN   /   %02d" % game.level, Vector2(size.x / 2, 19), 12, Color("c7d8cf"))
	for i in range(36):
		var center_point := point_at(i) * size
		if game.fall_clock > 0 and game.fall_origins.has(i):
			var t: float = 1 - pow(game.fall_clock / 0.24, 3)
			center_point = (point_at(game.fall_origins[i]) * size).lerp(center_point, t)
		draw_circle(center_point, 2, Color("486462"), true, -1, true)
		var kind: int = game.rules.cells[i]
		if kind == 0: continue
		var selected: bool = game.rules.selected == i
		var hinted: bool = i in game.hints
		var tile := Rect2(center_point - (cell_size - Vector2.ONE * 5) / 2, cell_size - Vector2.ONE * 5)
		draw_style_box(ArcadeUI.style(Color("102c2f"), 9), Rect2(tile.position + Vector2(0, 3), tile.size))
		var border := Color("f5c76a") if selected or hinted else Color("d6d5bb")
		var style := ArcadeUI.style(Color("fff1cd") if selected else Color("f4f2e5"), 9, border)
		style.set_border_width_all(3 if selected or hinted else 1)
		draw_style_box(style, tile)
		icon(kind, center_point, step * 0.30)
		draw_line(tile.position + Vector2(7, 4), tile.position + Vector2(tile.size.x - 7, 4), Color(1, 1, 1, 0.7), 1, true)
	if game.effect_clock > 0:
		var t: float = 1 - game.effect_clock / 0.52
		var points := PackedVector2Array()
		for p in game.route: points.append(rect.position + (Vector2(p) + Vector2.ONE * 0.5) * cell_size)
		if points.size() > 1:
			draw_polyline(points, Color(0.5, 0.95, 0.8, (1 - t) * 0.22), 12, true)
			draw_polyline(points, Color(1, 0.87, 0.52, 1 - t), 3, true)
			var head: int = mini(points.size() - 1, int(t * 2 * points.size()))
			draw_circle(points[head], 4, Color("fff7d7"), true, -1, true)
		for index in game.removed:
			var p := point_at(index) * size
			draw_arc(p, step * (0.2 + t * 0.38), 0, TAU, 40, Color(1, 0.84, 0.45, 1 - t), 2, true)
			for k in range(6):
				var offset := Vector2.from_angle(k * TAU / 6 + t) * step * t * 0.6
				draw_circle(p + offset, 2 * (1 - t), Color("f5d895"), true, -1, true)
	var footer: String = game.message if game.message_clock > 0 else "%d 对待连接 · 最多两次转弯" % ((36 - game.rules.cells.count(0)) / 2)
	text_at(footer, Vector2(size.x / 2, size.y - 16), 12 if size.x < 360 else 14, Color("dce6d8"))
	if game.combo_clock > 0:
		draw_style_box(ArcadeUI.style(Color("efc16b"), 2), Rect2(18, size.y - 4, (size.x - 36) * game.combo_clock / 4, 2))

# Original vector enamel motifs, independent of color and font glyph coverage.
func icon(kind: int, p: Vector2, r: float) -> void:
	var color: Color = COLORS[(kind - 1) % 12]
	var ink := color.darkened(0.25)
	match kind:
		1: # five-petal blossom
			for j in range(5): draw_circle(p + Vector2.from_angle(j * TAU / 5 - PI / 2) * r * 0.52, r * 0.43, color, true, -1, true)
			draw_circle(p, r * 0.23, Color("f4cc71"), true, -1, true)
		2: # leaf
			polygon(p, r, [Vector2(-0.8,0.7), Vector2(-0.9,-0.1), Vector2(-0.4,-0.8), Vector2(0.85,-0.85), Vector2(0.8,0.1), Vector2(0.25,0.7)], color)
			draw_line(p + Vector2(-0.6,0.7)*r, p + Vector2(0.55,-0.55)*r, Color("e0e8bf"), 2, true)
		3: # star
			var points: Array[Vector2] = []
			for j in range(10): points.append(Vector2.from_angle(j * PI / 5 - PI / 2) * (1.0 if j % 2 == 0 else 0.45))
			polygon(p, r, points, color)
		4: # butterfly
			for x in [-1,1]:
				draw_circle(p + Vector2(x * 0.43,-0.3)*r, r * 0.48, color, true, -1, true)
				draw_circle(p + Vector2(x * 0.36,0.42)*r, r * 0.34, color.lightened(0.15), true, -1, true)
			draw_line(p-Vector2(0,r*0.65), p+Vector2(0,r*0.65), ink, 3, true)
		5: # crescent
			draw_circle(p, r*0.86, color, true, -1, true)
			draw_circle(p+Vector2(r*0.4,-r*0.23), r*0.72, Color("f4f2e5"), true, -1, true)
		6: # fern
			draw_line(p+Vector2(0,r),p-Vector2(0,r),ink,2,true)
			for j in range(3):
				for x in [-1,1]: polygon(p+Vector2(0,(j-1)*r*0.48),r,[Vector2.ZERO,Vector2(x*0.7,-0.4),Vector2(x*0.55,0.1)],color)
		7: # mushroom
			draw_style_box(ArcadeUI.style(Color("d5ba8c"),3),Rect2(p+Vector2(-0.22,0)*r,Vector2(0.44,0.9)*r))
			polygon(p,r,[Vector2(-1,0),Vector2(-0.8,-0.55),Vector2(0,-0.9),Vector2(0.8,-0.55),Vector2(1,0)],color)
			for x in [-0.5,0.3]: draw_circle(p+Vector2(x,-0.35)*r,r*0.13,Color("fff2da"),true,-1,true)
		8: # raindrop
			polygon(p,r,[Vector2(0,-1),Vector2(0.65,0),Vector2(0.65,0.55),Vector2(0,0.9),Vector2(-0.65,0.55),Vector2(-0.65,0)],color)
			draw_line(p+Vector2(-0.35,0.1)*r,p+Vector2(-0.35,0.45)*r,Color("c7eef2"),2,true)
		9: # heart
			draw_circle(p+Vector2(-0.4,-0.25)*r,r*0.48,color,true,-1,true)
			draw_circle(p+Vector2(0.4,-0.25)*r,r*0.48,color,true,-1,true)
			polygon(p,r,[Vector2(-0.85,-0.1),Vector2(0.85,-0.1),Vector2(0,0.95)],color)
		10: # acorn
			draw_circle(p+Vector2(0,0.2)*r,r*0.65,color,true,-1,true)
			draw_style_box(ArcadeUI.style(ink,4),Rect2(p+Vector2(-0.8,-0.5)*r,Vector2(1.6,0.6)*r))
			draw_line(p+Vector2(0,-0.5)*r,p+Vector2(0.2,-0.95)*r,ink,3,true)
		11: # diamond
			polygon(p,r,[Vector2(0,-1),Vector2(0.8,0),Vector2(0,1),Vector2(-0.8,0)],color)
			draw_line(p-Vector2(0,r*0.6),p+Vector2(0,r*0.6),color.lightened(0.6),2,true)
		12: # sun
			draw_circle(p,r*0.55,color,true,-1,true)
			for j in range(8):
				var d := Vector2.from_angle(j*TAU/8)
				draw_line(p+d*r*0.72,p+d*r,ink,2,true)

func polygon(p: Vector2, r: float, vertices: Array[Vector2], color: Color) -> void:
	var points := PackedVector2Array()
	for v in vertices: points.append(p + v*r)
	draw_colored_polygon(points,color)
	points.append(points[0])
	draw_polyline(points,color.darkened(0.15),1,true)

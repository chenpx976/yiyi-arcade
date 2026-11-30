class_name ChessBoard
extends BoardCanvas

var reversi := false
var cells: Array[int] = []
var legal: Array[int] = []
var winning: Array[int] = []
var selected := -1
var preview_flips: Array[int] = []
var last_move := -1
var animated: Array[int] = []
var animation := 1.0

func animate(indices: Array[int]) -> void:
	animated = indices.duplicate()
	animation = 0

func _process(delta: float) -> void:
	if animation < 1:
		animation = minf(1, animation + delta * 3.5)
		queue_redraw()

func cell_at(point: Vector2) -> int:
	var n := 8 if reversi else 15
	var p := (point - Vector2.ONE * 0.025) / 0.95
	var coord := Vector2i(floori(p.x * n), floori(p.y * n)) if reversi else Vector2i(roundi(p.x * (n - 1)), roundi(p.y * (n - 1)))
	if coord.x < 0 or coord.y < 0 or coord.x >= n or coord.y >= n:
		return -1
	return coord.y * n + coord.x

func point_at(index: int) -> Vector2:
	var n := 8 if reversi else 15
	var coord := Vector2(index % n, index / n)
	return (Vector2.ONE * 0.025 + ((coord + Vector2.ONE * 0.5) / n if reversi else coord / (n - 1)) * 0.95) * size

func _draw() -> void:
	var n := 8 if reversi else 15
	var edge := size.x
	var step := edge * 0.95 / (n if reversi else n - 1)
	draw_style_box(ArcadeUI.style(Color("41816b") if reversi else Color("e9c997"), 22, Color("caa974")), Rect2(Vector2.ZERO, size))
	for i in range(n + 1 if reversi else n):
		var p := edge * 0.025 + i * step
		draw_line(Vector2(p, edge * 0.025), Vector2(p, edge * 0.975), Color(0.1, 0.25, 0.17, 0.3), 1, true)
		draw_line(Vector2(edge * 0.025, p), Vector2(edge * 0.975, p), Color(0.1, 0.25, 0.17, 0.3), 1, true)
	if not reversi:
		for index in [48, 56, 112, 168, 176]:
			draw_circle(point_at(index), 3, Color("826b4d"))
	for index in legal:
		draw_circle(point_at(index), step * 0.11, Color(0.9, 1, 0.85, 0.45))
	for index in range(cells.size()):
		if cells[index] == 0:
			continue
		var pos := point_at(index)
		var radius := step * 0.4
		var width := 1.0
		if index in animated and animation < 1:
			width = maxf(0.08, absf(cos(animation * PI))) if reversi else (0.6 + animation * 0.4)
		draw_circle(pos + Vector2(1, 3), radius, Color(0, 0, 0, 0.15))
		draw_set_transform(pos, 0, Vector2(width, 1))
		draw_circle(Vector2.ZERO, radius, Color("293f39") if cells[index] == 1 else Color("fff9e9"))
		draw_circle(Vector2(-radius * 0.27, -radius * 0.3), radius * 0.28, Color(1, 1, 1, 0.12 if cells[index] == 1 else 0.8))
		draw_set_transform(Vector2.ZERO)
		if index == last_move:
			draw_circle(pos, radius * 0.15, Color("d9a54a"))
		if index in preview_flips:
			draw_arc(pos, radius + 2, 0, TAU, 24, Color("f9be50"), 2, true)
		if index in winning:
			draw_arc(pos, radius + 3, 0, TAU, 24, Color("eabb52"), 3, true)
	if selected >= 0:
		var target := point_at(selected)
		draw_line(Vector2(target.x, 8), Vector2(target.x, edge - 8), Color(1, 0.85, 0.3, 0.4), 2, true)
		draw_line(Vector2(8, target.y), Vector2(edge - 8, target.y), Color(1, 0.85, 0.3, 0.4), 2, true)
		draw_arc(point_at(selected), step * 0.44, 0, TAU, 32, Color("f9be50"), 3, true)

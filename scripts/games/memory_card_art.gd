class_name MemoryCardArt
extends RefCounted

# Identical within each chapter: the back never reveals a creature or pair.
static func draw_back(canvas: CanvasItem, rect: Rect2, base: Color, chapter: int) -> void:
	var gold := Color("e8cb8d")
	var center := rect.get_center()
	var radius := minf(rect.size.x, rect.size.y) * 0.29
	var ink := Color(gold, 0.13)
	# Quiet woven diamonds and fine corner tooling, not moving decoration.
	var step := maxf(20, minf(rect.size.x, rect.size.y) * 0.26)
	var y := rect.position.y + 12
	while y < rect.end.y - 8:
		var x := rect.position.x + 12
		while x < rect.end.x - 8:
			canvas.draw_line(Vector2(x - 2, y), Vector2(x, y - 3), ink, 1, true)
			canvas.draw_line(Vector2(x, y - 3), Vector2(x + 2, y), ink, 1, true)
			x += step
		y += step
	for corner in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
		var direction: Vector2 = (center - corner).sign()
		var start: Vector2 = corner + direction * 6
		canvas.draw_line(start, start + Vector2(direction.x * 12, 0), gold, 1, true)
		canvas.draw_line(start, start + Vector2(0, direction.y * 12), gold, 1, true)
	canvas.draw_circle(center + Vector2(0, 3), radius * 1.13, Color(0.03, 0.08, 0.07, 0.22))
	canvas.draw_circle(center, radius * 1.1, base.darkened(0.24))
	canvas.draw_arc(center, radius * 1.1, 0, TAU, 64, Color(gold, 0.8), 1.2, true)
	canvas.draw_arc(center, radius * 0.94, 0, TAU, 64, Color(gold, 0.3), 1, true)
	for side in [-1, 1]:
		var axis := Vector2(side, 0) if rect.size.x > rect.size.y * 1.3 else Vector2(0, side)
		var extent := rect.size.x * 0.5 if axis.x != 0 else rect.size.y * 0.5
		if extent > radius * 1.5 + 10:
			canvas.draw_line(center + axis * radius * 1.32, center + axis * (extent - 13), Color(gold, 0.55), 1, true)
			var p := center + axis * (extent - 18)
			canvas.draw_circle(p, 2, gold)
	var r := radius * 0.64
	match chapter % 5:
		0: # Laurel leaf
			var leaf := PackedVector2Array()
			for i in range(24):
				var t := TAU * i / 24.0
				leaf.append(center + Vector2(sin(t) * r * 0.58, cos(t) * r).rotated(0.4))
			canvas.draw_colored_polygon(leaf, gold)
			canvas.draw_line(center + Vector2(0, r).rotated(0.4), center + Vector2(0, -r * 0.8).rotated(0.4), base.darkened(0.2), 1.5, true)
		1: # Blossom
			for i in range(5):
				canvas.draw_circle(center + Vector2.UP.rotated(TAU * i / 5.0) * r * 0.55, r * 0.43, gold)
			canvas.draw_circle(center, r * 0.25, base.darkened(0.15))
		2: # Crescent
			canvas.draw_circle(center, r, gold)
			canvas.draw_circle(center + Vector2(r * 0.45, -r * 0.28), r * 0.84, base.darkened(0.24))
			_star(canvas, center + Vector2(r * 0.75, r * 0.6), r * 0.3, gold)
		3: # Compass star
			_star(canvas, center, r * 1.12, gold)
			canvas.draw_circle(center, r * 0.15, base.darkened(0.2))
		4: # Butterfly
			for side in [-1, 1]:
				canvas.draw_circle(center + Vector2(side * r * 0.45, -r * 0.27), r * 0.52, gold)
				canvas.draw_circle(center + Vector2(side * r * 0.32, r * 0.42), r * 0.34, gold)
			canvas.draw_line(center - Vector2(0, r * 0.7), center + Vector2(0, r * 0.7), base.darkened(0.2), 2, true)

static func _star(canvas: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(8):
		points.append(center + Vector2.UP.rotated(i * TAU / 8.0) * radius * (1.0 if i % 2 == 0 else 0.3))
	canvas.draw_colored_polygon(points, color)

class_name BreakoutArcadeCover
extends Control

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	var scale := size / Vector2(400, 300)
	draw_set_transform(Vector2.ZERO, 0, scale)
	draw_style_box(ArcadeUI.style(Color("101c31"), 16), Rect2(0, 0, 400, 300))
	for x in range(20, 400, 24):
		for y in range(16, 300, 24): draw_circle(Vector2(x, y), 0.8, Color("293a50"))
	var palette := [Color("58dacb"), Color("7e9dff"), Color("e99cbd"), Color("f4bd70")]
	for y in range(3):
		for x in range(6):
			if (y == 2 and x in [2, 3]) or (y == 0 and x in [0, 5]): continue
			var color: Color = palette[(x + y) % 4]
			var rect := Rect2(32 + x * 57, 40 + y * 35, 51, 27)
			var style := ArcadeUI.style(color.darkened(0.2), 6)
			style.border_color = color.lightened(0.3); style.set_border_width_all(1)
			draw_style_box(style, rect)
			draw_line(rect.position + Vector2(6, 4), rect.position + Vector2(45, 4), color.lightened(0.4), 2)
	for i in range(12):
		var t := i / 12.0
		draw_circle(Vector2(240, 215).lerp(Vector2(202, 146), t), 2 + t * 5, Color(0.5, 0.9, 1, t * 0.3))
	draw_circle(Vector2(202, 146), 8, Color("f5ffff"))
	for i in range(7):
		var direction := Vector2.from_angle(i * TAU / 7)
		draw_line(Vector2(196, 117) + direction * 13, Vector2(196, 117) + direction * 21, Color("f4bd70"), 2)
	draw_style_box(ArcadeUI.style(Color("a7ede5"), 8), Rect2(198, 244, 108, 14))
	draw_style_box(ArcadeUI.style(Color("45a89f"), 4), Rect2(236, 247, 32, 8))
	draw_set_transform(Vector2.ZERO)

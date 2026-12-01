class_name MinesArcadeCover
extends Control

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	draw_style_box(ArcadeUI.style(Color("122c39"), 16), Rect2(Vector2.ZERO, size))
	var edge := minf(size.x, size.y) * 0.21
	var start := (size - Vector2.ONE * edge * 3) / 2
	for i in range(9):
		var rect := Rect2(start + Vector2(i % 3, i / 3) * edge, Vector2.ONE * (edge - 3))
		draw_style_box(ArcadeUI.style(Color("dce8e5") if i in [0, 1, 3] else Color("306072"), edge * 0.13), rect)
		var c := rect.get_center()
		if i == 4:
			draw_line(c + Vector2(-edge * 0.12, -edge * 0.28), c + Vector2(-edge * 0.12, edge * 0.28), Color("f9ead3"), maxf(2, edge * 0.05))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-0.1,-0.28)*edge, c + Vector2(0.3,-0.12)*edge, c + Vector2(-0.1,0.04)*edge]), Color("ffbc69"))
		elif i in [1, 3]:
			var font := ThemeDB.fallback_font
			var fs := int(edge * 0.6)
			var label := "1" if i == 1 else "2"
			var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(font, c + Vector2(-w / 2, fs * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("2078b5") if i == 1 else Color("21805b"))

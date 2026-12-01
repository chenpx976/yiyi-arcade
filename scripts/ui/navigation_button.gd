class_name NavigationButton
extends Button

var symbol := "back"
var selected := false
var symbol_color := ArcadeUI.GREEN

func _draw() -> void:
	var ink := symbol_color if not disabled else ArcadeUI.MUTED
	var c := size * 0.5
	match symbol:
		"settings":
			draw_arc(c, 7, 0, TAU, 32, ink, 2, true)
			draw_circle(c, 2.5, ink, false, 2, true)
			for i in range(8):
				var direction := Vector2.from_angle(i * TAU / 8)
				draw_line(c + direction * 7, c + direction * 11, ink, 2.5, true)
		"back":
			draw_polyline(PackedVector2Array([c + Vector2(4, -8), c + Vector2(-4, 0), c + Vector2(4, 8)]), ink, 2.4, true)
		"more":
			for x in [-7, 0, 7]:
				draw_circle(c + Vector2(x, 0), 2, ink)
		"pause":
			for x in [-4, 4]:
				draw_line(c + Vector2(x, -7), c + Vector2(x, 7), ink, 2.8, true)
		"close":
			draw_line(c + Vector2(-6, -6), c + Vector2(6, 6), ink, 2.2, true)
			draw_line(c + Vector2(6, -6), c + Vector2(-6, 6), ink, 2.2, true)
		"heart":
			var points := PackedVector2Array()
			for i in range(65):
				var t := TAU * i / 64.0
				points.append(c + Vector2(16 * pow(sin(t), 3), -(13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t))) * 0.58)
			if selected:
				draw_colored_polygon(points, Color("bf6d5b"))
			else:
				draw_polyline(points, ink, 1.8, true)

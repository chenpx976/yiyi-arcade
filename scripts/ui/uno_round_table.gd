class_name UnoRoundTable
extends PanelContainer

func _ready() -> void:
	var empty := StyleBoxEmpty.new()
	empty.set_content_margin(SIDE_LEFT, 12)
	empty.set_content_margin(SIDE_RIGHT, 12)
	add_theme_stylebox_override("panel", empty)
	resized.connect(queue_redraw)

func _draw() -> void:
	var radius := maxf(1, minf(size.x - 12, size.y - 72) * 0.5)
	var center := Vector2(size.x * 0.5, (size.y - 52) * 0.5)
	draw_circle(center + Vector2(0, 4), radius, Color("d2d8cc"))
	draw_circle(center, radius, Color("85633d"))
	draw_circle(center, radius - 5, Color("d4b77a"))
	draw_circle(center, radius - 8, Color("173f35"))
	draw_circle(center - Vector2(0, radius * 0.06), radius - 16, Color("1d4b3d"))
	draw_arc(center, radius - 20, 0, TAU, 128, Color("668368"), 1, true)
	for i in range(48):
		var angle := i * TAU / 48
		draw_circle(center + Vector2(cos(angle), sin(angle)) * (radius - 13), 1, Color("b6a671"))

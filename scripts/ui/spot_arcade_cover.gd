class_name SpotArcadeCover
extends Control

const ART := preload("res://assets/redesign/spot/tea_house_edit.png")
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	resized.connect(queue_redraw)
func _draw() -> void:
	var aspect := size.x / maxf(1, size.y)
	var crop := Vector2(minf(1536, 1024 * aspect), minf(1024, 1536 / aspect))
	var source := Rect2((Vector2(1536, 1024) - crop) / 2, crop)
	draw_texture_rect_region(ART, Rect2(Vector2.ZERO, size), source)
	var lens := size * Vector2(0.67, 0.58)
	var radius := size.x * 0.21
	draw_circle(lens + Vector2(2, 3), radius + 6, Color("163e4266"))
	draw_arc(lens, radius, 0, TAU, 64, Color("fff3cc"), 5, true)
	draw_line(lens + Vector2(radius, radius) * 0.72, lens + Vector2(radius, radius) * 1.32, Color("fff3cc"), 9, true)

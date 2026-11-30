class_name FruitArt
extends RefCounted

const RADII := [16.0, 22.0, 29.0, 36.0, 44.0, 52.0, 61.0, 71.0, 82.0, 94.0, 108.0]
const COLORS := [Color("cd5268"), Color("e7738d"), Color("a28bc1"), Color("f1a252"), Color("f5c44e"), Color("eb8080"), Color("e8ce6b"), Color("e5bd72"), Color("a7c779"), Color("efb8a3"), Color("70ad76")]
const NAMES := ["樱桃", "草莓", "葡萄", "橘子", "柿子", "苹果", "梨", "桃子", "蜜瓜", "甜瓜", "大西瓜"]

static func paint(canvas: CanvasItem, center: Vector2, radius: float, level: int) -> void:
	var col: Color = COLORS[level]
	canvas.draw_circle(center + Vector2(0, radius * 0.09), radius, col.darkened(0.12), true, -1.0, true)
	canvas.draw_circle(center, radius, col, true, -1.0, true)
	canvas.draw_arc(center, radius * 0.81, 3.6, 4.55, 16, col.lightened(0.35), maxf(2, radius * 0.1), true)
	if level == 10:
		for offset in [-0.42, 0.0, 0.42]:
			var points := PackedVector2Array()
			for step in range(25):
				var t := float(step) / 24.0
				points.append(center + Vector2(radius * (offset + 0.11 * sin(t * PI)), radius * lerpf(-0.78, 0.78, t)))
			canvas.draw_polyline(points, Color("4b9564"), radius * 0.075, true)
	elif level == 1:
		for offset in [Vector2(-0.4, -0.2), Vector2(0.4, -0.2), Vector2(-0.45, 0.4), Vector2(0.45, 0.4)]:
			canvas.draw_circle(center + offset * radius, radius * 0.045, Color("ffe4b6"), true, -1.0, true)
	canvas.draw_line(center + Vector2(0, -radius * 0.88), center + Vector2(radius * 0.12, -radius * 1.12), Color("588367"), maxf(2, radius * 0.08), true)
	canvas.draw_circle(center + Vector2(radius * 0.22, -radius * 0.91), radius * 0.14, Color("62966b"), true, -1.0, true)
	var eye_y := center.y + radius * 0.06
	for x in [-0.23, 0.23]:
		canvas.draw_circle(Vector2(center.x + radius * x, eye_y), maxf(1.5, radius * 0.045), Color("3a4940"), true, -1.0, true)
	canvas.draw_arc(center + Vector2(0, radius * 0.16), radius * 0.12, 0.15, PI - 0.15, 12, Color("3a4940"), maxf(1.3, radius * 0.027), true)


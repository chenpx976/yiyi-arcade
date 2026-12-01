class_name Merge2048Board
extends BoardCanvas

var rules: Merge2048Rules
var progress := 1.0
const COLORS := [Color("eee4d8"), Color("e9dfbc"), Color("e9bd81"), Color("e6a16d"), Color("df855f"), Color("d86a58"), Color("d6b557"), Color("c5a34a"), Color("9dad65"), Color("6f9b6a"), Color("398c70")]

func _process(delta: float) -> void:
	if progress < 1:
		progress = minf(1, progress + delta * 4.5)
		queue_redraw()

func rect_for(index: int) -> Rect2:
	var gap := size.x * 0.025
	var edge := (size.x - gap * 5) / 4
	return Rect2(Vector2(gap, gap) + Vector2(index % 4, index / 4) * (edge + gap), Vector2.ONE * edge)

func _draw() -> void:
	if not has_meta("immersive_scene"):
		draw_style_box(ArcadeUI.style(Color("b8b3a3"), 22), Rect2(Vector2.ZERO, size))
	for i in range(16):
		draw_style_box(ArcadeUI.style(Color("cec9bb"), 12), rect_for(i))
	if rules == null:
		return
	if progress < 0.72 and not rules.motions.is_empty():
		for motion in rules.motions:
			var rect := rect_for(motion.to)
			rect.position = rect_for(motion.from).position.lerp(rect.position, 1 - pow(1 - progress / 0.72, 3))
			tile(rect, motion.value)
	else:
		for i in range(16):
			if rules.cells[i] > 0:
				var rect := rect_for(i)
				if progress < 1:
					var phase := clampf((progress - 0.72) / 0.28, 0, 1)
					var scale_value := 1.0
					if i == rules.spawned:
						scale_value = 0.3 + 0.7 * (1 - pow(1 - phase, 2))
					elif rules.motions.filter(func(motion: Dictionary): return motion.to == i).size() > 1:
						scale_value = 1 + sin(phase * PI) * 0.14
					rect = Rect2(rect.get_center() - rect.size * scale_value * 0.5, rect.size * scale_value)
				tile(rect, rules.cells[i])

func tile(rect: Rect2, value: int) -> void:
	var color: Color = COLORS[mini(10, int(log(value) / log(2)) - 1)]
	draw_style_box(ArcadeUI.style(color, 12), rect)
	text_at(str(value), rect.get_center(), int(rect.size.x * (0.42 if value < 1000 else 0.29)), ArcadeUI.INK if value <= 4 else Color.WHITE)

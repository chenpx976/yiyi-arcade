class_name SnakeBoard
extends BoardCanvas

var rules: SnakeRules
var age := 0.0
var running := false

func _process(delta: float) -> void:
	age += delta
	queue_redraw()

func _draw() -> void:
	if not has_meta("immersive_scene"):
		draw_style_box(ArcadeUI.style(Color("eaf0db"), 22), Rect2(Vector2.ZERO, size))
	var unit := size.x * 0.92 / SnakeRules.SIZE
	var origin := size * 0.04
	for y in range(SnakeRules.SIZE):
		for x in range(SnakeRules.SIZE):
			if (x + y) % 2 == 0:
				draw_rect(Rect2(origin + Vector2(x, y) * unit, Vector2.ONE * unit), Color(0.4, 0.6, 0.3, 0.05))
	if rules == null or rules.body.is_empty():
		return
	draw_rect(Rect2(origin, Vector2.ONE * unit * SnakeRules.SIZE), Color("69aeac") if rules.wrap_edges else Color("9ba47c"), false, 2)
	var food_pos := origin + (Vector2(rules.food) + Vector2.ONE * 0.5) * unit
	draw_circle(food_pos, unit * (0.34 + sin(age * 5) * 0.04), Color("dc7759"))
	draw_line(food_pos - Vector2(0, unit * 0.25), food_pos - Vector2(-unit * 0.16, unit * 0.45), ArcadeUI.GREEN, 3, true)
	for i in range(rules.body.size() - 1, -1, -1):
		var point := origin + Vector2(rules.body[i]) * unit
		var rect := Rect2(point + Vector2.ONE, Vector2.ONE * (unit - 2))
		draw_style_box(ArcadeUI.style(Color("27684e") if i == 0 else Color("6c9c64").lerp(Color("a6b977"), float(i) / rules.body.size()), int(unit * 0.3)), rect)
	var head := origin + (Vector2(rules.body[0]) + Vector2.ONE * 0.5) * unit
	var perpendicular := Vector2(-rules.direction.y, rules.direction.x)
	for side_value in [-1, 1]:
		var eye: Vector2 = head + (Vector2(rules.direction) * 0.2 + perpendicular * side_value * 0.22) * unit
		draw_circle(eye, unit * 0.12, Color.WHITE)
		draw_circle(eye + Vector2(rules.direction) * unit * 0.04, unit * 0.055, ArcadeUI.INK)
	if not running and not rules.ended:
		var hint := Rect2(size * Vector2(0.15, 0.64), size * Vector2(0.7, 0.16))
		draw_style_box(ArcadeUI.style(Color("fff9e9"), 16), hint)
		text_at(LocaleText.text("准备好，再出发"), hint.get_center(), int(size.x * 0.045), ArcadeUI.GREEN)

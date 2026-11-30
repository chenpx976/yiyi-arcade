class_name MemoryEffects
extends Control

var particles: Array[Dictionary] = []
var rings: Array[Dictionary] = []
var trails: Array[Dictionary] = []
var clock := 0.0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	rng.seed = 824

func reset() -> void:
	particles.clear()
	rings.clear()
	trails.clear()
	for child in get_children():
		child.queue_free()

func burst(point: Vector2, count: int = 18, celebration: bool = false) -> void:
	var origin := get_global_transform_with_canvas().affine_inverse() * point
	for _i in range(count):
		if particles.size() >= 130:
			break
		var angle := rng.randf_range(-PI, PI)
		var velocity := Vector2.from_angle(angle) * rng.randf_range(35, 120)
		if celebration:
			velocity = Vector2(rng.randf_range(-200, 200), rng.randf_range(-220, -60))
		var life := rng.randf_range(1.8, 3.2) if celebration else rng.randf_range(0.45, 0.9)
		particles.append({"p": origin, "v": velocity, "life": life, "max": life, "r": rng.randf_range(2, 5), "angle": angle, "gravity": 125.0 if celebration else 25.0, "color": [Color("ffdf80"), Color("f6b066"), Color("c8e997"), Color("fff9df")][rng.randi_range(0, 3)]})
	rings.append({"p": origin, "age": 0.0})

func fly_to(from: Vector2, target: Vector2) -> void:
	var inverse := get_global_transform_with_canvas().affine_inverse()
	trails.append({"from": inverse * from, "to": inverse * target, "age": 0.0})

func popup(text: String, point: Vector2, color: Color = Color("fff0a9")) -> void:
	var label := ArcadeUI.label(text, 25, color)
	label.add_theme_color_override("font_outline_color", Color("6d5235"))
	label.add_theme_constant_override("outline_size", 5)
	add_child(label)
	label.position = get_global_transform_with_canvas().affine_inverse() * point - Vector2(label.get_minimum_size().x / 2, 15)
	label.position.x = clampf(label.position.x, 8, maxf(8, size.x - label.get_minimum_size().x - 8))
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - 42, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.4).set_delay(0.45)
	tween.tween_callback(label.queue_free)

func _process(delta: float) -> void:
	clock += delta
	for i in range(particles.size() - 1, -1, -1):
		var p: Dictionary = particles[i]
		p.life -= delta
		p.v.y += p.gravity * delta
		p.p += p.v * delta
		p.angle += delta * 3
		if p.life <= 0:
			particles.remove_at(i)
	for group in [rings, trails]:
		for i in range(group.size() - 1, -1, -1):
			group[i].age += delta
			if group[i].age >= 0.8:
				group.remove_at(i)
	queue_redraw()

func _draw() -> void:
	# Low-count ambient motes: no growing pool or per-frame scene allocations.
	for i in range(18):
		var p := Vector2(fposmod(i * 79.3 + sin(clock * 0.3 + i) * 20, maxf(1, size.x)), fposmod(i * 113.7 - clock * (7 + i % 4), maxf(1, size.y)))
		var alpha := 0.28 + 0.16 * sin(clock * 1.7 + i)
		draw_circle(p, 4, Color(1, 0.9, 0.55, alpha * 0.2))
		draw_circle(p, 1.4, Color(1, 0.97, 0.76, alpha))
	for p in particles:
		var color: Color = p.color
		color.a = minf(1, p.life / p.max * 2)
		_star(p.p, p.r, p.angle, color)
	for ring in rings:
		var t: float = ring.age / 0.8
		draw_arc(ring.p, 8 + 35 * t, 0, TAU, 32, Color(1, 0.88, 0.45, 1 - t), 2, true)
	for trail in trails:
		var t: float = trail.age / 0.8
		var p: Vector2 = trail.from.lerp(trail.to, t) + Vector2(0, -sin(t * PI) * 70)
		_star(p, 5 * (1 - t) + 2, clock * 3, Color("ffe6a2"))

func _star(center: Vector2, radius: float, angle: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(8):
		points.append(center + Vector2.from_angle(angle + i * TAU / 8) * radius * (1.0 if i % 2 == 0 else 0.35))
	draw_colored_polygon(points, color)

class_name BubbleArcadeBoard
extends BoardCanvas

const COLORS := [Color.TRANSPARENT, Color("58dbd3"), Color("ffb95d"), Color("e78bb9")]
var game: ClassicGame
var character_theme := true
var portraits: Array[AtlasTexture] = [MonsterCatalog.portrait(16), MonsterCatalog.portrait(17), MonsterCatalog.portrait(9)]

func factor() -> float:
	return minf(size.x / 400.0, size.y / 480.0)

func offset() -> Vector2:
	return Vector2((size.x - 400 * factor()) * 0.5, 0)

func to_world(point: Vector2) -> Vector2:
	return (point - offset()) / factor()

func _ready() -> void:
	super._ready()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	clip_contents = true
	resized.connect(_update_launch)
	_update_launch.call_deferred()

func _update_launch() -> void:
	if game == null or game.rules == null: return
	game.rules.launch = ClassicBubbleRules.LAUNCH
	if not game.rules.flying: game.rules.ball = game.rules.launch

func _input(event: InputEvent) -> void:
	# The next-ammo dock is an actual 60-point Button layered on this canvas.
	# Let its touches reach GUI dispatch instead of consuming them as shots.
	if event is InputEventScreenTouch and touch_id == -1 and is_instance_valid(game.swap_button):
		if game.swap_button.get_global_rect().has_point(event.position): return
	super._input(event)

func _draw() -> void:
	if game == null or game.rules == null: return
	var r = game.rules
	var launch: Vector2 = r.launch
	var dock_y := launch.y - 438.0
	draw_set_transform(offset(), 0, Vector2.ONE * factor())
	# Thin luminous boundaries belong to the playfield, with no enclosing UI card.
	for x in [20, 380]:
		draw_line(Vector2(x, 18), Vector2(x, 354), Color(0.4, 0.8, 0.75, 0.18), 1, true)
	var danger := false
	for index in range(64, r.cells.size()): danger = danger or r.cells[index] > 0
	if danger:
		for x in range(22, 380, 12): draw_line(Vector2(x, 365), Vector2(x + 5, 365), Color(0.95, 0.6, 0.4, 0.6), 1, true)
	for i in range(r.cells.size()):
		if r.cells[i] == 0: continue
		var scale_b := 1.0
		if game.phase == "snap" and i == r.last_slot: scale_b = 1.0 + sin(game.phase_clock / 0.14 * PI) * 0.12
		bubble(r.center(i), r.cells[i], 18.7 * scale_b, i in r.targets)
	if game.phase in ["snap", "pop"]:
		for item in r.last_pop:
			var t: float = game.phase_clock / 0.28 if game.phase == "pop" else 0.0
			bubble(r.center(item.index), item.color, 18.7 * (1.0 - t * 0.85), item.target, 1.0 - t)
			if t > 0:
				draw_arc(r.center(item.index), 20 + t * 22, 0, TAU, 40, Color(COLORS[item.color], 1.0 - t), 2, true)
				for j in range(6): draw_circle(r.center(item.index) + Vector2.from_angle(j * TAU / 6) * (20 + 23 * t), 2 * (1 - t), COLORS[item.color])
	if game.phase in ["snap", "pop", "fall"]:
		for item in r.last_drop:
			var t: float = game.phase_clock / 0.56 if game.phase == "fall" else 0.0
			var p: Vector2 = r.center(item.index) + Vector2(sin(item.index * 3.0) * t * 25, t * t * 330)
			bubble(p, item.color, 18.7, item.target, 1.0 - t)
	if game.phase == "aim" and not game.round_over and game.aim_point.y <= launch.y - 33:
		var route: Dictionary = r.trace(game.aim_point)
		var points: PackedVector2Array = route.points
		for i in range(1, points.size()):
			var distance := points[i - 1].distance_to(points[i])
			for step in range(0, int(distance), 13):
				draw_circle(points[i - 1].lerp(points[i], step / maxf(1, distance)), 1.8, Color(0.8, 0.96, 0.96, 0.55))
			if i < points.size() - 1: draw_circle(points[i], 5, Color("d5eee4"), false, 1.5, true)
		if route.slot >= 0: draw_arc(r.center(route.slot), 19, 0, TAU, 48, Color(COLORS[r.current], 0.85), 2, true)
	# Brass launcher and preview dock.
	draw_circle(launch, 33, Color(0.35, 0.85, 0.75, 0.1), true, -1, true)
	draw_arc(launch, 32, PI * 0.1, PI * 0.9, 48, Color("8bbfb2"), 2, true)
	draw_line(Vector2(165, 464 + dock_y), Vector2(235, 464 + dock_y), Color("638e95"), 3, true)
	var d: Vector2 = r.direction_to(game.aim_point)
	draw_line(launch + d * 19, launch + d * 35, Color("bed9d5"), 10, true)
	bubble(r.ball if r.flying else launch, game.impact_color if r.flying else r.current, 19, false)
	bubble(Vector2(310, 438 + dock_y), r.upcoming, 14, false)
	text_at(LocaleText.text("⇄ 交换"), Vector2(310, 468 + dock_y), 12, Color("b3d9ce"))
	text_at("%02d" % r.shots_left, Vector2(87, 435 + dock_y), 25, Color("f3deaf"))
	text_at(LocaleText.text("剩余发射"), Vector2(87, 462 + dock_y), 12, Color("9cbcc7"))
	text_at(game.last_message if game.aim_point.y <= launch.y - 33 else LocaleText.text("松手取消"), Vector2(200, 389 + dock_y), 13, Color("a9ccd0"))
	draw_set_transform(Vector2.ZERO)

func bubble(p: Vector2, color_id: int, radius: float, target: bool, alpha: float = 1.0) -> void:
	var base: Color = COLORS[clampi(color_id, 1, 3)]
	draw_circle(p + Vector2(0, 3), radius, Color(0.01, 0.05, 0.1, alpha * 0.5), true, -1, true)
	draw_circle(p, radius, Color(base.darkened(0.42), alpha), true, -1, true)
	draw_circle(p + Vector2(-0.7, -1.3), radius * 0.88, Color(base, alpha), true, -1, true)
	draw_arc(p, radius - 2, 0.2, 2.5, 24, Color(base.lightened(0.25), alpha * 0.7), 1.4, true)
	draw_arc(p + Vector2(-1, -1), radius * 0.69, PI * 1.1, PI * 1.65, 18, Color(1, 1, 1, alpha * 0.8), 2, true)
	if character_theme:
		var portrait := portraits[clampi(color_id, 1, 3) - 1]
		var fitted := portrait.get_size() * (radius * 1.5 / maxf(portrait.get_width(), portrait.get_height()))
		draw_texture_rect(portrait, Rect2(p - fitted * 0.5, fitted), false, Color(1, 1, 1, alpha))
	else:
		# Distinct inner glyphs preserve readability without relying only on color.
		var ink := Color(base.darkened(0.5), alpha * 0.8)
		if color_id == 1:
			draw_arc(p, radius * 0.24, 0, TAU, 18, ink, 1.8, true)
		elif color_id == 2:
			var diamond := PackedVector2Array([p + Vector2(0, -5), p + Vector2(5, 0), p + Vector2(0, 5), p + Vector2(-5, 0), p + Vector2(0, -5)])
			draw_polyline(diamond, ink, 1.7, true)
		else:
			draw_line(p + Vector2(-4, 3), p + Vector2(0, -4), ink, 1.7, true)
			draw_line(p + Vector2(0, -4), p + Vector2(4, 3), ink, 1.7, true)
			draw_line(p + Vector2(-4, 3), p + Vector2(4, 3), ink, 1.7, true)
	if target:
		draw_arc(p, radius + 2, 0, TAU, 40, Color(1, 0.85, 0.4, alpha), 2.3, true)
		draw_circle(p + Vector2(0, -radius - 1), 3, Color(1, 0.94, 0.7, alpha))

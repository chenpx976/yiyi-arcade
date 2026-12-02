class_name ClassicBoard
extends BoardCanvas

const COLORS := [Color("ed927a"), Color("efc86a"), Color("86b994"), Color("79bacb"), Color("b09bce"), Color("df9cb2"), Color("b3c878"), Color("c89c75")]
const ICONS := [preload("res://assets/classics/v2/friend_0.png"), preload("res://assets/classics/v2/friend_1.png"), preload("res://assets/classics/v2/friend_2.png"), preload("res://assets/classics/v2/friend_3.png"), preload("res://assets/classics/v2/friend_4.png"), preload("res://assets/classics/v2/friend_5.png"), preload("res://assets/classics/v2/friend_6.png"), preload("res://assets/classics/v2/friend_7.png")]
const PROPS := [preload("res://assets/classics/v2/prop_0.png"), preload("res://assets/classics/v2/prop_1.png"), preload("res://assets/classics/v2/prop_2.png"), preload("res://assets/classics/v2/prop_3.png"), preload("res://assets/classics/v2/prop_4.png"), preload("res://assets/classics/v2/prop_5.png"), preload("res://assets/classics/v2/prop_6.png"), preload("res://assets/classics/v2/prop_7.png"), preload("res://assets/classics/v2/prop_8.png"), preload("res://assets/classics/v2/prop_9.png"), preload("res://assets/classics/v2/prop_10.png"), preload("res://assets/classics/v2/prop_11.png")]
const GARDEN := preload("res://assets/classics/v2/classicGarden.jpg")
const SKY := preload("res://assets/classics/v2/classicSky.jpg")
const SPOT_SCENE := preload("res://assets/classics/v2/classicSpotScene.jpg")
const TRAY := preload("res://assets/classics/v2/classicTray.png")
var game
var boxes := {}

func _ready() -> void:
	super._ready()
	if game.game_id == "breakout": drag_threshold = 2.0
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func logical_size() -> Vector2:
	return Vector2(400, 400 * size.y / maxf(1, size.x))

func box(rect: Rect2, color: Color, radius: int = 12, border: Color = Color.TRANSPARENT) -> void:
	var key := str([color, radius, border])
	if not boxes.has(key): boxes[key] = ArcadeUI.style(color, radius, border)
	draw_style_box(boxes[key], rect)

func art(texture: Texture2D, rect: Rect2, tint: Color = Color.WHITE, stretch: bool = false) -> void:
	var target := rect
	if not stretch:
		var factor := minf(rect.size.x / texture.get_width(), rect.size.y / texture.get_height())
		var extent := texture.get_size() * factor
		target = Rect2(rect.get_center() - extent / 2, extent)
	draw_texture_rect(texture, target, false, tint)

func icon(kind: int, rect: Rect2) -> void:
	art(ICONS[posmod(kind, 8)], rect)

func prop(kind: int, rect: Rect2, tint: Color = Color.WHITE, stretch: bool = false) -> void:
	art(PROPS[kind], rect, tint, stretch)

func ceramic(rect: Rect2, color: Color) -> void:
	box(Rect2(rect.position + Vector2(0, 2), rect.size), color.darkened(0.45), 4)
	prop(8, rect, color, true)

func marker(at: Vector2, radius: float, color: Color) -> void:
	draw_circle(at, radius + 2, Color(1, 0.98, 0.85, 0.95), false, 4, true)
	draw_circle(at, radius, color, false, 3, true)

func link_area() -> Rect2:
	var r: ClassicLinkRules = game.rules
	var height := minf(logical_size().y - 48, 352.0 * r.height / r.width)
	return Rect2(24, (logical_size().y - height) / 2, 352, height)

func grid_rect(index: int, width: int, height: int, area: Rect2 = Rect2()) -> Rect2:
	if area == Rect2(): area = Rect2(24, (logical_size().y - 352) / 2, 352, 352)
	var unit := area.size / Vector2(width, height)
	return Rect2(area.position + Vector2(index % width, index / width) * unit, unit)

func index_at(point: Vector2) -> int:
	var p := point * logical_size()
	var rules: RefCounted = game.rules
	match game.game_id:
		"mole":
			for i in range(9):
				if grid_rect(i, 3, 3, Rect2(16, 30, 368, logical_size().y - 50)).grow(-4).has_point(p): return i
		"sokoban":
			for i in range(36):
				if grid_rect(i, 6, 6).has_point(p): return i
		"link":
			for i in range(rules.cells.size()):
				if grid_rect(i, rules.width, rules.height, link_area()).has_point(p): return i
		"mines":
			for i in range(rules.width * rules.height):
				if grid_rect(i, rules.width, rules.height).has_point(p): return i
		"spot":
			for half in range(2):
				for i in range(12):
					if grid_rect(i, 4, 3, Rect2(8, 4 + half * logical_size().y / 2, 384, logical_size().y / 2 - 8)).has_point(p): return i
	return -1

func point_at(index: int, half: int = 0) -> Vector2:
	var rules: RefCounted = game.rules
	var rect := Rect2()
	match game.game_id:
		"mole": rect = grid_rect(index, 3, 3, Rect2(16, 30, 368, logical_size().y - 50))
		"sokoban": rect = grid_rect(index, 6, 6)
		"link": rect = grid_rect(index, rules.width, rules.height, link_area())
		"mines": rect = grid_rect(index, rules.width, rules.height)
		"spot": rect = grid_rect(index, 4, 3, Rect2(8, 4 + half * logical_size().y / 2, 384, logical_size().y / 2 - 8))
	return rect.get_center() / logical_size()

func _draw() -> void:
	if game == null or game.rules == null: return
	draw_set_transform(Vector2.ZERO, 0, size / logical_size())
	draw_texture_rect(SKY if game.game_id in ["tetris", "breakout"] else GARDEN, Rect2(Vector2.ZERO, logical_size()), false)
	if game.game_id in ["link", "mines", "sokoban"]:
		var frame := link_area().grow(20) if game.game_id == "link" else Rect2(2, (logical_size().y - 396) / 2, 396, 396)
		art(TRAY, frame.grow(2), Color.WHITE, true)
	match game.game_id:
		"tetris": _tetris()
		"bubble": _bubble()
		"mole": _mole()
		"breakout": _breakout()
		"sokoban": _sokoban()
		"link": _link()
		"spot": _spot()
		"mines": _mines()
	_round_corners()
	draw_set_transform(Vector2.ZERO)

func _round_corners() -> void:
	var bounds := logical_size()
	var radius := 15.0
	var corners := [Vector2.ZERO, Vector2(bounds.x, 0), bounds, Vector2(0, bounds.y)]
	var centers := [Vector2(radius, radius), Vector2(bounds.x - radius, radius), bounds - Vector2.ONE * radius, Vector2(radius, bounds.y - radius)]
	for i in range(4):
		var polygon := PackedVector2Array([corners[i]])
		var angle := PI + i * PI / 2
		for j in range(13):
			polygon.append(centers[i] + Vector2.from_angle(angle + j * PI / 24) * radius)
		draw_colored_polygon(polygon, Color("eef2e8"))

func _tetris() -> void:
	var r: ClassicTetrisRules = game.rules
	var unit := minf(31, (logical_size().y - 32) / 20)
	var start := Vector2(14, 16)
	var side_x := (start.x + unit * 10 + 400) / 2
	box(Rect2(start, Vector2(unit * 10, unit * 20)), Color("112d3ce8"), 8)
	for i in range(200):
		var rect := Rect2(start + Vector2(i % 10, i / 10) * unit + Vector2.ONE, Vector2.ONE * (unit - 2))
		if r.cells[i]: ceramic(rect, COLORS[r.cells[i] - 1])
		else: box(rect, Color("37535c70"), 3)
	var ghost := r.ghost()
	for p in r.piece:
		var rect := Rect2(start + Vector2(ghost + p) * unit + Vector2.ONE, Vector2.ONE * (unit - 2))
		draw_rect(rect, Color("e9d8a7"), false, 1.5)
	for p in r.piece:
		ceramic(Rect2(start + Vector2(r.origin + p) * unit + Vector2.ONE, Vector2.ONE * (unit - 2)), COLORS[r.kind])
	box(Rect2(side_x - 42, 28, 84, 32), Color("173a49e8"), 12)
	text_at(LocaleText.text("下一块"), Vector2(side_x, 47), 18, Color("f7e6b9"))
	for p in ClassicTetrisRules.SHAPES[r.next_kind]:
		ceramic(Rect2(Vector2(side_x - 36, 84) + Vector2(p) * 18, Vector2(16, 16)), COLORS[r.next_kind])
	icon(4, Rect2(side_x - 40, logical_size().y * 0.44, 80, 80))
	text_at(LocaleText.text("填满一行"), Vector2(side_x, logical_size().y * 0.75), 16, Color("e9e3cc"))
	text_at(LocaleText.text("就能消除"), Vector2(side_x, logical_size().y * 0.75 + 25), 16, Color("e9e3cc"))
	if not game.running: text_at(LocaleText.text("点开始"), Vector2(side_x, logical_size().y - 40), 18, Color("f7e6b9"))

func _orb(at: Vector2, kind: int, radius: float = 19) -> void:
	draw_circle(at + Vector2(0, 2), radius, COLORS[kind - 1].darkened(0.3))
	draw_circle(at, radius - 1, COLORS[kind - 1])
	prop(10, Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2), COLORS[kind - 1].lightened(0.1))
	text_at(str(kind), at + Vector2(0, 2), 16, Color("294b4c"))

func physics_point(point: Vector2) -> Vector2:
	return point * Vector2(1, logical_size().y / 480)

func _bubble() -> void:
	var r: ClassicBubbleRules = game.rules
	for i in range(r.cells.size()):
		if r.cells[i] > 0: _orb(physics_point(r.center(i)), r.cells[i])
	draw_dashed_line(physics_point(Vector2(12, 358)), physics_point(Vector2(388, 358)), Color("d19d7e"), 2, 6)
	if not r.flying:
		var direction: Vector2 = game.aim_point - ClassicBubbleRules.LAUNCH
		direction.y = minf(-50, direction.y)
		direction = direction.normalized()
		if direction.y > -0.25: direction = Vector2(signf(direction.x) * 0.968, -0.25)
		var at := ClassicBubbleRules.LAUNCH
		for j in range(80):
			at += direction * 8
			if at.x < 20 or at.x > 380:
				direction.x *= -1
				at.x = clampf(at.x, 20, 380)
			var stop := at.y <= 30
			for i in range(r.cells.size()):
				if r.cells[i] > 0 and at.distance_squared_to(r.center(i)) < 39 * 39: stop = true
			if stop: break
			if j % 2 == 0: draw_circle(physics_point(at), 2.0, Color("7f9b88"))
	_orb(physics_point(r.ball), r.current)
	_orb(physics_point(Vector2(342, 440)), r.upcoming, 15)
	text_at(LocaleText.text("下一颗"), physics_point(Vector2(341, 407)), 16, ArcadeUI.MUTED)
	draw_arc(physics_point(ClassicBubbleRules.LAUNCH), 29, PI, TAU, 24, Color("8ca784"), 5, true)

func _mole() -> void:
	var r: ClassicMoleRules = game.rules
	for i in range(9):
		var rect := grid_rect(i, 3, 3, Rect2(16, 30, 368, logical_size().y - 50)).grow(-5)
		var at := rect.get_center() + Vector2(0, 10)
		var edge := rect.size.x
		prop(4, Rect2(at - Vector2(edge * 0.5, edge * 0.18), Vector2(edge, edge * 0.65)), Color.WHITE, true)
		if r.active[i] > 0:
			var rise := clampf((r.lifetime - r.active[i]) / 0.12, 0.15, 1.0)
			var extent := Vector2(edge * 0.88, edge * 0.94 * rise)
			icon(7, Rect2(at + Vector2(-extent.x / 2, -extent.y + 22), extent))
			var bar := Rect2(at.x - edge * 0.30, at.y + edge * 0.48, edge * 0.60, 4)
			box(bar, Color("5b724c66"), 2)
			box(Rect2(bar.position, Vector2(bar.size.x * r.active[i] / r.lifetime, 4)), Color("f5d77b"), 2)
	if not r.running and not r.ended:
		box(Rect2(90, 8, 220, 32), Color("fff8e8e8"), 16)
		text_at(LocaleText.text("准备好，再开始"), Vector2(200, 24), 16, ArcadeUI.GREEN)

func _breakout() -> void:
	var r: ClassicBreakoutRules = game.rules
	for i in range(r.bricks.size()):
		var rect := Rect2(physics_point(r.bricks[i].position), r.bricks[i].size * Vector2(1, logical_size().y / 480))
		box(Rect2(rect.position + Vector2(0, 3), rect.size), Color("091b2b88"), 6)
		prop(9, rect, COLORS[r.colors[i]], true)
		var center_point := rect.get_center()
		draw_line(center_point - Vector2(8, 1), center_point + Vector2(8, 1), Color(1, 0.95, 0.8, 0.38), 1.5, true)
	var paddle := Rect2(r.paddle - 48, physics_point(Vector2(0, 432)).y, 96, 19)
	prop(11, paddle, Color.WHITE, true)
	var ball_position := physics_point(r.ball)
	draw_circle(ball_position, 12, Color(1, 0.83, 0.44, 0.10))
	prop(10, Rect2(ball_position - Vector2(8, 8), Vector2(16, 16)), Color("ffe5a4"))
	if not r.flying:
		box(Rect2(60, physics_point(Vector2(0, 330)).y - 21, 280, 42), Color("163d4ce0"), 21)
		text_at(LocaleText.text("左右移动 · 点发球"), physics_point(Vector2(200, 330)), 20, Color("f6e4b7"))

func _sokoban() -> void:
	var r: ClassicSokobanRules = game.rules
	for i in range(36):
		var rect := grid_rect(i, 6, 6).grow(-1)
		if i in r.walls:
			prop(1, rect, Color.WHITE, true)
			continue
		prop(5, rect, Color("e5dfb9"), true)
		if i in r.goals: prop(3, rect.grow(-6))
		if i in r.boxes:
			prop(0, rect.grow(-4), Color("d5efbf") if i in r.goals else Color.WHITE)
			if i in r.goals: prop(7, Rect2(rect.end - Vector2(20, 23), Vector2(18, 18)))
		if i == r.player: icon(4, rect.grow(-2))
		if i in game.hints: marker(rect.get_center(), minf(rect.size.x, rect.size.y) * 0.4, Color("d99b38"))

func _link() -> void:
	var r: ClassicLinkRules = game.rules
	for i in range(r.cells.size()):
		if r.cells[i] == 0: continue
		var rect := grid_rect(i, r.width, r.height, link_area()).grow(-2)
		prop(5, rect, Color("dcecc9") if i == r.selected else Color.WHITE, true)
		icon(r.cells[i] - 1, rect.grow(-4))
		if i == r.selected: marker(rect.get_center(), minf(rect.size.x, rect.size.y) * 0.43, ArcadeUI.GREEN)
		if i in game.hints: marker(rect.get_center(), minf(rect.size.x, rect.size.y) * 0.43, Color("dca249"))
	if r.path.size() > 1:
		var area := link_area()
		var unit := area.size / Vector2(r.width, r.height)
		for i in range(r.path.size() - 1):
			var a := area.position + (Vector2(r.path[i]) + Vector2.ONE * 0.5) * unit
			var b := area.position + (Vector2(r.path[i + 1]) + Vector2.ONE * 0.5) * unit
			# The outside routing lane is compressed into the visible border.
			a = a.clamp(Vector2(5, 5), Vector2(395, logical_size().y - 5))
			b = b.clamp(Vector2(5, 5), Vector2(395, logical_size().y - 5))
			draw_line(a, b, Color("795d30"), 6, true)
			draw_line(a, b, Color("ffe09a"), 3, true)

func _spot() -> void:
	var r: ClassicSpotRules = game.rules
	for half in range(2):
		var half_height := logical_size().y / 2
		var top := half * half_height
		box(Rect2(2, top + 1, 396, half_height - 2), Color("986c43"), 8, Color("e5c790"))
		var image_rect := Rect2(7, top + 6, 386, half_height - 12)
		# Same scene and same anchors in both panels: only the declared objects differ.
		draw_texture_rect_region(SPOT_SCENE, image_rect, Rect2(0, SPOT_SCENE.get_height() * 0.22, SPOT_SCENE.get_width(), SPOT_SCENE.get_height() * 0.78))
		for i in range(12):
			var rect := grid_rect(i, 4, 3, Rect2(8, 4 + top, 384, half_height - 8))
			var edge := minf(rect.size.x, rect.size.y) - 12
			var sprite := Rect2(rect.get_center() - Vector2.ONE * edge * 0.5, Vector2.ONE * edge)
			icon(r.base[i] if half == 0 else r.changed[i], sprite)
			if i in r.found or i in game.hints:
				marker(rect.get_center(), edge * 0.5 + 2, ArcadeUI.GREEN if i in r.found else Color("d99b38"))

func _mines() -> void:
	var r: ClassicMinesRules = game.rules
	for i in range(r.width * r.height):
		var rect := grid_rect(i, r.width, r.height).grow(-1)
		var opened := i in r.opened
		prop(5 if opened else 2, rect, Color.WHITE, true)
		if i in r.flags:
			prop(6, rect.grow(-6))
		elif i in r.mines and r.ended:
			prop(7, rect.grow(-6))
		elif opened and r.count(i) > 0:
			text_at(str(r.count(i)), rect.get_center(), 27, COLORS[(r.count(i) + 1) % 8].darkened(0.48))
		if i in game.hints: marker(rect.get_center(), minf(rect.size.x, rect.size.y) * 0.38, Color("d69a36"))

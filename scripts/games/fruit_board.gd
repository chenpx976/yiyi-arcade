class_name FruitBoard
extends Control

signal score_changed(score: int)
signal preview_changed(level: int, next: int)
signal game_finished(score: int)
signal watermelon_created
signal merged(level: int, chain: int)
signal danger_changed(ratio: float)

const WIDTH := 432.0
const HEIGHT := 510.0
const LIMIT := 88.0
var world: Node2D
var fruits: Array[FruitBody] = []
var pending_merges: Array[Array] = []
var score := 0
var current := 0
var next := 0
var aim := WIDTH * 0.5
var cooldown := 0.0
var ended := false
var pointer_down := false
var generation := 0
var active_touch := -1
var danger := 0.0
var chain := 0
var chain_time := 0.0
var bursts: Array[Dictionary] = []

func _ready() -> void:
	custom_minimum_size = Vector2(WIDTH, HEIGHT)
	mouse_default_cursor_shape = Control.CURSOR_CROSS
	clip_contents = true
	reset()

func reset() -> void:
	generation += 1
	ArcadeUI.clear(self)
	fruits.clear()
	pending_merges.clear()
	world = Node2D.new()
	add_child(world)
	_wall(Vector2(-10, HEIGHT / 2), Vector2(20, HEIGHT * 2))
	_wall(Vector2(WIDTH + 10, HEIGHT / 2), Vector2(20, HEIGHT * 2))
	_wall(Vector2(WIDTH / 2, HEIGHT + 10), Vector2(WIDTH, 20))
	score = 0
	danger = 0
	chain = 0
	chain_time = 0
	bursts.clear()
	danger_changed.emit(0)
	current = randi_range(0, 3)
	next = randi_range(0, 3)
	cooldown = 0
	ended = false
	pointer_down = false
	active_touch = -1
	score_changed.emit(score)
	preview_changed.emit(current, next)
	queue_redraw()

func _wall(pos: Vector2, wall_size: Vector2) -> void:
	var wall := StaticBody2D.new()
	wall.position = pos
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = wall_size
	shape.shape = rectangle
	wall.add_child(shape)
	world.add_child(wall)

func _gui_input(event: InputEvent) -> void:
	# Touch has a dedicated path; ignore its synthetic mouse events.
	if event is InputEventMouse and event.device == -1:
		return
	if event is InputEventMouseMotion:
		aim = clampf(event.position.x, FruitArt.RADII[current] + 3, WIDTH - FruitArt.RADII[current] - 3)
		queue_redraw()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		aim = clampf(event.position.x, FruitArt.RADII[current] + 3, WIDTH - FruitArt.RADII[current] - 3)
		if event.pressed:
			pointer_down = true
		elif pointer_down:
			pointer_down = false
			drop()
		accept_event()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var local: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		var inside := Rect2(Vector2.ZERO, size).has_point(local)
		if event.pressed and inside and active_touch == -1:
			active_touch = event.index
			_set_aim(local.x)
			get_viewport().set_input_as_handled()
		elif not event.pressed and event.index == active_touch:
			active_touch = -1
			_set_aim(local.x)
			if inside and not event.canceled:
				drop()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == active_touch:
		var local: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		_set_aim(local.x)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and not event.pressed and pointer_down:
		var local: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if not Rect2(Vector2.ZERO, size).has_point(local):
			pointer_down = false

func _set_aim(x: float) -> void:
	aim = clampf(x, FruitArt.RADII[current] + 3, WIDTH - FruitArt.RADII[current] - 3)
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		active_touch = -1
		pointer_down = false

func drop() -> void:
	if ended or cooldown > 0:
		return
	spawn(current, Vector2(aim, 37))
	current = next
	next = randi_range(0, 3)
	aim = clampf(aim, FruitArt.RADII[current] + 3, WIDTH - FruitArt.RADII[current] - 3)
	cooldown = 0.5
	preview_changed.emit(current, next)
	queue_redraw()

func spawn(level: int, pos: Vector2) -> FruitBody:
	var fruit := FruitBody.new()
	fruit.level = level
	fruit.position = pos
	fruit.touched.connect(_merge)
	fruits.append(fruit)
	world.add_child(fruit)
	return fruit

func _merge(a: FruitBody, b: FruitBody) -> void:
	if ended or a.merging or b.merging or a.level != b.level or a.level >= 10:
		return
	a.merging = true
	b.merging = true
	pending_merges.append([a, b, generation])
	_finish_merge.call_deferred(a, b, generation)

func _finish_merge(a: FruitBody, b: FruitBody, round_id: int) -> void:
	pending_merges.erase([a, b, round_id])
	if ended or round_id != generation or not is_instance_valid(a) or not is_instance_valid(b):
		return
	var level := a.level + 1
	var pos := (a.position + b.position) * 0.5
	var radius: float = FruitArt.RADII[level]
	pos.x = clampf(pos.x, radius, WIDTH - radius)
	pos.y = minf(pos.y, HEIGHT - radius)
	fruits.erase(a)
	fruits.erase(b)
	world.remove_child(a)
	world.remove_child(b)
	a.queue_free()
	b.queue_free()
	spawn(level, pos)
	chain = chain + 1 if chain_time > 0 else 1
	chain_time = 1.2
	bursts.append({"pos": pos, "age": 0.0, "level": level})
	merged.emit(level, chain)
	score += (level + 1) * (level + 1)
	score_changed.emit(score)
	if level == 10:
		watermelon_created.emit()

func _physics_process(delta: float) -> void:
	if ended:
		return
	chain_time = maxf(0, chain_time - delta)
	for burst in bursts:
		burst.age += delta
	bursts = bursts.filter(func(burst: Dictionary): return burst.age < 0.65)
	danger = 0
	var previous := cooldown
	cooldown = maxf(0, cooldown - delta)
	if previous > 0 and cooldown == 0:
		queue_redraw()
	for fruit in fruits:
		if fruit.merging:
			continue
		if fruit.age > 1.3 and fruit.position.y - FruitArt.RADII[fruit.level] < LIMIT:
			fruit.overflow_time += delta
		else:
			fruit.overflow_time = 0
		danger = maxf(danger, fruit.overflow_time / 1.6)
		if fruit.overflow_time > 1.6:
			ended = true
			for body in fruits:
				body.set_deferred("freeze", true)
			game_finished.emit(score)
			queue_redraw()
			break
	danger_changed.emit(minf(danger, 1))
	queue_redraw()

func landing_y() -> float:
	var radius: float = FruitArt.RADII[current]
	var landing := HEIGHT - radius
	for fruit in fruits:
		if fruit.merging:
			continue
		var combined: float = radius + FruitArt.RADII[fruit.level]
		var distance := absf(aim - fruit.position.x)
		if distance < combined:
			landing = minf(landing, fruit.position.y - sqrt(combined * combined - distance * distance))
	return maxf(37, landing)

func _draw() -> void:
	if has_meta("immersive_scene"):
		var vessel := ArcadeUI.style(Color("fffdf3", 0.22), 18, Color("7e9c69"))
		vessel.set_border_width_all(3)
		draw_style_box(vessel, Rect2(Vector2.ZERO, Vector2(WIDTH, HEIGHT)))
		for x in [7.0, WIDTH - 7.0]:
			draw_line(Vector2(x, 14), Vector2(x, HEIGHT - 22), Color("ffffeb", 0.6), 2, true)
	else:
		draw_style_box(ArcadeUI.style(Color("fffdf3"), 18, Color("d7dfc3")), Rect2(Vector2.ZERO, Vector2(WIDTH, HEIGHT)))
	for x in range(14, int(WIDTH) - 8, 17):
		draw_line(Vector2(x, LIMIT), Vector2(x + 8, LIMIT), Color("dc6753") if danger > 0 else Color("dcb6a0"), 3.0 if danger > 0 else 1.5)
	if danger > 0:
		draw_rect(Rect2(0, LIMIT - 7, WIDTH * minf(danger, 1), 4), Color("dc6753"))
	for burst in bursts:
		var t: float = burst.age / 0.65
		var tint: Color = FruitArt.COLORS[burst.level]
		tint.a = 1.0 - t
		draw_arc(burst.pos, 15 + t * 65, 0, TAU, 32, tint, 3, true)
		for i in range(10):
			var offset := Vector2.from_angle(i * TAU / 10) * (12 + t * 75)
			draw_circle(burst.pos + offset, 4 * (1 - t), tint)
	if not ended and cooldown <= 0:
		draw_line(Vector2(aim, 65), Vector2(aim, landing_y()), Color(0.45, 0.55, 0.34, 0.13), 1)
		draw_arc(Vector2(aim, landing_y()), FruitArt.RADII[current], 0, TAU, 40, Color(0.35, 0.55, 0.25, 0.4), 2, true)
		FruitArt.paint(self, Vector2(aim, 37), FruitArt.RADII[current], current)

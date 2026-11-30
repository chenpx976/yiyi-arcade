class_name ClassicBubbleRules
extends RefCounted

const COLS := 8
const ROWS := 11
const RADIUS := 20.0
const ORIGIN := Vector2(40, 30)
const LAUNCH := Vector2(200, 438)
var cells: Array[int] = []
var current := 1
var upcoming := 1
var ball := LAUNCH
var velocity := Vector2.ZERO
var flying := false
var score := 0
var misses := 0
var ended := false
var won := false
var rng := RandomNumberGenerator.new()

func start(level: int = 1) -> void:
	cells.assign(range(COLS * ROWS))
	cells.fill(0)
	for y in range(mini(5, 2 + level)):
		for x in range(COLS): cells[y * COLS + x] = rng.randi_range(1, mini(5, 2 + level))
	score = 0
	misses = 0
	ended = false
	won = false
	flying = false
	ball = LAUNCH
	current = _color()
	upcoming = _color()

func center(index: int) -> Vector2:
	var y := index / COLS
	return ORIGIN + Vector2((index % COLS) * 40 + (y % 2) * 20, y * 34.641)

func neighbors(index: int) -> Array[int]:
	var result: Array[int] = []
	var x := index % COLS
	var y := index / COLS
	var shifts := [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(1 if y % 2 else -1, -1), Vector2i(1 if y % 2 else -1, 1)]
	for d in shifts:
		var p: Vector2i = Vector2i(x, y) + d
		if p.x >= 0 and p.x < COLS and p.y >= 0 and p.y < ROWS: result.append(p.y * COLS + p.x)
	return result

func _color() -> int:
	var colors: Array[int] = []
	for color in cells:
		if color > 0 and color not in colors: colors.append(color)
	return colors[rng.randi_range(0, colors.size() - 1)] if not colors.is_empty() else 1

func shoot(target: Vector2) -> bool:
	if flying or ended: return false
	var direction := target - LAUNCH
	direction.y = minf(-50, direction.y)
	direction = direction.normalized()
	if direction.y > -0.25: direction = Vector2(signf(direction.x) * 0.968, -0.25)
	ball = LAUNCH
	velocity = direction * 430
	flying = true
	return true

func step(delta: float) -> void:
	if not flying or ended: return
	var steps := maxi(1, ceili(delta / 0.008))
	for _i in range(steps):
		ball += velocity * delta / steps
		if ball.x < 20:
			ball.x = 40 - ball.x
			velocity.x = absf(velocity.x)
		elif ball.x > 380:
			ball.x = 760 - ball.x
			velocity.x = -absf(velocity.x)
		var hit := -1
		for i in range(cells.size()):
			if cells[i] > 0 and ball.distance_squared_to(center(i)) <= 39.0 * 39.0:
				hit = i
				break
		if hit >= 0 or ball.y <= ORIGIN.y:
			var slots: Array[int] = neighbors(hit) if hit >= 0 else []
			if hit < 0:
				for x in range(COLS): slots.append(x)
			var best := -1
			var distance := INF
			for slot in slots:
				var candidate := ball.distance_squared_to(center(slot))
				if cells[slot] == 0 and candidate < distance:
					best = slot
					distance = candidate
			flying = false
			if best < 0:
				ended = true
			else:
				place(best)
			return

func connected(seed_index: int, color: int) -> Array[int]:
	var result: Array[int] = [seed_index]
	var cursor := 0
	while cursor < result.size():
		for n in neighbors(result[cursor]):
			if cells[n] > 0 and (color == 0 or cells[n] == color) and n not in result: result.append(n)
		cursor += 1
	return result

func place(index: int) -> void:
	cells[index] = current
	var group := connected(index, current)
	if group.size() >= 3:
		for i in group: cells[i] = 0
		score += group.size() * 10
		var anchored: Array[int] = []
		for top in range(COLS):
			if cells[top] > 0 and top not in anchored: anchored.append_array(connected(top, 0))
		for i in range(cells.size()):
			if cells[i] > 0 and i not in anchored:
				cells[i] = 0
				score += 20
		misses = 0
	else:
		misses += 1
	won = cells.count(0) == cells.size()
	if not won and misses >= 5:
		# Two rows preserve the hex-grid parity of the existing bubbles.
		for i in range(cells.size() - 1, -1, -1):
			if i >= cells.size() - COLS * 2 and cells[i] > 0: ended = true
			cells[i] = cells[i - COLS * 2] if i >= COLS * 2 else 0
		for i in range(COLS * 2): cells[i] = _color()
		misses = 0
	for i in range(COLS * 9, cells.size()):
		if cells[i] > 0: ended = true
	ended = ended or won
	current = upcoming if upcoming in cells else _color()
	upcoming = _color()
	ball = LAUNCH

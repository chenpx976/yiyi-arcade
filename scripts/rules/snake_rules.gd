class_name SnakeRules
extends RefCounted

const SIZE := 18
var body: Array[Vector2i] = []
var direction := Vector2i.RIGHT
var queued: Array[Vector2i] = []
var food := Vector2i.ZERO
var score := 0
var ended := false
var won := false
var wrap_edges := false
var rng := RandomNumberGenerator.new()

func start() -> void:
	rng.randomize()
	body = [Vector2i(8, 9), Vector2i(7, 9), Vector2i(6, 9)]
	direction = Vector2i.RIGHT
	queued.clear()
	score = 0
	ended = false
	won = false
	spawn_food()

func steer(next: Vector2i) -> bool:
	if ended or queued.size() >= 2 or abs(next.x) + abs(next.y) != 1:
		return false
	var previous: Vector2i = direction if queued.is_empty() else queued.back()
	if next == -previous or next == previous:
		return false
	queued.append(next)
	return true

func step() -> bool:
	if ended:
		return false
	if not queued.is_empty():
		direction = queued.pop_front()
	var head := body[0] + direction
	if wrap_edges:
		head = Vector2i(posmod(head.x, SIZE), posmod(head.y, SIZE))
	var eats := head == food
	if head.x < 0 or head.y < 0 or head.x >= SIZE or head.y >= SIZE:
		ended = true
		return false
	var occupied := body.duplicate()
	if not eats:
		occupied.pop_back()
	if head in occupied:
		ended = true
		return false
	body.push_front(head)
	if eats:
		score += 10
		if body.size() == SIZE * SIZE:
			won = true
			ended = true
		else:
			spawn_food()
	else:
		body.pop_back()
	return eats

func spawn_food() -> void:
	var empty: Array[Vector2i] = []
	for y in range(SIZE):
		for x in range(SIZE):
			var point := Vector2i(x, y)
			if point not in body:
				empty.append(point)
	if not empty.is_empty():
		food = empty[rng.randi_range(0, empty.size() - 1)]

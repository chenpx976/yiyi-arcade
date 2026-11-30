class_name ClassicTetrisRules
extends RefCounted

const WIDTH := 10
const HEIGHT := 20
const SHAPES := [
	[Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1)],
	[Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1), Vector2i(2, 1)],
	[Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)],
	[Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1)],
	[Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)],
	[Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]
]
var cells: Array[int] = []
var piece: Array[Vector2i] = []
var origin := Vector2i(3, 0)
var bag: Array[int] = []
var kind := 0
var next_kind := 0
var score := 0
var lines := 0
var ended := false
var won := false
var rng := RandomNumberGenerator.new()

func start(_level: int = 1) -> void:
	cells.assign(range(WIDTH * HEIGHT))
	cells.fill(0)
	bag.clear()
	score = 0
	lines = 0
	ended = false
	won = false
	next_kind = _take()
	_spawn()

func _take() -> int:
	if bag.is_empty():
		bag.assign(range(7))
		for i in range(6, 0, -1):
			var j := rng.randi_range(0, i)
			var value := bag[i]
			bag[i] = bag[j]
			bag[j] = value
	return bag.pop_back()

func _spawn() -> void:
	kind = next_kind
	next_kind = _take()
	piece.assign(SHAPES[kind])
	origin = Vector2i(3, 0)
	ended = not fits(piece, origin)

func fits(shape: Array[Vector2i], at: Vector2i) -> bool:
	for offset in shape:
		var p := at + offset
		if p.x < 0 or p.x >= WIDTH or p.y < 0 or p.y >= HEIGHT:
			return false
		if cells[p.y * WIDTH + p.x] != 0:
			return false
	return true

func move(direction: Vector2i) -> bool:
	if ended or not fits(piece, origin + direction): return false
	origin += direction
	return true

func rotate() -> bool:
	if ended: return false
	if kind == 1: return true
	var rotated: Array[Vector2i] = []
	for p in piece: rotated.append(Vector2i((3 if kind == 0 else 2) - p.y, p.x))
	for shift in [0, -1, 1, -2, 2]:
		if fits(rotated, origin + Vector2i(shift, 0)):
			piece = rotated
			origin.x += shift
			return true
	return false

func ghost() -> Vector2i:
	var at := origin
	while fits(piece, at + Vector2i.DOWN): at.y += 1
	return at

func drop() -> void:
	if ended: return
	var landing := ghost()
	score += (landing.y - origin.y) * 2
	origin = landing
	_lock()

func step() -> void:
	if not ended and not move(Vector2i.DOWN): _lock()

func _lock() -> void:
	for p in piece: cells[(origin.y + p.y) * WIDTH + origin.x + p.x] = kind + 1
	var kept: Array[int] = []
	var cleared := 0
	for y in range(HEIGHT):
		var row := cells.slice(y * WIDTH, (y + 1) * WIDTH)
		if 0 not in row: cleared += 1
		else: kept.append_array(row)
	for _i in range(cleared * WIDTH): kept.push_front(0)
	cells = kept
	lines += cleared
	score += [0, 100, 300, 500, 800][cleared]
	_spawn()

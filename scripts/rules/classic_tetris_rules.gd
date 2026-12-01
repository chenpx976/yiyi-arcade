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
var upcoming: Array[int] = []
var held := -1
var hold_used := false
var combo := -1
var back_to_back := false
var last_clear := 0
var last_bonus := 0
var last_rows: Array[int] = []
var last_board: Array[int] = []
var lock_serial := 0
var spawn_serial := 0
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
	held = -1
	hold_used = false
	combo = -1
	back_to_back = false
	last_clear = 0
	last_bonus = 0
	last_rows.clear()
	last_board.clear()
	lock_serial = 0
	spawn_serial = 0
	upcoming.clear()
	for _i in range(4): upcoming.append(_take())
	next_kind = upcoming[0]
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
	kind = upcoming.pop_front()
	upcoming.append(_take())
	next_kind = upcoming[0]
	hold_used = false
	_reset_piece()

func _reset_piece() -> void:
	piece.assign(SHAPES[kind])
	origin = Vector2i(3, 0)
	spawn_serial += 1
	ended = not fits(piece, origin)

func hold() -> bool:
	if ended or hold_used: return false
	var previous := kind
	if held < 0:
		_spawn()
	else:
		kind = held
		_reset_piece()
	held = previous
	hold_used = true
	return true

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
	for shift in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i(-2, 0), Vector2i(2, 0), Vector2i(0, -1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(0, -2)]:
		if fits(rotated, origin + shift):
			piece = rotated
			origin += shift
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
	if ended: return
	lock_serial += 1
	last_rows.clear()
	for p in piece: cells[(origin.y + p.y) * WIDTH + origin.x + p.x] = kind + 1
	last_board = cells.duplicate()
	var kept: Array[int] = []
	var cleared := 0
	for y in range(HEIGHT):
		var row := cells.slice(y * WIDTH, (y + 1) * WIDTH)
		if 0 not in row:
			cleared += 1
			last_rows.append(y)
		else: kept.append_array(row)
	for _i in range(cleared * WIDTH): kept.push_front(0)
	cells = kept
	lines += cleared
	last_clear = cleared
	combo = combo + 1 if cleared > 0 else -1
	var multiplier := 1 + (lines - cleared) / 10
	last_bonus = [0, 100, 300, 500, 800][cleared] * multiplier
	if cleared == 4 and back_to_back: last_bonus += 400 * multiplier
	if cleared > 0:
		last_bonus += maxi(0, combo) * 50 * multiplier
		back_to_back = cleared == 4
	score += last_bonus
	_spawn()

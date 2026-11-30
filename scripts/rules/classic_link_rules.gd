class_name ClassicLinkRules
extends RefCounted

var width := 4
var height := 6
var cells: Array[int] = []
var selected := -1
var path: Array[Vector2i] = []
var won := false
var moves := 0
var rng := RandomNumberGenerator.new()

func start(level: int = 1) -> void:
	width = 4 if level < 4 else 6
	height = 6
	cells.clear()
	for i in range(width * height / 2):
		cells.append(i % mini(8, 3 + level) + 1)
		cells.append(i % mini(8, 3 + level) + 1)
	selected = -1
	moves = 0
	won = false
	shuffle_remaining()

func point(index: int) -> Vector2i:
	return Vector2i(index % width, index / width)

func empty(p: Vector2i, target: Vector2i) -> bool:
	if p.x < -1 or p.x > width or p.y < -1 or p.y > height: return false
	return p == target or p.x == -1 or p.x == width or p.y == -1 or p.y == height or cells[p.y * width + p.x] == 0

func connection(a: int, b: int) -> Array[Vector2i]:
	if a == b or a < 0 or b < 0 or a >= cells.size() or b >= cells.size() or cells[a] == 0 or cells[a] != cells[b]: return []
	var origin := point(a)
	var target := point(b)
	var dirs := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
	var queue: Array = [[origin, -1, 0, [origin]]]
	var seen := {}
	var cursor := 0
	while cursor < queue.size():
		var state: Array = queue[cursor]
		cursor += 1
		for d in range(4):
			var turns: int = state[2] + (0 if state[1] == -1 or state[1] == d else 1)
			if turns > 2: continue
			var p: Vector2i = state[0] + dirs[d]
			if not empty(p, target): continue
			var key := Vector3i(p.x, p.y, d)
			if seen.has(key) and seen[key] <= turns: continue
			seen[key] = turns
			var route: Array = state[3].duplicate()
			route.append(p)
			if p == target:
				var result: Array[Vector2i] = []
				result.assign(route)
				return result
			queue.append([p, d, turns, route])
	return []

func hint() -> Array[int]:
	for a in range(cells.size()):
		if cells[a] == 0: continue
		for b in range(a + 1, cells.size()):
			if not connection(a, b).is_empty(): return [a, b]
	return []

func select(index: int) -> bool:
	if won or index < 0 or index >= cells.size() or cells[index] == 0: return false
	path.clear()
	if selected == index:
		selected = -1
		return false
	path = connection(selected, index)
	if not path.is_empty():
		cells[selected] = 0
		cells[index] = 0
		selected = -1
		moves += 1
		won = cells.count(0) == cells.size()
		return true
	selected = index
	return false

func shuffle_remaining() -> void:
	var slots: Array[int] = []
	for i in range(cells.size()):
		if cells[i] != 0: slots.append(i)
	for j in range(slots.size() - 1, 0, -1):
		var k := rng.randi_range(0, j)
		var value := cells[slots[j]]
		cells[slots[j]] = cells[slots[k]]
		cells[slots[k]] = value
	selected = -1
	path.clear()
	# Guarantee a legal pair even on a sparse board: take two consecutive occupied
	# cells in the topmost occupied row (straight path), then swap a matching tile in.
	if slots.size() >= 2 and hint().is_empty():
		var a := slots[0]
		var b := slots[1]
		for candidate in slots.slice(2):
			if cells[candidate] == cells[a]:
				var value := cells[b]
				cells[b] = cells[candidate]
				cells[candidate] = value
				break

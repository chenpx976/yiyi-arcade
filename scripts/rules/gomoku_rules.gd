class_name GomokuRules
extends RefCounted

const SIZE := 15
const AXES := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]
var cells: Array[int] = []
var turn := 1
var winner := -1
var history: Array[int] = []
var winning_line: Array[int] = []

func start() -> void:
	cells.assign([])
	cells.resize(SIZE * SIZE)
	cells.fill(0)
	history.clear()
	winning_line.clear()
	turn = 1
	winner = -1

func play(index: int) -> bool:
	if winner != -1 or index < 0 or index >= cells.size() or cells[index] != 0:
		return false
	cells[index] = turn
	history.append(index)
	winning_line = line_at(index, turn)
	if winning_line.size() >= 5:
		winner = turn
	elif history.size() == cells.size():
		winner = 0
	turn = 3 - turn
	return true

func line_at(index: int, player: int) -> Array[int]:
	var origin := Vector2i(index % SIZE, index / SIZE)
	for axis in AXES:
		var result: Array[int] = [index]
		for sign_value in [-1, 1]:
			var point: Vector2i = origin + axis * sign_value
			while inside(point) and cells[point.y * SIZE + point.x] == player:
				result.append(point.y * SIZE + point.x)
				point += axis * sign_value
		if result.size() >= 5:
			return result
	return []

static func inside(point: Vector2i) -> bool:
	return point.x >= 0 and point.y >= 0 and point.x < SIZE and point.y < SIZE

func undo(count: int = 1) -> void:
	for _i in range(mini(count, history.size())):
		var index: int = history.pop_back()
		turn = cells[index]
		cells[index] = 0
	winner = -1
	winning_line.clear()

func candidates() -> Array[int]:
	if history.is_empty():
		return [112]
	var found: Dictionary = {}
	for index in history:
		var origin := Vector2i(index % SIZE, index / SIZE)
		for y in range(-2, 3):
			for x in range(-2, 3):
				var point := origin + Vector2i(x, y)
				var target := point.y * SIZE + point.x
				if inside(point) and cells[target] == 0:
					found[target] = true
	var result: Array[int] = []
	result.assign(found.keys())
	return result

func strength(index: int, player: int) -> float:
	var origin := Vector2i(index % SIZE, index / SIZE)
	var score := 0.0
	for axis in AXES:
		var count := 1
		var open_ends := 0
		for sign_value in [-1, 1]:
			var point: Vector2i = origin + axis * sign_value
			while inside(point) and cells[point.y * SIZE + point.x] == player:
				count += 1
				point += axis * sign_value
			if inside(point) and cells[point.y * SIZE + point.x] == 0:
				open_ends += 1
		if count >= 5:
			return 10000000.0
		if open_ends > 0:
			score += pow(12, count) * (4 if open_ends == 2 else 1)
	return score

func best_move(difficulty: int = 2) -> int:
	var choice := -1
	var best := -INF
	var ranked: Array[Dictionary] = []
	for index in candidates():
		var attack := strength(index, turn)
		var defense := strength(index, 3 - turn)
		var score := attack + defense * (0.35 if difficulty == 1 else 0.95)
		if attack >= 10000000:
			return index
		if defense >= 10000000:
			score += 1000000
		score -= Vector2(index % SIZE - 7, index / SIZE - 7).length() * 0.1
		ranked.append({"index": index, "score": score})
		if score > best:
			best = score
			choice = index
	if difficulty < 3 or best >= 1000000:
		return choice
	# Bounded two-ply search: punish moves that allow a strong immediate reply.
	ranked.sort_custom(func(a: Dictionary, b: Dictionary): return a.score > b.score)
	best = -INF
	for candidate in ranked.slice(0, 8):
		var index: int = candidate.index
		cells[index] = turn
		history.append(index)
		var reply := 0.0
		for response in candidates():
			reply = maxf(reply, strength(response, 3 - turn))
		history.pop_back()
		cells[index] = 0
		var value: float = candidate.score - reply * 1.1
		if value > best:
			best = value
			choice = index
	return choice

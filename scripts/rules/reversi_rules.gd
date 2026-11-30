class_name ReversiRules
extends RefCounted

const SIZE := 8
const DIRECTIONS := [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]
var cells: Array[int] = []
var turn := 1
var winner := -1
var history: Array[Dictionary] = []
var flipped: Array[int] = []
var passed := 0
var last_move := -1

func start() -> void:
	cells.resize(64)
	cells.fill(0)
	cells[27] = 2
	cells[36] = 2
	cells[28] = 1
	cells[35] = 1
	turn = 1
	winner = -1
	history.clear()
	flipped.clear()
	passed = 0
	last_move = -1

func captures(index: int, player: int) -> Array[int]:
	var result: Array[int] = []
	if index < 0 or index >= 64 or cells[index] != 0:
		return result
	var origin := Vector2i(index % 8, index / 8)
	for direction in DIRECTIONS:
		var line: Array[int] = []
		var point: Vector2i = origin + direction
		while point.x >= 0 and point.y >= 0 and point.x < 8 and point.y < 8:
			var target := point.y * 8 + point.x
			if cells[target] == 3 - player:
				line.append(target)
			elif cells[target] == player:
				result.append_array(line)
				break
			else:
				break
			point += direction
	return result

func legal_moves(player: int) -> Array[int]:
	var result: Array[int] = []
	for index in range(64):
		if not captures(index, player).is_empty():
			result.append(index)
	return result

func play(index: int) -> bool:
	if winner != -1:
		return false
	var changes := captures(index, turn)
	if changes.is_empty():
		return false
	history.append({"cells": cells.duplicate(), "turn": turn, "last_move": last_move})
	flipped = changes
	cells[index] = turn
	for target in changes:
		cells[target] = turn
	last_move = index
	passed = 0
	turn = 3 - turn
	if legal_moves(turn).is_empty():
		passed = turn
		turn = 3 - turn
		if legal_moves(turn).is_empty():
			var black := count(1)
			var white := count(2)
			winner = 0 if black == white else (1 if black > white else 2)
	return true

func count(player: int) -> int:
	return cells.count(player)

func undo(count_moves: int = 1) -> void:
	for _i in range(mini(count_moves, history.size())):
		var state: Dictionary = history.pop_back()
		cells.assign(state.cells)
		turn = state.turn
		last_move = state.last_move
	winner = -1
	passed = 0
	flipped.clear()

func best_move(depth: int = 3) -> int:
	var choice := -1
	var best := -INF
	var player := turn
	for index in legal_moves(player):
		var copy := clone()
		copy.play(index)
		var score := copy.search(depth - 1, player, -INF, INF)
		if score > best:
			best = score
			choice = index
	return choice

func clone() -> ReversiRules:
	var copy := ReversiRules.new()
	copy.cells = cells.duplicate()
	copy.turn = turn
	copy.winner = winner
	return copy

func search(depth: int, player: int, alpha: float, beta: float) -> float:
	if winner != -1:
		return 0 if winner == 0 else (10000 + count(player) if winner == player else -10000 - count(3 - player))
	if depth <= 0:
		return evaluate(player)
	var maximizing := turn == player
	var best := -INF if maximizing else INF
	for index in legal_moves(turn):
		var child := clone()
		child.play(index)
		var score := child.search(depth - 1, player, alpha, beta)
		best = maxf(best, score) if maximizing else minf(best, score)
		if maximizing:
			alpha = maxf(alpha, best)
		else:
			beta = minf(beta, best)
		if beta <= alpha:
			break
	return best

func evaluate(player: int) -> float:
	var result := float(count(player) - count(3 - player))
	for corner in [0, 7, 56, 63]:
		if cells[corner] != 0:
			result += 80 if cells[corner] == player else -80
		else:
			var x: int = corner % 8
			var y: int = corner / 8
			for target in [y * 8 + (1 if x == 0 else 6), (1 if y == 0 else 6) * 8 + x, (1 if y == 0 else 6) * 8 + (1 if x == 0 else 6)]:
				if cells[target] != 0:
					result += -20 if cells[target] == player else 20
	result += (legal_moves(player).size() - legal_moves(3 - player).size()) * 4
	return result

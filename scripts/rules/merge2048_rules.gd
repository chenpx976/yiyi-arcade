class_name Merge2048Rules
extends RefCounted

var cells: Array[int] = []
var score := 0
var reached_goal := false
var ended := false
var previous: Dictionary = {}
var motions: Array[Dictionary] = []
var spawned := -1
var rng := RandomNumberGenerator.new()

func start() -> void:
	rng.randomize()
	cells.resize(16)
	cells.fill(0)
	score = 0
	reached_goal = false
	ended = false
	previous.clear()
	motions.clear()
	spawn_tile()
	spawn_tile()

func spawn_tile() -> void:
	var empty: Array[int] = []
	for i in range(16):
		if cells[i] == 0:
			empty.append(i)
	if empty.is_empty():
		spawned = -1
		return
	spawned = empty[rng.randi_range(0, empty.size() - 1)]
	cells[spawned] = 2 if rng.randf() < 0.9 else 4

func move(direction: Vector2i) -> bool:
	if ended or abs(direction.x) + abs(direction.y) != 1:
		return false
	var before := {"cells": cells.duplicate(), "score": score, "goal": reached_goal, "rng": rng.state}
	var changed := false
	var result: Array[int] = []
	result.resize(16)
	result.fill(0)
	var earned := 0
	motions.clear()
	for line in range(4):
		var indices: Array[int] = []
		for offset in range(4):
			var x := (3 - offset if direction.x > 0 else offset) if direction.x != 0 else line
			var y := (3 - offset if direction.y > 0 else offset) if direction.y != 0 else line
			indices.append(y * 4 + x)
		var nonzero: Array[int] = []
		for index in indices:
			if cells[index] != 0:
				nonzero.append(index)
		var cursor := 0
		var target := 0
		while cursor < nonzero.size():
			var source := nonzero[cursor]
			var value := cells[source]
			motions.append({"from": source, "to": indices[target], "value": value})
			if cursor + 1 < nonzero.size() and cells[nonzero[cursor + 1]] == value:
				motions.append({"from": nonzero[cursor + 1], "to": indices[target], "value": value})
				value *= 2
				earned += value
				cursor += 1
			result[indices[target]] = value
			cursor += 1
			target += 1
	changed = result != cells
	if not changed:
		motions.clear()
		return false
	previous = before
	cells = result
	score += earned
	reached_goal = reached_goal or cells.max() >= 2048
	spawn_tile()
	ended = not has_moves()
	return true

func has_moves() -> bool:
	for i in range(16):
		if cells[i] == 0:
			return true
		if i % 4 < 3 and cells[i] == cells[i + 1]:
			return true
		if i < 12 and cells[i] == cells[i + 4]:
			return true
	return false

func undo() -> bool:
	if previous.is_empty():
		return false
	cells.assign(previous.cells)
	score = previous.score
	reached_goal = previous.goal
	rng.state = previous.rng
	ended = false
	motions.clear()
	spawned = -1
	previous.clear()
	return true

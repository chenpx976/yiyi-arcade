class_name ClassicSokobanRules
extends RefCounted

const WIDTH := 6
const MAPS := [
	["######", "#    #", "# @$ .", "#    #", "######", "######"],
	["######", "# .  #", "# $  #", "# @$.#", "#    #", "######"],
	["######", "# . .#", "# $$ #", "#  @ #", "#    #", "######"],
	["######", "#  . #", "#  $ #", "# .$ #", "# @  #", "######"],
	["######", "#. . #", "# $  #", "#  $ #", "# @  #", "######"],
	["######", "# .. #", "#  $ #", "# $  #", "# @  #", "######"],
	["######", "#. . #", "# $$ #", "# $ .#", "# @  #", "######"],
	["######", "# ...#", "# $$ #", "#  $ #", "# @  #", "######"]
]
var walls: Array[int] = []
var goals: Array[int] = []
var boxes: Array[int] = []
var player := 0
var moves := 0
var won := false
var history: Array[Dictionary] = []

func start(level: int = 1) -> void:
	walls.clear()
	goals.clear()
	boxes.clear()
	history.clear()
	moves = 0
	won = false
	var rows: Array = MAPS[(level - 1) % MAPS.size()]
	for y in range(6):
		for x in range(6):
			var symbol: String = rows[y][x]
			var i := y * WIDTH + x
			if symbol == "#": walls.append(i)
			if symbol == ".": goals.append(i)
			if symbol == "$": boxes.append(i)
			if symbol == "@": player = i

func neighbor(index: int, direction: Vector2i) -> int:
	var p := Vector2i(index % WIDTH, index / WIDTH) + direction
	if p.x < 0 or p.x >= WIDTH or p.y < 0 or p.y >= 6: return -1
	return p.y * WIDTH + p.x

func move(direction: Vector2i) -> bool:
	if won or direction not in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]: return false
	var next := neighbor(player, direction)
	if next < 0 or next in walls: return false
	var beyond := neighbor(next, direction)
	if next in boxes and (beyond < 0 or beyond in walls or beyond in boxes): return false
	history.append({"player": player, "boxes": boxes.duplicate(), "moves": moves})
	if next in boxes: boxes[boxes.find(next)] = beyond
	player = next
	moves += 1
	won = true
	for box in boxes:
		if box not in goals: won = false
	return true

func undo() -> bool:
	if history.is_empty(): return false
	var previous: Dictionary = history.pop_back()
	player = previous.player
	boxes.assign(previous.boxes)
	moves = previous.moves
	won = false
	return true

func deadlocked() -> bool:
	for box in boxes:
		if box in goals: continue
		var horizontal := neighbor(box, Vector2i.LEFT) in walls or neighbor(box, Vector2i.RIGHT) in walls
		var vertical := neighbor(box, Vector2i.UP) in walls or neighbor(box, Vector2i.DOWN) in walls
		if horizontal and vertical: return true
	return false

func hint() -> Vector2i:
	# Bounded breadth-first search over the small authored boards. No scene nodes
	# or timers are involved; the actual player state remains untouched.
	var ordered := boxes.duplicate()
	ordered.sort()
	var queue: Array = [[player, ordered, Vector2i.ZERO]]
	var seen := {str([player, ordered]): true}
	var cursor := 0
	while cursor < queue.size() and cursor < 20000:
		var state: Array = queue[cursor]
		cursor += 1
		for direction in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
			var next := neighbor(state[0], direction)
			if next < 0 or next in walls: continue
			var crates: Array = state[1].duplicate()
			if next in crates:
				var beyond := neighbor(next, direction)
				if beyond < 0 or beyond in walls or beyond in crates: continue
				crates[crates.find(next)] = beyond
				crates.sort()
			var key := str([next, crates])
			if seen.has(key): continue
			seen[key] = true
			var first: Vector2i = direction if state[2] == Vector2i.ZERO else state[2]
			var solved := true
			for crate in crates:
				if crate not in goals: solved = false
			if solved: return first
			queue.append([next, crates, first])
	return Vector2i.ZERO

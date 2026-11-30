class_name TapMatchRules
extends RefCounted

var tiles: Array[Dictionary] = []
var tray: Array[int] = []
var snapshots: Array[Dictionary] = []
var score := 0
var ended := false
var won := false
var level := 1
var undos := 3
var shuffles := 2
var solution: Array[int] = []

func start(next_level: int = 1) -> void:
	level = clampi(next_level, 1, 4)
	tiles.clear()
	tray.clear()
	snapshots.clear()
	score = 0
	ended = false
	won = false
	undos = 3 if level <= 2 else 2
	shuffles = 2 if level <= 2 else 1
	var columns := 4 if level == 1 else (6 if level == 4 else 5)
	# 16 + 9 + 4 + 1 = 30, or 25 + 16 + 9 + 4 = 54 tiles.
	var unit := minf(0.90 / (columns + 0.5), 0.76 / columns)
	for layer in range(5 if level == 4 else 4):
		var n := columns - layer
		for y in range(n):
			for x in range(n):
				var position := Vector2(0.1, 0.03) + (Vector2(x, y) + Vector2.ONE * layer * 0.5) * unit
				tiles.append({"rect": Rect2(position, Vector2.ONE * unit * 0.94), "layer": layer, "type": 0, "removed": false})
	var roster := MonsterCatalog.sample(5 if level == 1 else 8)
	var types: Array[int] = []
	for group in range(tiles.size() / 3):
		for _i in range(3):
			types.append(roster[group % roster.size()])
	assign_solvable(types)

func available(index: int) -> bool:
	if index < 0 or index >= tiles.size() or tiles[index].removed:
		return false
	var tile: Dictionary = tiles[index]
	for other in tiles:
		if not other.removed and other.layer > tile.layer and other.rect.intersects(tile.rect):
			return false
	return true

func assign_solvable(types: Array[int]) -> void:
	var removed: Array[bool] = []
	for tile in tiles:
		removed.append(tile.removed)
	solution.clear()
	while solution.size() < types.size():
		var exposed: Array[int] = []
		for i in range(tiles.size()):
			if available(i):
				exposed.append(i)
		if exposed.is_empty():
			break
		var index: int = exposed.pick_random()
		tiles[index].type = types[solution.size()]
		tiles[index].removed = true
		solution.append(index)
	for i in range(tiles.size()):
		tiles[i].removed = removed[i]

func select(index: int) -> bool:
	if ended or not available(index):
		return false
	var removed: Array[bool] = []
	for tile in tiles:
		removed.append(tile.removed)
	snapshots.append({"removed": removed, "tray": tray.duplicate(), "score": score})
	if snapshots.size() > 3:
		snapshots.pop_front()
	tiles[index].removed = true
	var kind: int = tiles[index].type
	var insertion := tray.rfind(kind) + 1
	tray.insert(insertion if insertion > 0 else tray.size(), kind)
	if tray.count(kind) == 3:
		for _i in range(3):
			tray.erase(kind)
		score += 100
	var remaining := 0
	for tile in tiles:
		if not tile.removed:
			remaining += 1
	won = remaining == 0 and tray.is_empty()
	ended = won or tray.size() >= 7
	return true

func undo() -> bool:
	if undos <= 0 or snapshots.is_empty():
		return false
	var snapshot: Dictionary = snapshots.pop_back()
	for i in range(tiles.size()):
		tiles[i].removed = snapshot.removed[i]
	tray.assign(snapshot.tray)
	score = snapshot.score
	ended = false
	won = false
	undos -= 1
	return true

func shuffle_remaining() -> bool:
	if ended or shuffles <= 0:
		return false
	# Six different tray tiles cannot be rescued by changing board order alone.
	if tray.size() == 6 and tray.all(func(kind: int): return tray.count(kind) == 1):
		return false
	var counts := {}
	for tile in tiles:
		if not tile.removed:
			counts[tile.type] = counts.get(tile.type, 0) + 1
	var types: Array[int] = []
	# Complete the existing tray first, then make groups of three.
	var pending := counts.keys()
	pending.sort_custom(func(a: int, b: int): return tray.count(a) > tray.count(b))
	for kind in pending:
		var needed := posmod(3 - tray.count(kind), 3)
		for _i in range(needed):
			types.append(kind)
			counts[kind] -= 1
	var groups: Array[int] = []
	for kind in counts.keys():
		for _i in range(counts[kind] / 3):
			groups.append(kind)
	groups.shuffle()
	for kind in groups:
		for _i in range(3):
			types.append(kind)
	assign_solvable(types)
	shuffles -= 1
	snapshots.clear()
	return true

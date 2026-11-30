class_name JigsawRules
extends RefCounted

var dimension := 3
var placed: Array[int] = []
# Each board slot holds a piece ID; a piece's ID is its completed location.
var order: Array[int] = []
var moves := 0

func start(n: int = 3) -> void:
	dimension = clampi(n, 3, 5)
	placed.clear()
	order.clear()
	moves = 0
	for i in range(dimension * dimension): order.append(i)
	order.shuffle()
	# Remove fixed points without changing the permutation, so every tile is playable.
	for i in range(order.size()):
		if order[i] == i:
			var other := (i + 1) % order.size()
			var temp := order[i]
			order[i] = order[other]
			order[other] = temp

func drop(piece: int, target: int) -> bool:
	if piece < 0 or piece >= order.size() or target < 0 or target >= order.size(): return false
	var source := order.find(piece)
	if source == target or piece in placed or order[target] in placed: return false
	order[source] = order[target]
	order[target] = piece
	moves += 1
	placed.clear()
	for i in range(order.size()):
		if order[i] == i: placed.append(i)
	return true

func remaining() -> Array[int]:
	var result: Array[int] = []
	for piece in order:
		if piece not in placed: result.append(piece)
	return result

func complete() -> bool:
	return placed.size() == dimension * dimension

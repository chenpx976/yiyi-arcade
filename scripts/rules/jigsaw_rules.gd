class_name JigsawRules
extends RefCounted

var dimension := 3
var placed: Array[int] = []
var order: Array[int] = []
var moves := 0

func start(n: int = 3) -> void:
	dimension = n
	placed.clear()
	order.clear()
	moves = 0
	for i in range(n * n):
		order.append(i)
	order.shuffle()

func drop(piece: int, target: int) -> bool:
	if piece < 0 or piece >= dimension * dimension or piece in placed:
		return false
	moves += 1
	if piece != target:
		return false
	placed.append(piece)
	return true

func remaining() -> Array[int]:
	var result: Array[int] = []
	for piece in order:
		if piece not in placed:
			result.append(piece)
	return result

func complete() -> bool:
	return placed.size() == dimension * dimension

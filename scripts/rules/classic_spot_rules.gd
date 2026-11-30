class_name ClassicSpotRules
extends RefCounted

var base: Array[int] = []
var changed: Array[int] = []
var differences: Array[int] = []
var found: Array[int] = []
var won := false
var rng := RandomNumberGenerator.new()

func start(level: int = 1) -> void:
	base.clear()
	changed.clear()
	differences.clear()
	found.clear()
	won = false
	for i in range(12): base.append(rng.randi_range(0, 7))
	changed.assign(base)
	var pool: Array[int] = []
	pool.assign(range(12))
	for _i in range(mini(6, 2 + level)):
		var pick := rng.randi_range(0, pool.size() - 1)
		var index := pool[pick]
		pool.remove_at(pick)
		differences.append(index)
		changed[index] = (base[index] + rng.randi_range(1, 7)) % 8

func select(index: int) -> bool:
	if won or index not in differences or index in found: return false
	found.append(index)
	won = found.size() == differences.size()
	return true

func hint() -> int:
	for index in differences:
		if index not in found: return index
	return -1

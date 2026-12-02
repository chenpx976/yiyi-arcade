class_name ClassicMinesRules
extends RefCounted

var width := 5
var height := 5
var mine_count := 3
var mines: Array[int] = []
var opened: Array[int] = []
var flags: Array[int] = []
var started := false
var ended := false
var won := false
var rng := RandomNumberGenerator.new()

func start(level: int = 1) -> void:
	width = 9 if level <= 1 else 16
	height = width
	mine_count = 10 if level <= 1 else 40
	rng.randomize()
	mines.clear()
	opened.clear()
	flags.clear()
	started = false
	ended = false
	won = false

func neighbors(index: int) -> Array[int]:
	var result: Array[int] = []
	for y in range(maxi(0, index / width - 1), mini(height, index / width + 2)):
		for x in range(maxi(0, index % width - 1), mini(width, index % width + 2)):
			if y * width + x != index: result.append(y * width + x)
	return result

func count(index: int) -> int:
	var total := 0
	for n in neighbors(index):
		if n in mines: total += 1
	return total

func flag(index: int) -> bool:
	if ended or index < 0 or index >= width * height or index in opened: return false
	if index in flags: flags.erase(index)
	elif flags.size() < mine_count: flags.append(index)
	else: return false
	return true

func reveal(index: int) -> bool:
	if ended or index < 0 or index >= width * height or index in flags or index in opened: return false
	if not started:
		var safe := neighbors(index)
		safe.append(index)
		var available: Array[int] = []
		for i in range(width * height):
			if i not in safe: available.append(i)
		for _i in range(mine_count):
			var pick := rng.randi_range(0, available.size() - 1)
			mines.append(available[pick])
			available.remove_at(pick)
		started = true
	if index in mines:
		opened.append(index)
		ended = true
		return true
	var queue: Array[int] = [index]
	while not queue.is_empty():
		var current: int = queue.pop_back()
		if current in opened or current in flags: continue
		opened.append(current)
		if count(current) == 0:
			for n in neighbors(current):
				if n not in opened and n not in mines: queue.append(n)
	won = opened.size() == width * height - mine_count
	ended = won
	return true

func hint() -> int:
	if not started: return width * (height / 2) + width / 2
	# Hints explicitly reveal one safe square; no pretending it is a logical deduction.
	for i in range(width * height):
		if i not in mines and i not in opened and i not in flags: return i
	return -1

func chord(index: int) -> bool:
	if ended or index not in opened or count(index) == 0: return false
	var marked := 0
	for n in neighbors(index):
		if n in flags: marked += 1
	if marked != count(index): return false
	var changed := false
	for n in neighbors(index):
		if ended: break
		changed = reveal(n) or changed
	return changed

# Uses only visible numbers and player flags; never inspects hidden cells.
func explain_number(index: int) -> String:
	if index not in opened: return LocaleText.text("先翻开一格，观察周围数字")
	var marked := 0
	for n in neighbors(index):
		if n in flags: marked += 1
	var number := count(index)
	if number == 0: return LocaleText.text("空白格周围没有雷，已自动展开")
	if marked != number:
		return LocaleText.text("数字 %d：周围需 %d 面旗，现有 %d 面；位置仍需你判断") % [number, number, marked]
	return LocaleText.text("旗数匹配，连开周围未标旗格；旗错仍会触雷")

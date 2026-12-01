class_name ClassicBubbleRules
extends RefCounted

const COLS := 8
const ROWS := 11
const RADIUS := 20.0
const ORIGIN := Vector2(40, 30)
const LAUNCH := Vector2(200, 438)
# Hand-authored silhouettes: bridges, narrow necks and open bank-shot lanes.
const LEVELS := [
	["初潮 · 同色桥", "清空泡泡，试着切断同色桥梁", 8, ["11223300", "01122300", "00112000"], []],
	["珊瑚 · 双翼", "清空双翼，优先消除上方连接", 9, ["11000330", "12100330", "02200320", "02200330"], []],
	["信标 · 救援", "让两颗金环信标消除或掉落", 10, ["11223311", "01103310", "02200320", "02300320", "00300300"], [34, 37]],
	["回声 · 侧廊", "利用侧墙，从两侧拆开拱门", 11, ["00112200", "00113200", "01103300", "01200320", "02200330"], []],
	["海峡 · 三座桥", "救出三颗信标，留意下一颗颜色", 12, ["11223311", "11023010", "21023010", "22033020", "02003020"], [0, 3, 6]],
	["深蓝 · 错层", "清空阶梯，保留侧面的反弹通道", 13, ["11223311", "01123310", "00112330", "00012230", "00001220", "00000110"], []],
	["潮汐 · 悬岛", "找出连接点，救出四颗信标", 14, ["12312312", "01003010", "11223310", "12123320", "02203320", "00200300"], [0, 2, 4, 6]],
	["极光 · 核心", "解开层叠拱桥，救出核心信标", 16, ["12312312", "11223310", "22113320", "01103300", "02203300", "02101300", "00111000"], [2, 3, 4]]
]
var launch := LAUNCH
var cells: Array[int] = []
var current := 1
var upcoming := 1
var ball := LAUNCH
var velocity := Vector2.ZERO
var flying := false
var score := 0
var misses := 0
var ended := false
var won := false
var rng := RandomNumberGenerator.new()
var level := 1
var shots_left := 16
var shots_used := 0
var targets: Array[int] = []
var rescued := 0
var target_total := 0
var last_pop: Array[Dictionary] = []
var last_drop: Array[Dictionary] = []
var last_slot := -1
var serial := 0
var shot_path := PackedVector2Array()
var path_segment := 0
var planned_slot := -1
var bank_count := 0
var campaign := false

func start(selected: int = 1) -> void:
	level = clampi(selected, 1, LEVELS.size())
	cells.resize(COLS * ROWS)
	cells.fill(0)
	var design: Array = LEVELS[level - 1]
	for y in range(design[3].size()):
		for x in range(COLS): cells[y * COLS + x] = int(design[3][y][x])
	targets.assign(design[4])
	# Target indices must be occupied; data is also covered by the level audit.
	target_total = targets.size()
	rescued = 0
	shots_left = design[2]
	shots_used = 0
	score = 0
	misses = 0
	ended = false
	won = false
	flying = false
	ball = launch
	last_pop.clear()
	last_drop.clear()
	shot_path.clear()
	last_slot = -1
	serial = 0
	rng.seed = 9173 + level * 109
	current = _color()
	upcoming = _color()

func center(index: int) -> Vector2:
	var y := index / COLS
	return ORIGIN + Vector2((index % COLS) * 40 + (y % 2) * 20, y * 34.641016)

func neighbors(index: int) -> Array[int]:
	var result: Array[int] = []
	var x := index % COLS
	var y := index / COLS
	for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(1 if y % 2 else -1, -1), Vector2i(1 if y % 2 else -1, 1)]:
		var p: Vector2i = Vector2i(x, y) + d
		if p.x >= 0 and p.x < COLS and p.y >= 0 and p.y < ROWS: result.append(p.y * COLS + p.x)
	return result

func _color() -> int:
	var colors: Array[int] = []
	for color in cells:
		if color > 0 and color not in colors: colors.append(color)
	return colors[rng.randi_range(0, colors.size() - 1)] if not colors.is_empty() else 1

func direction_to(target: Vector2) -> Vector2:
	var direction := target - launch
	direction.y = minf(-50, direction.y)
	direction = direction.normalized()
	if direction.y > -0.25: direction = Vector2(signf(direction.x) * sqrt(0.9375), -0.25)
	return direction

# Analytic swept-circle intersections. The preview and projectile use this SAME route.
func trace(target: Vector2) -> Dictionary:
	var p := launch
	var d := direction_to(target)
	var points := PackedVector2Array([p])
	for bounce in range(12):
		var distance := (ORIGIN.y - p.y) / d.y
		var hit := -1
		var wall := false
		if absf(d.x) > 0.00001:
			var wall_distance := ((380.0 if d.x > 0 else 20.0) - p.x) / d.x
			if wall_distance < distance:
				distance = wall_distance
				wall = true
		for i in range(cells.size()):
			if cells[i] == 0: continue
			var relative := p - center(i)
			var b := relative.dot(d)
			var discriminant := b * b - (relative.length_squared() - 1600.0)
			if discriminant < 0: continue
			var t := -b - sqrt(discriminant)
			if t >= -0.001 and t < distance:
				distance = maxf(0, t)
				hit = i
				wall = false
		p += d * distance
		points.append(p)
		if wall:
			d.x = -d.x
			continue
		var slots: Array[int] = []
		if hit >= 0: slots = neighbors(hit)
		if hit < 0:
			for x in range(COLS): slots.append(x)
		var best := -1
		var nearest := INF
		for slot in slots:
			var dist := p.distance_squared_to(center(slot))
			# Never snap to the hidden far side of the collision.
			if cells[slot] == 0 and dist < nearest and (center(slot) - p).dot(d) < 22.0:
				nearest = dist
				best = slot
		return {"points": points, "slot": best, "banks": bounce}
	return {"points": points, "slot": -1, "banks": 12}

func shoot(target: Vector2) -> bool:
	if flying or ended or shots_left <= 0: return false
	var route := trace(target)
	shot_path = route.points
	planned_slot = route.slot
	bank_count = route.banks
	path_segment = 1
	ball = launch
	velocity = direction_to(target) * 850
	flying = true
	shots_left -= 1
	shots_used += 1
	return true

func step(delta: float) -> void:
	if not flying or ended: return
	var distance := maxf(0, delta) * 850.0
	while flying and distance > 0:
		var destination := shot_path[path_segment]
		var remaining := ball.distance_to(destination)
		if distance < remaining:
			ball = ball.move_toward(destination, distance)
			return
		ball = destination
		distance -= remaining
		path_segment += 1
		if path_segment >= shot_path.size():
			flying = false
			if planned_slot < 0: ended = true
			else: place(planned_slot)

func connected(seed_index: int, color: int) -> Array[int]:
	var result: Array[int] = [seed_index]
	var cursor := 0
	while cursor < result.size():
		for n in neighbors(result[cursor]):
			if cells[n] > 0 and (color == 0 or cells[n] == color) and n not in result: result.append(n)
		cursor += 1
	return result

func _remove(index: int, dropped: bool) -> void:
	var entry := {"index": index, "color": cells[index], "target": index in targets}
	if dropped: last_drop.append(entry)
	else: last_pop.append(entry)
	if index in targets:
		targets.erase(index)
		rescued += 1
	cells[index] = 0

func place(index: int) -> void:
	if ended or index < 0 or index >= cells.size() or cells[index] != 0: return
	last_pop.clear()
	last_drop.clear()
	last_slot = index
	serial += 1
	cells[index] = current
	var group := connected(index, current)
	if group.size() >= 3:
		for i in group: _remove(i, false)
		score += group.size() * 10
		var anchored: Array[int] = []
		for top in range(COLS):
			if cells[top] > 0 and top not in anchored: anchored.append_array(connected(top, 0))
		for i in range(cells.size()):
			if cells[i] > 0 and i not in anchored:
				_remove(i, true)
				score += 20
		misses = 0
	else: misses += 1
	won = cells.count(0) == cells.size() or (campaign and target_total > 0 and targets.is_empty())
	# Legacy endurance callers retain their five-miss ceiling. Campaign uses finite ammo.
	if not campaign and not won and misses >= 5:
		for i in range(cells.size() - 1, -1, -1):
			if i >= cells.size() - COLS * 2 and cells[i] > 0: ended = true
			cells[i] = cells[i - COLS * 2] if i >= COLS * 2 else 0
		for i in range(COLS * 2): cells[i] = _color()
		misses = 0
	for i in range(COLS * 9, cells.size()):
		if cells[i] > 0: ended = true
	ended = ended or won or (campaign and shots_left <= 0)
	current = upcoming if upcoming in cells else _color()
	upcoming = _color()
	ball = launch

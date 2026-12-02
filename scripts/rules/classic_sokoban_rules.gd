class_name ClassicSokobanRules
extends RefCounted

# Authored layouts, never generated. The last four introduce pillars, detours,
# shared working space and four-crate ordering. See redesign validation report.
const WIDTH := 6 # Compatibility with the retired ClassicBoard.
const MAPS := [
	["######", "#    #", "# @$.#", "#    #", "######", "######"],
	["######", "# .  #", "# $@ #", "#  $ #", "#  . #", "######"],
	["#######", "#     #", "# .$. #", "#  $  #", "#  @  #", "#######"],
	["#######", "# .   #", "# $ # #", "#   $ #", "# @ . #", "#######"],
	["#######", "# . . #", "# #   #", "# $ $ #", "#   @ #", "#######"],
	["#######", "# ..  #", "#  #  #", "# $$  #", "#   @ #", "#######"],
	["#######", "# . . #", "#  $  #", "# #$  #", "#  $ .#", "# @   #", "#######"],
	["#######", "# ... #", "#  #  #", "# $$$ #", "#     #", "#  @  #", "#######"],
	["#######", "#  .  #", "#  #  #", "# $$ .#", "#  $  #", "# . @ #", "#######"],
	["#######", "# . . #", "#  #  #", "# $ $ #", "#  $  #", "# . @ #", "#######"],
	["#######", "#.   .#", "# $#$ #", "#     #", "# $ $ #", "#. @ .#", "#######"],
	["########", "#  ..  #", "#  ##  #", "# $  $ #", "#  $$  #", "# .  . #", "#  @   #", "########"]
]
const TITLES := ["第一份订单", "转身的空间", "先后顺序", "绕到背后", "向外再向内", "留出通道", "三箱协作", "紧凑仓库", "绕柱而行", "共享通道", "四角配送", "中央调度"]
const LESSONS := ["推入金色泊位，让木箱亮起绿灯。", "站到箱子背后，再决定推的方向。", "不要让一个箱子挡住另一个。", "绕路也是解题的一部分。", "贴墙前，先想好下一步。", "完成一个目标前，看看是否挡路。", "三个箱子，共用一片转身空间。", "目标之间也需要搬运通道。", "柱子把路线分开，先规划站位。", "留住绕柱的路线。", "四个角落，需要四条配送路线。", "先处理里面，再安排外面的箱子。"]
const OPTIMAL_PUSHES := [1, 2, 3, 4, 6, 6, 7, 8, 7, 6, 8, 10]
const CHAPTERS := ["站位学徒", "通道能手", "调度大师"]

static func rating(level: int, count: int) -> int:
	var target: int = OPTIMAL_PUSHES[clampi(level - 1, 0, 11)]
	return 3 if count <= target else (2 if count <= target + maxi(2, target / 2) else 1)

# Explain the first push of a solver route without executing it on the live board.
func teaching_hint(path: String) -> Dictionary:
	var cell := player
	var steps := 0
	for digit in path:
		var direction := DIRS[int(digit)]
		var next := neighbor(cell, direction)
		if next in boxes:
			var target := neighbor(next, direction)
			var reason := LocaleText.text("把箱子送入泊位。") if target in goals else LocaleText.text("先调整箱子位置，留出后续路线。")
			return {"box": next, "stand": cell, "text": (LocaleText.text("先走到金圈站位，再推亮框箱子。") if steps > 0 else LocaleText.text("你已站好，沿箭头推亮框箱子。")) + reason}
		cell = next
		steps += 1
	return {}

const DIRS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
var width := 6
var height := 6
var walls: Array[int] = []
var goals: Array[int] = []
var boxes: Array[int] = []
var dead_squares: Array[int] = []
var player := 0
var moves := 0
var pushes := 0
var won := false
var history: Array[Dictionary] = []

func start(level: int = 1) -> void:
	load_rows(MAPS[clampi(level - 1, 0, MAPS.size() - 1)])

func load_rows(rows: Array) -> void:
	width = rows[0].length()
	height = rows.size()
	walls.clear()
	goals.clear()
	boxes.clear()
	history.clear()
	moves = 0
	pushes = 0
	won = false
	for y in range(height):
		for x in range(width):
			var symbol: String = rows[y][x]
			var i := y * width + x
			if symbol == "#": walls.append(i)
			if symbol in [".", "*", "+"]: goals.append(i)
			if symbol in ["$", "*"]: boxes.append(i)
			if symbol in ["@", "+"]: player = i
	_compute_dead_squares()

func neighbor(index: int, direction: Vector2i) -> int:
	var p := Vector2i(index % width, index / width) + direction
	if p.x < 0 or p.x >= width or p.y < 0 or p.y >= height: return -1
	return p.y * width + p.x

func blocked(cell: int) -> bool:
	return cell < 0 or cell in walls

func move(direction: Vector2i) -> bool:
	if won or direction not in DIRS: return false
	var next := neighbor(player, direction)
	if blocked(next): return false
	var beyond := neighbor(next, direction)
	if next in boxes and (blocked(beyond) or beyond in boxes): return false
	history.append({"player": player, "boxes": boxes.duplicate(), "moves": moves, "pushes": pushes})
	if next in boxes:
		boxes[boxes.find(next)] = beyond
		pushes += 1
	player = next
	moves += 1
	won = solved(boxes)
	return true

func solved(crates: Array) -> bool:
	if crates.is_empty(): return false
	for box in crates:
		if box not in goals: return false
	return true

func undo() -> bool:
	if history.is_empty(): return false
	var previous: Dictionary = history.pop_back()
	player = previous.player
	boxes.assign(previous.boxes)
	moves = previous.moves
	pushes = previous.pushes
	won = false
	return true

# Reverse-pull reachability is analysis only: gameplay never permits pulling.
# Any square not reachable from any goal is a proven static dead square.
func _compute_dead_squares() -> void:
	var reachable := goals.duplicate()
	var cursor := 0
	while cursor < reachable.size():
		var cell: int = reachable[cursor]
		cursor += 1
		for d in DIRS:
			var previous := neighbor(cell, -d)
			if blocked(previous) or blocked(neighbor(previous, -d)): continue
			if previous not in reachable: reachable.append(previous)
	dead_squares.clear()
	for cell in range(width * height):
		if cell not in walls and cell not in reachable: dead_squares.append(cell)

func deadlocked(crates: Array = boxes) -> bool:
	for box in crates:
		if box in dead_squares: return true
		# Frozen 2x2 blocks of walls/crates are also sound deadlock evidence.
		for corner in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.UP, Vector2i(-1, -1)]:
			var p: Vector2i = Vector2i(box % width, box / width) + corner
			var frozen := true
			var off_goal := false
			for offset in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
				var c: Vector2i = p + offset
				var cell: int = c.y * width + c.x
				if cell not in walls and cell not in crates: frozen = false
				if cell in crates and cell not in goals: off_goal = true
			if frozen and off_goal: return true
	return false

func walking_paths(from: int, crates: Array) -> Dictionary:
	var paths := {from: ""}
	var queue: Array[int] = [from]
	var cursor := 0
	while cursor < queue.size():
		var cell := queue[cursor]
		cursor += 1
		for i in range(4):
			var next := neighbor(cell, DIRS[i])
			if blocked(next) or next in crates or paths.has(next): continue
			paths[next] = paths[cell] + str(i)
			queue.append(next)
	return paths

func state_key(crates: Array, paths: Dictionary) -> String:
	var sorted := crates.duplicate()
	sorted.sort()
	var reachable: Array = paths.keys()
	reachable.sort()
	return str(sorted) + ":" + str(reachable[0])

# Push-space BFS: visits equivalent player positions once, preserving a full
# legal walking route. Returns exhausted separately from bounded search.
func begin_solve(limit: int = 40000) -> Dictionary:
	var initial := walking_paths(player, boxes)
	return {"queue": [[player, boxes.duplicate(), ""]], "seen": {state_key(boxes, initial): true}, "cursor": 0, "limit": limit}

# Incremental work also runs on the project's single-threaded Web export.
# Limit each frame by both visited states and elapsed microseconds.
func step_solve(job: Dictionary, batch: int = 8, budget_usec: int = 2500) -> Dictionary:
	if solved(boxes): return {"status": "solved", "path": "", "visited": 0}
	var deadline := Time.get_ticks_usec() + budget_usec
	var processed := 0
	while job.cursor < job.queue.size() and job.cursor < job.limit:
		if processed >= batch or (processed > 0 and Time.get_ticks_usec() >= deadline):
			return {"status": "searching", "path": "", "visited": job.cursor}
		var state: Array = job.queue[job.cursor]
		job.cursor += 1
		processed += 1
		var paths := walking_paths(state[0], state[1])
		for box: int in state[1]:
			for i in range(4):
				var stand := neighbor(box, -DIRS[i])
				var target := neighbor(box, DIRS[i])
				if not paths.has(stand) or blocked(target) or target in state[1]: continue
				var crates: Array = state[1].duplicate()
				crates[crates.find(box)] = target
				if deadlocked(crates): continue
				var route: String = state[2] + paths[stand] + str(i)
				if solved(crates): return {"status": "solved", "path": route, "visited": job.cursor}
				var key := state_key(crates, walking_paths(box, crates))
				if job.seen.has(key): continue
				job.seen[key] = true
				job.queue.append([box, crates, route])
	return {"status": "limit" if job.cursor < job.queue.size() else "impossible", "path": "", "visited": job.cursor}

func solve(limit: int = 40000) -> Dictionary:
	var job := begin_solve(limit)
	var result := step_solve(job)
	while result.status == "searching": result = step_solve(job)
	return result

func hint() -> Vector2i:
	var result := solve()
	return DIRS[int(result.path[0])] if not result.path.is_empty() else Vector2i.ZERO

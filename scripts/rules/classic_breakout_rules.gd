class_name ClassicBreakoutRules
extends RefCounted

const BALL_RADIUS := 7.0
const NAMES := ["初光航道", "双翼", "钻石核心", "回廊", "爆破花园", "城门", "星环", "终点阵列"]
const MAPS := [
 ["..1111..", ".111111.", "11111111", ".11..11."],
 ["11....11", "121..121", ".122221.", "..1111..", "1......1"],
 ["...22...", "..2112..", ".213312.", "21333312", ".211112.", "..2112.."],
 ["11111111", "2..SS..2", "2..11..2", "2..33..2", "111..111"],
 ["13113113", ".22..22.", "11311311", ".22..22.", "31131131"],
 ["22222222", "21.33.12", "21.SS.12", "21....12", "11....11"],
 ["..2222..", ".21..12.", "21.33.12", "21.SS.12", ".21..12.", "..2222.."],
 ["23222232", "11.SS.11", "22111122", ".13..31.", "12.SS.21", "211..112"]]
var bricks: Array[Rect2] = []
var colors: Array[int] = []
var hp: Array[int] = []
var kinds: Array[int] = []
var ball := Vector2(200, 420)
var velocity := Vector2.ZERO
var paddle := 200.0
var target := 200.0
var lives := 3
var score := 0
var flying := false
var ended := false
var won := false
var speed := 270.0
var level := 1
var combo := 0
var destroyed := 0
var wide_time := 0.0
var slow_time := 0.0
var shield := false
var drops: Array[Dictionary] = []
var events: Array[Dictionary] = []
var quiet_time := 0.0
var recalled := false
var precision_launch := false
const LESSONS := ["清空普通砖 · 球拍两端改变方向", "装甲有两格 · 击中两次才会碎", "瞄准橙色爆破砖 · 一击带走邻砖", "钢墙不可消除 · 从两侧绕过去", "串起爆破 · 用球拍接住道具", "利用两翼空隙 · 打进城门内部", "变换击球位置 · 打破循环路线", "组合全部技巧 · 清空终点阵列"]

func start(chosen: int = 1) -> void:
	level = clampi(chosen, 1, 8)
	bricks.clear(); colors.clear(); hp.clear(); kinds.clear(); drops.clear(); events.clear()
	var map: Array = MAPS[level - 1]
	for y in range(map.size()):
		for x in range(8):
			var mark: String = map[y][x]
			if mark == ".": continue
			bricks.append(Rect2(12 + x * 47.5, 48 + y * 30, 43.5, 23))
			var kind := 4 if mark == "S" else int(mark)
			kinds.append(kind)
			hp.append(2 if kind == 2 else 1)
			colors.append((x + y) % 4)
	paddle = 200; target = 200; lives = 3; score = 0; combo = 0; destroyed = 0
	ball = Vector2(paddle, 420); velocity = Vector2.ZERO
	flying = false; ended = false; won = false
	wide_time = 0; slow_time = 0; shield = false
	speed = 235 + (level - 1) * 10
	quiet_time = 0; recalled = false; precision_launch = false

func half_width() -> float:
	return 62.0 if wide_time > 0 else 43.0

func aim(x: float) -> void:
	target = clampf(x, half_width(), 400 - half_width())
	if not flying:
		paddle = target
		ball.x = paddle

func launch() -> void:
	if ended or flying: return
	flying = true
	if lives < 3: slow_time = maxf(slow_time, 5)
	velocity = launch_direction() * current_speed()
	events.append({"type": "launch", "pos": ball})

func current_speed() -> float:
	return minf(360, speed + destroyed * 1.2) * (0.76 if slow_time > 0 else 1.0)

func remaining() -> int:
	return kinds.size() - kinds.count(4)

# Fixed bounded microsteps: at maximum speed travel < radius/3, including frame hitches.
# Resolve penetration on the entry face before allowing another collision.
func step(delta: float) -> void:
	if ended: return
	var dt := clampf(delta, 0, 0.1)
	if flying: quiet_time += dt
	wide_time = maxf(0, wide_time - dt)
	slow_time = maxf(0, slow_time - dt)
	paddle = move_toward(paddle, clampf(target, half_width(), 400 - half_width()), 1450 * dt)
	for i in range(drops.size() - 1, -1, -1):
		drops[i].pos.y += 105 * dt
		if drops[i].pos.y >= 419 and absf(drops[i].pos.x - paddle) < half_width() + 12:
			apply_power(drops[i].kind)
			drops.remove_at(i)
		elif drops[i].pos.y > 480: drops.remove_at(i)
	if not flying:
		ball = Vector2(paddle, 420)
		return
	velocity = velocity.normalized() * current_speed()
	var steps := maxi(1, ceili(dt * 240))
	for _step in range(steps):
		var previous := ball
		ball += velocity * dt / steps
		if ball.x < 7:
			ball.x = 7; velocity.x = absf(velocity.x)
		elif ball.x > 393:
			ball.x = 393; velocity.x = -absf(velocity.x)
		if ball.y < 7:
			ball.y = 7; velocity.y = absf(velocity.y)
		if velocity.y > 0 and previous.y <= 423 and ball.y >= 423 and absf(ball.x - paddle) <= half_width() + 5:
			ball.y = 422.9
			var offset := clampf((ball.x - paddle) / half_width(), -1, 1)
			var angle := offset * 1.05
			if absf(angle) < 0.12: angle = 0.12 * (-1 if velocity.x < 0 else 1)
			velocity = Vector2(sin(angle), -cos(angle)) * current_speed()
			combo = 0
			events.append({"type": "paddle", "pos": ball})
		for j in range(bricks.size()):
			var rect := bricks[j].grow(BALL_RADIUS)
			if not rect.has_point(ball): continue
			if previous.y <= rect.position.y:
				ball.y = rect.position.y - 0.01; velocity.y = -absf(velocity.y)
			elif previous.y >= rect.end.y:
				ball.y = rect.end.y + 0.01; velocity.y = absf(velocity.y)
			elif previous.x <= rect.position.x:
				ball.x = rect.position.x - 0.01; velocity.x = -absf(velocity.x)
			else:
				ball.x = rect.end.x + 0.01; velocity.x = absf(velocity.x)
			_hit(j)
			break
		if remaining() == 0:
			won = true; ended = true; flying = false
			return
		if shield and ball.y > 450 and velocity.y > 0:
			shield = false; ball.y = 450; velocity.y = -absf(velocity.y)
			events.append({"type": "shield", "pos": ball})
		if ball.y > 480:
			lives -= 1; flying = false; ended = lives <= 0; combo = 0
			wide_time = 0; slow_time = 5; drops.clear()
			events.append({"type": "lost", "pos": Vector2(paddle, 435)})
			ball = Vector2(paddle, 420)
			return

func _hit(index: int) -> void:
	var center := bricks[index].get_center()
	events.append({"type": "hit", "pos": center})
	if kinds[index] == 4: return
	quiet_time = 0
	hp[index] -= 1
	if hp[index] > 0: return
	var blast := kinds[index] == 3
	_remove(index)
	if blast:
		# One-hop area damage; snapshot reverse indices keeps chained removal deterministic.
		for j in range(bricks.size() - 1, -1, -1):
			if kinds[j] != 4 and bricks[j].get_center().distance_to(center) < 66:
				hp[j] -= 1
				if hp[j] <= 0: _remove(j)
		events.append({"type": "blast", "pos": center})

func _remove(index: int) -> void:
	var center := bricks[index].get_center()
	combo += 1; destroyed += 1
	score += 20 + mini(combo, 10) * 5
	events.append({"type": "break", "pos": center, "color": colors[index]})
	if destroyed % 7 == 0:
		drops.append({"pos": center, "kind": (destroyed / 7 - 1) % 3})
	bricks.remove_at(index); colors.remove_at(index); hp.remove_at(index); kinds.remove_at(index)

func apply_power(kind: int) -> void:
	match kind:
		0: wide_time = 14
		1: slow_time = 12
		2: shield = true
	events.append({"type": "power", "pos": Vector2(paddle, 420), "kind": kind})

func can_recall() -> bool:
	return flying and not ended and not recalled and remaining() <= 3 and quiet_time >= 8

func recall() -> bool:
	if not can_recall(): return false
	recalled = true
	precision_launch = true
	flying = false
	combo = 0
	ball = Vector2(paddle, 420)
	velocity = Vector2.ZERO
	return true

func launch_direction() -> Vector2:
	if precision_launch:
		var nearest := Vector2(200, 60)
		var distance := INF
		for i in range(bricks.size()):
			if kinds[i] == 4: continue
			var point := bricks[i].get_center()
			if ball.distance_to(point) < distance:
				distance = ball.distance_to(point)
				nearest = point
		return (nearest - ball).normalized()
	return Vector2(0.28, -1).normalized()

func snapshot() -> Dictionary:
	var original = get_script().new()
	original.start(level)
	var health: Array = []
	for rect in original.bricks:
		var index := bricks.find(rect)
		health.append(hp[index] if index >= 0 else 0)
	return {"version": 1, "level": level, "health": health, "ball": ball,
		"velocity": velocity, "paddle": paddle, "target": target, "lives": lives,
		"score": score, "flying": flying, "combo": combo, "destroyed": destroyed,
		"wide_time": wide_time, "slow_time": slow_time, "shield": shield,
		"drops": drops.duplicate(true), "quiet_time": quiet_time,
		"recalled": recalled, "precision_launch": precision_launch}

# Validate against the canonical level, never trust saved rectangles or brick types.
func restore(data: Dictionary) -> bool:
	if data.get("version") != 1 or not data.get("level") is int: return false
	if data.level < 1 or data.level > 8: return false
	var candidate = get_script().new()
	candidate.start(data.level)
	var health: Variant = data.get("health")
	if not health is Array or health.size() != candidate.hp.size(): return false
	for i in range(health.size()):
		if not health[i] is int or health[i] < 0 or health[i] > candidate.hp[i]: return false
		if candidate.kinds[i] == 4 and health[i] != 1: return false
	for key in ["lives", "score", "combo", "destroyed"]:
		if not data.get(key) is int or data[key] < 0 or data[key] > 100000: return false
	if data.lives < 1 or data.lives > 3: return false
	if data.destroyed != health.count(0): return false
	for key in ["paddle", "target", "wide_time", "slow_time", "quiet_time"]:
		if not (data.get(key) is float or data.get(key) is int): return false
		if not is_finite(data[key]) or data[key] < 0 or data[key] > 100000: return false
	if data.paddle < 43 or data.paddle > 357 or data.target < 43 or data.target > 357: return false
	if data.wide_time > 14 or data.slow_time > 12: return false
	for key in ["flying", "shield", "recalled", "precision_launch"]:
		if not data.get(key) is bool: return false
	for key in ["ball", "velocity"]:
		if not data.get(key) is Vector2 or not data[key].is_finite(): return false
	if not Rect2(0, 0, 400, 481).has_point(data.ball): return false
	if data.velocity.length() > 411 or (data.flying and data.velocity.length() < 1): return false
	if not data.get("drops") is Array or data.drops.size() > 12: return false
	for drop in data.drops:
		if not drop is Dictionary or not drop.get("kind") is int or drop.kind < 0 or drop.kind > 2: return false
		if not drop.get("pos") is Vector2 or not drop.pos.is_finite() or not Rect2(0, 0, 400, 481).has_point(drop.pos): return false
	for i in range(health.size() - 1, -1, -1):
		if health[i] == 0:
			candidate.bricks.remove_at(i); candidate.hp.remove_at(i)
			candidate.kinds.remove_at(i); candidate.colors.remove_at(i)
		else: candidate.hp[i] = health[i]
	if candidate.remaining() == 0: return false
	start(data.level)
	bricks.assign(candidate.bricks); hp.assign(candidate.hp)
	kinds.assign(candidate.kinds); colors.assign(candidate.colors)
	for key in ["ball", "velocity", "paddle", "target", "lives", "score", "flying", "combo", "destroyed", "wide_time", "slow_time", "shield", "quiet_time", "recalled", "precision_launch"]:
		set(key, data[key])
	drops.assign(data.drops.duplicate(true))
	return true

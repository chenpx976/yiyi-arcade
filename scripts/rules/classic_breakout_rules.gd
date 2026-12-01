class_name ClassicBreakoutRules
extends RefCounted

const BALL_RADIUS := 7.0
const NAMES := ["初光航道", "双翼", "钻石核心", "回廊", "爆破花园", "城门", "星环", "终点阵列"]
const MAPS := [
 ["..1111..", ".112211.", "11133111", ".11..11."],
 ["11....11", "121..121", ".123321.", "..1111..", "1......1"],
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
	speed = 265 + (level - 1) * 7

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
	velocity = Vector2(0.28, -1).normalized() * current_speed()
	events.append({"type": "launch", "pos": ball})

func current_speed() -> float:
	return minf(410, speed + destroyed * 1.7) * (0.76 if slow_time > 0 else 1.0)

func remaining() -> int:
	return kinds.size() - kinds.count(4)

# Fixed bounded microsteps: at maximum speed travel < radius/3, including frame hitches.
# Resolve penetration on the entry face before allowing another collision.
func step(delta: float) -> void:
	if ended: return
	var dt := clampf(delta, 0, 0.1)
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
			wide_time = 0; slow_time = 0; drops.clear()
			events.append({"type": "lost", "pos": Vector2(paddle, 435)})
			ball = Vector2(paddle, 420)
			return

func _hit(index: int) -> void:
	var center := bricks[index].get_center()
	events.append({"type": "hit", "pos": center})
	if kinds[index] == 4: return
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

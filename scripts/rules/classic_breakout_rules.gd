class_name ClassicBreakoutRules
extends RefCounted

const BALL_RADIUS := 7.0
var bricks: Array[Rect2] = []
var colors: Array[int] = []
var ball := Vector2(200, 420)
var velocity := Vector2.ZERO
var paddle := 200.0
var lives := 3
var score := 0
var flying := false
var ended := false
var won := false
var speed := 260.0

func start(level: int = 1) -> void:
	bricks.clear()
	colors.clear()
	for y in range(mini(6, 2 + level)):
		for x in range(6):
			bricks.append(Rect2(15 + x * 62, 35 + y * 28, 58, 22))
			colors.append(y % 5)
	paddle = 200
	ball = Vector2(paddle, 420)
	velocity = Vector2.ZERO
	lives = 3
	score = 0
	flying = false
	ended = false
	won = false
	speed = minf(390, 235 + level * 18)

func aim(x: float) -> void:
	paddle = clampf(x, 50, 350)
	if not flying: ball.x = paddle

func launch() -> void:
	if ended or flying: return
	flying = true
	velocity = Vector2(0.35, -1).normalized() * speed

func step(delta: float) -> void:
	if not flying or ended: return
	var steps := maxi(1, ceili(delta / 0.004))
	for _i in range(steps):
		var previous := ball
		ball += velocity * delta / steps
		if ball.x < BALL_RADIUS:
			ball.x = BALL_RADIUS
			velocity.x = absf(velocity.x)
		elif ball.x > 400 - BALL_RADIUS:
			ball.x = 400 - BALL_RADIUS
			velocity.x = -absf(velocity.x)
		if ball.y < BALL_RADIUS:
			ball.y = BALL_RADIUS
			velocity.y = absf(velocity.y)
		if velocity.y > 0 and ball.y >= 425 and previous.y < 425 and absf(ball.x - paddle) < 54:
			ball.y = 425
			var offset := clampf((ball.x - paddle) / 50, -0.9, 0.9)
			velocity = Vector2(offset, -sqrt(1 - offset * offset)) * speed
		for j in range(bricks.size()):
			var expanded := bricks[j].grow(BALL_RADIUS)
			if expanded.has_point(ball):
				if previous.x < expanded.position.x or previous.x >= expanded.end.x: velocity.x *= -1
				else: velocity.y *= -1
				ball = previous
				bricks.remove_at(j)
				colors.remove_at(j)
				score += 10
				break
		if bricks.is_empty():
			won = true
			ended = true
			flying = false
			return
		if ball.y > 480:
			lives -= 1
			flying = false
			ended = lives == 0
			ball = Vector2(paddle, 420)
			return

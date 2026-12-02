class_name LudoRules
extends RefCounted

var planes: Array = []
var launch_min := 6
var finish_goal := 4
var turn := 0
var die := 0
var winner := -1
var status := LocaleText.text("掷出 6 点，让飞机起飞。")
var last_path: Array[int] = []
var last_player := 0
var last_piece := -1
var rng := RandomNumberGenerator.new()

func start() -> void:
	rng.randomize()
	planes = [[-1, -1, -1, -1], [-1, -1, -1, -1], [-1, -1, -1, -1], [-1, -1, -1, -1]]
	turn = 0
	die = 0
	winner = -1
	last_piece = -1
	last_path.clear()
	status = LocaleText.text("红方先行，掷出 %s 点起飞。") % (LocaleText.text("5 或 6") if launch_min == 5 else "6")

func roll(value: int = 0) -> bool:
	if die != 0 or winner != -1:
		return false
	die = rng.randi_range(1, 6) if value == 0 else clampi(value, 1, 6)
	status = LocaleText.text("掷出 %d 点，选择一架飞机。") % die
	return true

func legal_pieces() -> Array[int]:
	var result: Array[int] = []
	if die == 0 or winner != -1:
		return result
	for i in range(4):
		var progress: int = planes[turn][i]
		if progress < 57 and (progress >= 0 or die >= launch_min):
			result.append(i)
	return result

func destination(progress: int) -> int:
	return destination_for(progress, die)

static func destination_for(progress: int, roll_value: int) -> int:
	if progress < 0:
		return 0
	var target := progress + roll_value
	if target > 57:
		target = 114 - target
	if target < 52:
		if target == 16:
			target = 28
		elif target > 0 and target % 4 == 0 and target + 4 < 52:
			target += 4
			if target == 16:
				target = 28
	return target

static func track_index(player: int, progress: int) -> int:
	return posmod(player * 13 + progress, 52)

func play(piece: int) -> bool:
	if piece not in legal_pieces():
		return false
	var player := turn
	var before: int = planes[player][piece]
	var target := destination(before)
	last_player = player
	last_piece = piece
	last_path.clear()
	if before < 0:
		last_path.append(0)
	else:
		var point := before
		var direction := 1
		for _i in range(die):
			if point == 57:
				direction = -1
			point += direction
			last_path.append(point)
		if last_path.back() != target:
			last_path.append(target)
	planes[player][piece] = target
	var captured := 0
	if target < 52:
		for opponent in range(4):
			if opponent == player:
				continue
			for i in range(4):
				var other: int = planes[opponent][i]
				if other >= 0 and other < 52 and track_index(opponent, other) == track_index(player, target):
					planes[opponent][i] = -1
					captured += 1
	status = LocaleText.text("飞机抵达终点！") if target == 57 else (LocaleText.text("撞回 %d 架飞机！") % captured if captured > 0 else (LocaleText.text("同色跳跃 / 飞跃！") if before >= 0 and target > before + die else LocaleText.text("飞机前进。")))
	if planes[player].count(57) >= finish_goal:
		winner = player
	var bonus := die == 6
	die = 0
	if not bonus:
		turn = (turn + 1) % 4
	else:
		status += LocaleText.text(" 6 点奖励，再掷一次。")
	return true

func pass_turn() -> bool:
	if die == 0 or not legal_pieces().is_empty() or winner != -1:
		return false
	die = 0
	turn = (turn + 1) % 4
	status = LocaleText.text("没有可移动的飞机，轮到下一方。")
	return true

func best_piece() -> int:
	var choice := -1
	var best := -INF
	for piece in legal_pieces():
		var before: int = planes[turn][piece]
		var target := destination(before)
		var value := float(target - maxi(0, before))
		if before < 0:
			value += 14
		if target == 57:
			value += 100
		if target >= 52:
			value += 20
		else:
			for other in range(4):
				if other == turn:
					continue
				for progress in planes[other]:
					if progress >= 0 and progress < 52 and track_index(other, progress) == track_index(turn, target):
						value += 45 + progress * 0.3
		# Prefer leaving threatened squares and avoid exposed landing positions.
		value += danger(turn, before) * 0.3 - danger(turn, target)
		if value > best:
			best = value
			choice = piece
	return choice

func danger(player: int, target: int) -> float:
	if target < 0 or target >= 52:
		return 0.0
	var risk := 0.0
	for opponent in range(4):
		if opponent == player:
			continue
		for progress in planes[opponent]:
			if progress < 0 or progress >= 52:
				continue
			# Captured planes no longer pose a threat after this landing.
			if track_index(opponent, progress) == track_index(player, target):
				continue
			for roll_value in range(1, 7):
				var landing := destination_for(progress, roll_value)
				if landing < 52 and track_index(opponent, landing) == track_index(player, target):
					risk += (20.0 + target * 0.4) / 6.0
	return risk

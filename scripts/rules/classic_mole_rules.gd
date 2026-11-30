class_name ClassicMoleRules
extends RefCounted

var active: Array[float] = []
var remaining := 30.0
var spawn_clock := 0.0
var interval := 1.0
var lifetime := 1.5
var score := 0
var hits := 0
var combo := 0
var best_combo := 0
var running := false
var ended := false
var won := false
var rng := RandomNumberGenerator.new()

func start(level: int = 1) -> void:
	active.assign([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	remaining = 30
	spawn_clock = 0
	interval = maxf(0.42, 1.05 - level * 0.08)
	lifetime = maxf(0.85, 1.9 - level * 0.10)
	score = 0
	hits = 0
	combo = 0
	best_combo = 0
	running = false
	ended = false
	won = false

func step(delta: float) -> void:
	if not running or ended: return
	remaining = maxf(0, remaining - delta)
	if remaining <= 0:
		ended = true
		won = hits >= 15
		running = false
		return
	for i in range(9):
		if active[i] > 0:
			active[i] = maxf(0, active[i] - delta)
			if active[i] == 0: combo = 0
	spawn_clock -= delta
	if spawn_clock <= 0:
		var free: Array[int] = []
		for i in range(9):
			if active[i] == 0: free.append(i)
		if not free.is_empty(): active[free[rng.randi_range(0, free.size() - 1)]] = lifetime
		spawn_clock = interval

func hit(index: int) -> bool:
	if not running or ended or index < 0 or index >= 9: return false
	if active[index] <= 0:
		combo = 0
		return false
	active[index] = 0
	hits += 1
	combo += 1
	best_combo = maxi(best_combo, combo)
	score += 10 + mini(5, combo - 1) * 2
	return true

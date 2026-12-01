class_name ClassicMoleRules
extends RefCounted

# Deterministic simulation; rendering reads age/kind and never owns timers.
var active: Array[float] = []
var ages: Array[float] = []
var kinds: Array[int] = [] # 0 mole, 1 gold, 2 helmet, 3 rabbit
var armor: Array[int] = []
var remaining := 18.0
var spawn_clock := 0.0
var interval := 0.85
var lifetime := 1.65
var score := 0
var hits := 0
var combo := 0
var best_combo := 0
var running := false
var ended := false
var won := false
var wave := 1
var wave_hits := 0
var quota := 10
var mistakes := 0
var intermission := false
var last_result := ""
var last_points := 0
var rng := RandomNumberGenerator.new()

func start(level: int = 1) -> void:
	active.assign([0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0])
	ages.assign(active)
	kinds.assign([0,0,0,0,0,0,0,0,0])
	armor.assign(kinds)
	score = 0
	hits = 0
	combo = 0
	best_combo = 0
	mistakes = 0
	wave = 1
	running = false
	ended = false
	won = false
	intermission = false
	last_result = ""
	configure_wave(clampi(level, 1, 3))

func configure_wave(difficulty: int = 1) -> void:
	remaining = 18.0
	wave_hits = 0
	quota = 8 + wave * 2
	interval = maxf(0.40, 0.93 - wave * 0.13 - (difficulty - 1) * 0.04)
	lifetime = maxf(0.95, 1.95 - wave * 0.18)
	spawn_clock = 0.25
	active.fill(0.0)
	ages.fill(0.0)

func next_wave() -> void:
	if not intermission or ended: return
	wave += 1
	intermission = false
	configure_wave()
	running = true

func step(delta: float) -> void:
	if not running or ended or intermission: return
	remaining = maxf(0, remaining - delta)
	for i in range(9):
		if active[i] > 0:
			ages[i] += delta
			active[i] = maxf(0, active[i] - delta)
			if active[i] == 0 and kinds[i] != 3:
				combo = 0
	if remaining <= 0:
		running = false
		active.fill(0.0)
		if wave_hits < quota or wave == 3:
			ended = true
			won = wave_hits >= quota
		else:
			intermission = true
		return
	spawn_clock -= delta
	if spawn_clock <= 0:
		spawn_clock += interval
		var free: Array[int] = []
		for i in range(9):
			if active[i] <= 0: free.append(i)
		if not free.is_empty():
			var index := free[rng.randi_range(0, free.size() - 1)]
			var roll := rng.randf()
			var kind := 0
			if wave >= 2 and roll < 0.18: kind = 3
			elif wave >= 3 and roll < 0.37: kind = 2
			elif roll > 0.84: kind = 1
			spawn(index, kind)

func spawn(index: int, kind: int) -> void:
	active[index] = lifetime
	ages[index] = 0
	kinds[index] = kind
	armor[index] = 2 if kind == 2 else 1

func hit(index: int) -> bool:
	last_points = 0
	last_result = ""
	if not running or ended or intermission or index < 0 or index >= 9: return false
	if active[index] <= 0 or ages[index] < 0.12:
		combo = 0
		last_result = "empty"
		return false
	if kinds[index] == 3:
		active[index] = 0
		combo = 0
		mistakes += 1
		score = maxi(0, score - 25)
		last_result = "rabbit"
		return false
	armor[index] -= 1
	if armor[index] > 0:
		last_result = "armor"
		return true
	active[index] = 0
	hits += 1
	wave_hits += 1
	combo += 1
	best_combo = maxi(best_combo, combo)
	last_points = (30 if kinds[index] == 1 else 10) * (1 + mini(3, combo / 5))
	score += last_points
	last_result = "hit"
	return true

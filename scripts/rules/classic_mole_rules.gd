class_name ClassicMoleRules
extends RefCounted

const DIFFICULTIES := [
	{"name": "简单", "interval": 1.18, "lifetime": 1.35, "quota": -3},
	{"name": "普通", "interval": 1.0, "lifetime": 1.0, "quota": 0},
	{"name": "困难", "interval": 0.82, "lifetime": 0.78, "quota": 3},
]
var difficulty := 1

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
var wave_mistakes := 0
var intermission := false
var last_result := ""
var last_points := 0
var rng := RandomNumberGenerator.new()
var target_bag: Array[int] = []
var grace: Array[float] = []

func start(level: int = 1) -> void:
	difficulty = clampi(level, 0, 2)
	active.assign([0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0])
	ages.assign(active)
	grace.assign(active)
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
	configure_wave()

func configure_wave() -> void:
	var preset: Dictionary = DIFFICULTIES[difficulty]
	remaining = 18.0
	wave_mistakes = mistakes
	wave_hits = 0
	quota = 8 + wave * 2 + preset.quota
	interval = maxf(0.40, (0.93 - wave * 0.13) * preset.interval)
	lifetime = maxf(0.75, (1.95 - wave * 0.18) * preset.lifetime)
	spawn_clock = 0.65
	target_bag.clear()
	grace.fill(0.0)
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
		grace[i] = maxf(0.0, grace[i] - delta)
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
			# Each bag guarantees four scoring targets; rabbits never crowd them out.
			if target_bag.is_empty():
				target_bag.assign([0, 0, 0, 1] if wave == 1 else ([0, 0, 1, 0, 3] if wave == 2 else [0, 2, 1, 2, 3]))
			var choice := rng.randi_range(0, target_bag.size() - 1)
			var kind := target_bag[choice]
			target_bag.remove_at(choice)
			spawn(index, kind)

func spawn(index: int, kind: int) -> void:
	active[index] = lifetime + (0.35 if kind == 2 else 0.0)
	grace[index] = 0.0
	ages[index] = 0
	kinds[index] = kind
	armor[index] = 2 if kind == 2 else 1

func hit(index: int) -> bool:
	last_points = 0
	last_result = ""
	if not running or ended or intermission or index < 0 or index >= 9: return false
	if grace[index] > 0 or (active[index] > 0 and ages[index] < 0.18):
		last_result = "wait"
		return false
	if active[index] <= 0:
		combo = 0
		last_result = "empty"
		return false
	if kinds[index] == 3:
		active[index] = 0
		grace[index] = 0.28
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
	grace[index] = 0.28
	hits += 1
	wave_hits += 1
	combo += 1
	best_combo = maxi(best_combo, combo)
	last_points = (30 if kinds[index] == 1 else 10) * (1 + mini(3, combo / 5))
	score += last_points
	last_result = "hit"
	return true

func wave_stars() -> int:
	if wave_hits < quota: return 0
	return 1 + int(mistakes == wave_mistakes) + int(wave_hits >= quota + 3 and mistakes == wave_mistakes)

func snapshot() -> Dictionary:
	var result := {}
	for key in SNAPSHOT_KEYS: result[key] = get(key)
	result["rng_state"] = rng.state
	result["difficulty"] = difficulty
	return result.duplicate(true)

const SNAPSHOT_KEYS := ["active", "ages", "kinds", "armor", "grace", "remaining", "spawn_clock", "interval", "lifetime", "score", "hits", "combo", "best_combo", "wave", "wave_hits", "quota", "mistakes", "wave_mistakes", "intermission", "target_bag"]

static func valid_snapshot(value: Dictionary) -> bool:
	for key in SNAPSHOT_KEYS:
		if not value.has(key): return false
	for key in ["active", "ages", "kinds", "armor", "grace"]:
		if not value[key] is Array or value[key].size() != 9: return false
		for item in value[key]:
			if not (item is float or item is int) or not is_finite(float(item)) or item < 0 or item > 100: return false
	for key in ["score", "hits", "combo", "best_combo", "wave_hits", "mistakes", "wave_mistakes", "quota", "wave"]:
		if not value[key] is int or value[key] < 0 or value[key] > 1000000: return false
	for key in ["remaining", "spawn_clock", "interval", "lifetime"]:
		if not (value[key] is float or value[key] is int) or not is_finite(float(value[key])): return false
	var level: Variant = value.get("difficulty", 1)
	if not level is int or level < 0 or level >= DIFFICULTIES.size(): return false
	if value.wave < 1 or value.wave > 3 or value.quota != 8 + value.wave * 2 + DIFFICULTIES[level].quota: return false
	if value.remaining < 0 or value.remaining > 18 or value.interval <= 0 or value.lifetime <= 0: return false
	if not value.intermission is bool or not value.get("rng_state") is int: return false
	if not value.target_bag is Array or value.target_bag.size() > 5: return false
	for kind in value.target_bag:
		if not kind is int or kind < 0 or kind > 3: return false
	for kind in value.kinds:
		if not kind is int or kind > 3: return false
	for hp in value.armor:
		if not hp is int or hp > 2: return false
	return true

func restore(value: Dictionary) -> void:
	start(value.get("difficulty", 1))
	for key in SNAPSHOT_KEYS: set(key, value[key])
	rng.state = value.rng_state
	running = false

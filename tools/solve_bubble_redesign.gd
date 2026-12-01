extends SceneTree
const Rules = preload("res://scripts/rules/classic_bubble_rules.gd")
func _init() -> void:
	var failed := false
	var launch_y := float(OS.get_cmdline_user_args()[0]) if not OS.get_cmdline_user_args().is_empty() else 438.0
	for level in range(1, 9):
		var r := Rules.new()
		r.campaign = true
		r.launch.y = launch_y
		r.start(level)
		var moves: Array = []
		while not r.ended:
			var best := -INF
			var chosen := Vector2.ZERO
			var swap := false
			var seen: Array[String] = []
			for use_next in [false, true]:
				for degrees in range(-75, 76, 2):
					var target := r.launch + Vector2(sin(deg_to_rad(degrees)), -cos(deg_to_rad(degrees))) * 400
					var route := r.trace(target)
					if route.slot < 0: continue
					var color: int = r.upcoming if use_next else r.current
					var key := "%d:%d" % [route.slot, color]
					if key in seen: continue
					seen.append(key)
					var test := Rules.new()
					test.start(level)
					test.campaign = true
					test.cells = r.cells.duplicate()
					test.targets = r.targets.duplicate()
					test.current = color
					test.place(route.slot)
					var merit: float = test.last_pop.size() * 3 + test.last_drop.size() * 5 + test.rescued * 20
					if test.won: merit += 1000
					if test.last_pop.is_empty():
						merit += test.connected(route.slot, color).size() * 0.7 - test.center(route.slot).y * 0.002
					if merit > best:
						best = merit
						chosen = target
						swap = use_next
			if swap:
				var old := r.current
				r.current = r.upcoming
				r.upcoming = old
			moves.append([chosen.x, chosen.y, swap])
			r.shoot(chosen)
			r.step(10)
		print("LEVEL ", level, " won=", r.won, " shots=", r.shots_used, " left=", r.shots_left, " moves=", JSON.stringify(moves))
		failed = failed or not r.won
	quit(1 if failed else 0)

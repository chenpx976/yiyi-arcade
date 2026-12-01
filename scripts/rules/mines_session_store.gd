extends RefCounted

static func valid(d: Dictionary) -> bool:
	if d.get("mode", 0) not in [1, 2]: return false
	var n := 81 if d.mode == 1 else 256
	var count := 10 if d.mode == 1 else 40
	if not d.get("elapsed") is float and not d.get("elapsed") is int: return false
	if not is_finite(float(d.elapsed)) or d.elapsed < 0: return false
	for key in ["started", "assisted", "flag_mode"]:
		if not d.get(key) is bool: return false
	for key in ["mines", "opened", "flags"]:
		if not d.get(key) is Array: return false
		var seen := {}
		for i in d[key]:
			if not i is int or i < 0 or i >= n or seen.has(i): return false
			seen[i] = true
	if d.mines.size() != (count if d.started else 0): return false
	if d.flags.size() > count or d.opened.size() >= n - count: return false
	if not d.started and not d.opened.is_empty(): return false
	for i in d.opened:
		if i in d.mines or i in d.flags: return false
	return true

static func _read_valid_file(path: String) -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK: return {}
	var d: Variant = cfg.get_value("mines", "session", {})
	return d if d is Dictionary and valid(d) else {}

static func read_data(path: String) -> Dictionary:
	var primary := _read_valid_file(path)
	return primary if not primary.is_empty() else _read_valid_file(path + ".bak")

static func record_seconds(value: Variant) -> float:
	if not value is int and not value is float: return -1.0
	var seconds := float(value)
	return seconds if is_finite(seconds) and seconds >= 0.0 else -1.0

static func write_data(path: String, data: Dictionary) -> void:
	if not valid(data): return
	var cfg := ConfigFile.new()
	cfg.set_value("mines", "session", data)
	if cfg.save(path + ".tmp") != OK: return
	# Never rotate a corrupt primary over the last recoverable backup.
	var previous := _read_valid_file(path)
	if not previous.is_empty():
		var backup := ConfigFile.new()
		backup.set_value("mines", "session", previous)
		if backup.save(path + ".bak.tmp") != OK: return
		# Atomic replacement preserves the existing backup on failure.
		if DirAccess.rename_absolute(path + ".bak.tmp", path + ".bak") != OK: return
	DirAccess.rename_absolute(path + ".tmp", path)

static func clear(path: String) -> void:
	for suffix in ["", ".bak", ".tmp", ".bak.tmp"]: DirAccess.remove_absolute(path + suffix)

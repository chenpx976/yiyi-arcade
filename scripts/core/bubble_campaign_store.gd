extends RefCounted

const Rules = preload("res://scripts/rules/classic_bubble_rules.gd")
var path: String
var data := {"version": 1, "records": {}, "round": {}}
var last_error := OK
var healthy_primary := false

func _init(custom_path := "") -> void:
	path = custom_path if not custom_path.is_empty() else ArcadeProgress.storage_path.get_basename() + "_bubble_campaign.cfg"
	for candidate in [path, path + ".bak"]:
		var cfg := ConfigFile.new()
		if cfg.load(candidate) != OK: continue
		var payload: Variant = cfg.get_value("save", "payload", "")
		if not payload is String or payload.sha256_text() != cfg.get_value("save", "checksum", ""): continue
		var parsed: Variant = str_to_var(payload)
		if not parsed is Dictionary or parsed.get("version") != 1 or not parsed.get("records") is Dictionary: continue
		if not valid_round(parsed.get("round")): continue
		var valid := true
		for key in parsed.records:
			var record: Variant = parsed.records[key]
			if not key is String or not key.is_valid_int() or int(key) < 1 or int(key) > 8: valid = false
			if not record is Dictionary: valid = false; continue
			if not record.get("stars") is int or record.stars < 1 or record.stars > 3: valid = false
			if not record.get("shots") is int or record.shots < 1 or record.shots > 16: valid = false
		if valid:
			data = parsed
			healthy_primary = candidate == path
			break

static func valid_round(raw: Variant) -> bool:
	if not raw is Dictionary: return false
	if raw.is_empty(): return true
	for key in ["level", "current", "upcoming", "shots_left", "shots_used", "score", "rescued", "rng"]:
		if not raw.get(key) is int: return false
	if raw.level < 1 or raw.level > 8 or raw.current < 1 or raw.current > 3 or raw.upcoming < 1 or raw.upcoming > 3: return false
	if raw.shots_left < 0 or raw.shots_used < 0 or raw.shots_left + raw.shots_used != Rules.LEVELS[raw.level - 1][2]: return false
	if raw.score < 0 or raw.score > 10000: return false
	if not raw.get("cells") is Array or raw.cells.size() != 88 or not raw.get("targets") is Array: return false
	for cell in raw.cells:
		if not cell is int or cell < 0 or cell > 3: return false
	var seen := []
	for target in raw.targets:
		if not target is int or target not in Rules.LEVELS[raw.level - 1][4] or target in seen: return false
		if raw.cells[target] == 0: return false
		seen.append(target)
	if raw.rescued < 0 or raw.rescued + raw.targets.size() != Rules.LEVELS[raw.level - 1][4].size(): return false
	if not raw.get("ended") is bool or not raw.get("won") is bool: return false
	if raw.has("flight") and not raw.flight is Dictionary: return false
	var complete: bool = raw.cells.count(0) == 88 or (not Rules.LEVELS[raw.level - 1][4].is_empty() and raw.targets.is_empty())
	if raw.won != complete or (raw.won and not raw.ended) or (raw.shots_left == 0 and not raw.ended and not raw.get("flight", {}).get("flying", false)): return false
	if raw.has("flight"):
		var flight: Variant = raw.flight
		if not flight is Dictionary or not flight.get("flying") is bool or not flight.get("ball") is Vector2 or not flight.get("velocity") is Vector2 or not flight.get("shot_path") is PackedVector2Array: return false
		if not flight.ball.is_finite() or not flight.velocity.is_finite(): return false
		if not flight.get("path_segment") is int or not flight.get("planned_slot") is int or not flight.get("bank_count") is int: return false
		if flight.shot_path.size() > 14 or flight.path_segment < 0 or flight.planned_slot < -1 or flight.planned_slot >= 88: return false
		if flight.flying and (flight.shot_path.size() < 2 or flight.path_segment < 1 or flight.path_segment >= flight.shot_path.size()): return false
		for point in flight.shot_path:
			if not point.is_finite(): return false
	return true

func snapshot(r: RefCounted) -> void:
	data.round = {"level": r.level, "cells": r.cells.duplicate(), "targets": r.targets.duplicate(), "current": r.current, "upcoming": r.upcoming, "shots_left": r.shots_left, "shots_used": r.shots_used, "score": r.score, "rescued": r.rescued, "rng": r.rng.state, "ended": r.ended, "won": r.won}
	data.round.flight = {"flying": r.flying, "ball": r.ball, "velocity": r.velocity, "shot_path": r.shot_path, "path_segment": r.path_segment, "planned_slot": r.planned_slot, "bank_count": r.bank_count}
	save()

func restore(r: RefCounted) -> bool:
	if data.round.is_empty(): return false
	var s: Dictionary = data.round
	r.start(s.level)
	r.cells.assign(s.cells)
	r.targets.assign(s.targets)
	for key in ["current", "upcoming", "shots_left", "shots_used", "score", "rescued", "ended", "won"]: r.set(key, s[key])
	r.rng.state = s.rng
	if s.has("flight"):
		for key in ["flying", "ball", "velocity", "shot_path", "path_segment", "planned_slot", "bank_count"]: r.set(key, s.flight[key])
	return true

func record(id: int, stars: int, shots: int) -> void:
	var old: Dictionary = data.records.get(str(id), {})
	data.records[str(id)] = {"stars": maxi(stars, old.get("stars", 0)), "shots": mini(shots, old.get("shots", 999))}

func stars(id: int) -> int:
	return data.records.get(str(id), {}).get("stars", 0)

func total() -> int:
	var result := 0
	for id in range(1, 9): result += stars(id)
	return result

func save() -> void:
	var cfg := ConfigFile.new()
	var payload := var_to_str(data)
	cfg.set_value("save", "payload", payload)
	cfg.set_value("save", "checksum", payload.sha256_text())
	last_error = cfg.save(path + ".tmp")
	if last_error != OK: return
	var absolute := ProjectSettings.globalize_path(path)
	# Preserve the last known valid generation even after recovery from a corrupt primary.
	var old := ConfigFile.new()
	if healthy_primary and old.load(path) == OK:
		var text: String = old.get_value("save", "payload", "")
		if text.sha256_text() == old.get_value("save", "checksum", ""):
			last_error = DirAccess.copy_absolute(absolute, absolute + ".bak")
			if last_error != OK: return
	last_error = DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"), absolute)
	if last_error == OK: healthy_primary = true

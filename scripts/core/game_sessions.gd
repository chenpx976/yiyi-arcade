class_name GameSessions
extends RefCounted

const VERSION := 1
const RULE_FIELDS := {
	"gomoku": "cells turn winner history winning_line",
	"reversi": "cells turn winner history flipped passed last_move",
	"2048": "cells score reached_goal ended previous motions spawned",
	"snake": "body direction queued food score ended won wrap_edges",
	"ludo": "planes launch_min finish_goal turn die winner last_path last_player last_piece",
	"jigsaw": "dimension placed order moves",
	"tap_match": "tiles tray snapshots score ended won level undos shuffles solution",
	"uno": "difficulty deck discard hands turn direction current_color winner drawn_index empty_draws manual_uno uno_pending uno_declared",
}
const GAME_FIELDS := {
	"gomoku": "ai_enabled ai_delay selected difficulty confirm_moves character_ids",
	"reversi": "ai_enabled ai_delay selected difficulty confirm_moves character_ids",
	"2048": "goal_announced pending_moves",
	"snake": "running clock speed",
	"ludo": "ai_enabled express ai_wait roll_age roll_clock skip_wait",
	"jigsaw": "dimension elapsed started selected assists",
	"tap_match": "level",
	"uno": "selected_wild ai_wait",
}

static func identity(game: Control) -> String:
	var id: String = game.get_meta("session_id", "")
	if not id.is_empty(): return id
	var script: Script = game.get_script()
	if script == null: return ""
	return script.resource_path.get_file().trim_suffix(".gd").trim_suffix("_game").trim_suffix("_arcade")

static func path(id: String) -> String:
	return ArcadeProgress.storage_path.get_basename() + "_session_" + id + ".cfg"

static func fields(object: Object, names: String) -> Dictionary:
	var result := {}
	for key in names.split(" ", false):
		var value: Variant = object.get(key)
		result[key] = value.duplicate(true) if value is Array or value is Dictionary else value
	return result

static func assign_fields(object: Object, data: Dictionary) -> void:
	for key in data:
		var current: Variant = object.get(key)
		if current is Array: current.assign(data[key])
		else: object.set(key, data[key])

static func started(game: Control) -> void:
	game.set_meta("session_entry_pending", false)
	game.set_meta("session_started", true)
	game.set_meta("session_restored", false)

static func terminal(game: Control, id: String) -> bool:
	if game is ArcadeGame and game.round_over: return true
	match id:
		"gomoku", "reversi", "ludo", "uno": return game.rules.winner != -1
		"snake": return game.rules.ended
		"tap_match": return game.rules.won or (game.rules.ended and game.rules.undos <= 0)
		"jigsaw": return game.rules.placed.size() == game.dimension * game.dimension
	return false

static func capture(game: Control, id: String) -> Dictionary:
	if id in ["watermelon", "dice"]: return capture_physics(game, id)
	if not RULE_FIELDS.has(id): return {}
	return {"version": VERSION, "id": id, "state": "completed" if terminal(game, id) else "in_progress",
		"game": fields(game, GAME_FIELDS[id]), "rules": fields(game.rules, RULE_FIELDS[id]),
		"rng": game.rules.rng.state if id in ["2048", "snake", "ludo"] else 0}

static func save(game: Control) -> void:
	var id: String = game.get_meta("session_id", "")
	if not game.get_meta("session_started", false): return
	match id:
		"memory", "breakout": game._save_round()
		"mole", "mines", "link": game._save_session()
		"tetris": game.session.checkpoint(game)
		"bubble": game.journey.snapshot(game.rules)
		"sokoban": game._save()
		"spot": game._save_progress()
	var record := capture(game, id)
	if record.is_empty(): return
	var config := ConfigFile.new()
	var payload := var_to_str(record)
	config.set_value("session", "payload", payload)
	config.set_value("session", "checksum", payload.sha256_text())
	var filename := path(id)
	if config.save(filename + ".tmp") != OK: return
	var old := ConfigFile.new()
	if old.load(filename) == OK and checksum_valid(old) and old.get_value("session", "checksum", "") == game.get_meta("session_primary_checksum", ""):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(filename), ProjectSettings.globalize_path(filename + ".bak"))
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(filename + ".tmp"), ProjectSettings.globalize_path(filename)) == OK:
		game.set_meta("session_primary_checksum", payload.sha256_text())

static func checksum_valid(config: ConfigFile) -> bool:
	var payload: Variant = config.get_value("session", "payload", "")
	return payload is String and not payload.is_empty() and payload.sha256_text() == config.get_value("session", "checksum", "")

static func finite_data(value: Variant, depth: int = 0) -> bool:
	if depth > 8: return false
	if value is float: return is_finite(value)
	if value is Vector2 or value is Vector3: return value.is_finite()
	if value is Transform2D or value is Transform3D: return value.is_finite()
	if value is Array or value is Dictionary:
		if value.size() > 10000: return false
		for item in value:
			if not finite_data(value[item] if value is Dictionary else item, depth + 1): return false
	return not value is Object

static func valid_fields(data: Variant, sample: Dictionary) -> bool:
	if not data is Dictionary or data.size() != sample.size(): return false
	for key in sample:
		if not data.has(key) or typeof(data[key]) != typeof(sample[key]): return false
		if sample[key] is Array and sample[key].is_typed():
			for value in data[key]:
				if typeof(value) != sample[key].get_typed_builtin(): return false
	return true

static func indices(values: Variant, count: int, unique: bool = false) -> bool:
	if not values is Array or values.size() > 10000: return false
	var seen := {}
	for value in values:
		if not value is int or value < 0 or value >= count or (unique and seen.has(value)): return false
		seen[value] = true
	return true

static func valid(record: Variant, game: Control, id: String) -> bool:
	if not record is Dictionary or record.get("version") != VERSION or record.get("id") != id: return false
	if record.get("state") != "in_progress" or not finite_data(record): return false
	if not valid_fields(record.get("game"), fields(game, GAME_FIELDS[id])): return false
	if not valid_fields(record.get("rules"), fields(game.rules, RULE_FIELDS[id])): return false
	var r: Dictionary = record.rules
	var g: Dictionary = record.game
	if id in ["gomoku", "reversi"] and (g.selected < -1 or g.selected >= r.cells.size() or g.difficulty not in [1, 2, 3] or g.character_ids.size() != 2): return false
	if id in ["gomoku", "reversi"]:
		for character in g.character_ids:
			if not character is int or character < -1 or character >= MonsterCatalog.NAMES.size(): return false
	if id == "snake" and (g.speed < 0.05 or g.speed > 1.0 or g.clock < 0): return false
	if id == "jigsaw" and (g.dimension != r.dimension or g.elapsed < 0 or g.selected < -1 or g.selected >= r.order.size()): return false
	if id == "tap_match" and (g.level != r.level or r.level < 1 or r.level > 4): return false
	if id == "2048":
		if r.spawned < -1 or r.spawned >= 16 or r.score < 0 or g.pending_moves.size() > 2: return false
		for direction in g.pending_moves:
			if not direction is Vector2i or absi(direction.x) + absi(direction.y) != 1: return false
		if not r.previous.is_empty():
			if not r.previous.get("cells") is Array or r.previous.cells.size() != 16 or not r.previous.get("score") is int or not r.previous.get("goal") is bool or not r.previous.get("rng") is int: return false
			for cell in r.previous.cells:
				if not cell is int or cell < 0: return false
		for motion in r.motions:
			if not motion is Dictionary or not motion.get("from") is int or not motion.get("to") is int or not motion.get("value") is int: return false
			if motion.from < 0 or motion.from >= 16 or motion.to < 0 or motion.to >= 16 or motion.value < 0: return false
	if id in ["gomoku", "reversi"] and (r.turn not in [1, 2] or r.winner != -1): return false
	if id in ["ludo", "uno"] and r.winner != -1: return false
	if id == "snake" and r.ended: return false
	match id:
		"gomoku", "reversi", "2048":
			if r.cells.size() != {"gomoku":225,"reversi":64,"2048":16}[id]: return false
			for cell in r.cells:
				if not cell is int or cell < 0 or (id != "2048" and cell > 2): return false
			if id == "gomoku" and (not indices(r.history, 225, true) or not indices(r.winning_line, 225, true)): return false
			if id == "reversi":
				if not indices(r.flipped, 64, true) or r.last_move < -1 or r.last_move >= 64 or r.history.size() > 64: return false
				for previous in r.history:
					if not previous is Dictionary or not previous.get("cells") is Array or previous.cells.size() != 64 or previous.get("turn") not in [1, 2]: return false
					if not previous.get("last_move") is int or previous.last_move < -1 or previous.last_move >= 64: return false
					for cell in previous.cells:
						if not cell is int or cell < 0 or cell > 2: return false
		"snake":
			if r.body.is_empty() or r.body.size() > 324 or r.queued.size() > 4: return false
			for point in r.body:
				if not point is Vector2i or point.x < 0 or point.y < 0 or point.x >= 18 or point.y >= 18: return false
			for direction in r.queued + [r.direction]:
				if not direction is Vector2i or absi(direction.x) + absi(direction.y) != 1: return false
			if r.food.x < 0 or r.food.y < 0 or r.food.x >= 18 or r.food.y >= 18: return false
		"ludo":
			if r.planes.size() != 4 or r.turn < 0 or r.turn > 3: return false
			for planes in r.planes:
				if not planes is Array or planes.size() != 4: return false
				for step in planes:
					if not step is int or step < -1 or step > 57: return false
		"jigsaw":
			if r.dimension < 3 or r.dimension > 5 or r.order.size() != r.dimension * r.dimension: return false
			if not indices(r.order, r.order.size(), true) or not indices(r.placed, r.order.size(), true): return false
			for piece in r.placed:
				if r.order[piece] != piece: return false
			for piece in r.order + r.placed:
				if not piece is int or piece < 0 or piece >= r.order.size(): return false
		"tap_match":
			if r.tiles.is_empty() or r.tiles.size() > 1000: return false
			for tile in r.tiles:
				if not tile is Dictionary or not tile.get("rect") is Rect2 or not tile.get("layer") is int or not tile.get("type") is int or not tile.get("removed") is bool: return false
			if not indices(r.tray, MonsterCatalog.NAMES.size()) or not indices(r.solution, r.tiles.size(), true) or r.snapshots.size() > 3: return false
			for snapshot in r.snapshots:
				if not snapshot is Dictionary or not snapshot.get("removed") is Array or snapshot.removed.size() != r.tiles.size() or not indices(snapshot.get("tray"), MonsterCatalog.NAMES.size()) or not snapshot.get("score") is int: return false
				for removed in snapshot.removed:
					if not removed is bool: return false
		"uno":
			if r.hands.size() != 4 or r.discard.is_empty() or r.turn < 0 or r.turn > 3 or r.current_color < 0 or r.current_color > 3: return false
			var cards: Array = r.deck + r.discard
			for hand in r.hands:
				if not hand is Array: return false
				cards += hand
			if cards.size() != 108 or r.direction not in [-1, 1] or r.difficulty not in [0, 1, 2] or r.uno_pending < -1 or r.uno_pending > 3: return false
			if r.drawn_index < -1 or r.drawn_index >= r.hands[r.turn].size() or record.game.selected_wild < -1 or record.game.selected_wild >= r.hands[0].size(): return false
			for card in cards:
				if not card is Dictionary or not card.get("color") is int or not card.get("value") is String: return false
				if card.color < -1 or card.color > 3 or card.value not in ["0","1","2","3","4","5","6","7","8","9","skip","reverse","+2","wild","+4"]: return false
	return true

static func restore(game: Control, id: String) -> bool:
	game.set_meta("session_id", id)
	game.set_meta("session_primary_checksum", "")
	if not RULE_FIELDS.has(id) and id not in ["watermelon", "dice"]: return false
	for filename in [path(id), path(id) + ".bak"]:
		var config := ConfigFile.new()
		if config.load(filename) != OK: continue
		if not checksum_valid(config): continue
		var record: Variant = str_to_var(config.get_value("session", "payload", ""))
		# A deliberate completed checkpoint supersedes the previous backup.
		if record is Dictionary and record.get("version") == VERSION and record.get("id") == id and record.get("state") == "completed" and finite_data(record):
			if filename == path(id): game.set_meta("session_primary_checksum", config.get_value("session", "checksum", ""))
			return false
		if id in ["watermelon", "dice"]:
			if restore_physics(game, id, record):
				game.set_meta("session_restored", true)
				if filename == path(id): game.set_meta("session_primary_checksum", config.get_value("session", "checksum", ""))
				return true
			continue
		if not valid(record, game, id): continue
		assign_fields(game.rules, record.rules)
		assign_fields(game, record.game)
		if id in ["2048", "snake", "ludo"]: game.rules.rng.state = record.get("rng", 0)
		game.set_meta("session_restored", true)
		if filename == path(id): game.set_meta("session_primary_checksum", config.get_value("session", "checksum", ""))
		if id in ["ludo", "uno"]: game.rules.status = LocaleText.text("已恢复对局")
		if id in ["gomoku", "reversi"]:
			for side in range(2):
				game.board.character_textures[side] = MonsterCatalog.portrait(game.character_ids[side]) if game.character_ids[side] >= 0 else null
		if id == "ludo":
			game.game_id = "ludo_express" if game.express else "ludo"
			game.busy = game.roll_age > 0 or game.skip_wait > 0
			game.board.rolling = game.roll_age > 0
		if game.has_method("_refresh"): game._refresh()
		if id == "uno":
			game.refresh()
			game.choosing_difficulty = true
			game.page.show()
			if is_instance_valid(game.setup_panel): game.setup_panel.hide()
		return true
	return false

const FRUIT_FIELDS := "score current next aim cooldown ended danger chain chain_time"
const DIE_GAME_FIELDS := "count values history motion_enabled elapsed rolling has_result"
const DIE_PHYSICS_FIELDS := "rolling age still_time impact_wait floor_hits wall_hits dice_hits"

static func capture_physics(game: Control, id: String) -> Dictionary:
	var record := {"version": VERSION, "id": id, "state": "in_progress", "bodies": []}
	if id == "watermelon":
		var board: Control = game.board
		record.state = "completed" if board.ended else "in_progress"
		record.board = fields(board, FRUIT_FIELDS)
		for fruit in board.fruits:
			# A merge's deferred callback owns the score/body replacement transaction.
			if fruit.merging: continue
			record.bodies.append(fields(fruit, "level transform linear_velocity angular_velocity sleeping age overflow_time"))
		# Deferred merges have committed their pair reservation. Checkpoint the same
		# deterministic replacement that their callback will make, without moving bodies.
		for pair in board.pending_merges:
			if pair[2] != board.generation: continue
			var radii: Array = load("res://scripts/ui/fruit_art.gd").RADII
			var level: int = pair[0].level + 1
			var position: Vector2 = (pair[0].position + pair[1].position) * 0.5
			position.x = clampf(position.x, radii[level], board.WIDTH - radii[level])
			position.y = minf(position.y, board.HEIGHT - radii[level])
			record.bodies.append({"level": level, "transform": Transform2D(0, position), "linear_velocity": Vector2.ZERO, "angular_velocity": 0.0, "sleeping": false, "age": 0.0, "overflow_time": 0.0})
			record.board.score += (level + 1) * (level + 1)
			record.board.chain = record.board.chain + 1 if record.board.chain_time > 0 else 1
			record.board.chain_time = 1.2
	else:
		record.game = fields(game, DIE_GAME_FIELDS)
		record.physics = fields(game.board.physics, DIE_PHYSICS_FIELDS)
		record.rng = game.board.physics.rng.state
		for die in game.board.physics.bodies:
			record.bodies.append(fields(die, "transform linear_velocity angular_velocity sleeping freeze"))
	return record

static func restore_physics(game: Control, id: String, record: Variant) -> bool:
	if not record is Dictionary or record.get("version") != VERSION or record.get("id") != id or record.get("state") != "in_progress": return false
	if not record.get("bodies") is Array or not finite_data(record): return false
	if id == "watermelon":
		if not valid_fields(record.get("board"), fields(game.board, FRUIT_FIELDS)) or record.bodies.size() > 256: return false
		if record.board.current < 0 or record.board.current > 3 or record.board.next < 0 or record.board.next > 3: return false
		for fruit in record.bodies:
			if not fruit is Dictionary or fruit.size() != 7 or not fruit.get("level") is int or fruit.level < 0 or fruit.level > 10: return false
			if not fruit.get("transform") is Transform2D or not fruit.get("linear_velocity") is Vector2 or not fruit.get("angular_velocity") is float or not fruit.get("sleeping") is bool or not fruit.get("age") is float or not fruit.get("overflow_time") is float: return false
		game.board.reset()
		assign_fields(game.board, record.board)
		for fruit in record.bodies:
			var body: RigidBody2D = game.board.spawn(fruit.level, fruit.transform.origin)
			assign_fields(body, fruit)
		game.board.score_changed.emit(game.board.score)
		game.board.preview_changed.emit(game.board.current, game.board.next)
	else:
		if not valid_fields(record.get("game"), fields(game, DIE_GAME_FIELDS)) or not valid_fields(record.get("physics"), fields(game.board.physics, DIE_PHYSICS_FIELDS)): return false
		if record.game.count < 1 or record.game.count > 3 or record.bodies.size() != record.game.count: return false
		for die in record.bodies:
			if not die is Dictionary or die.size() != 5 or not die.get("transform") is Transform3D or not die.get("linear_velocity") is Vector3 or not die.get("angular_velocity") is Vector3 or not die.get("sleeping") is bool or not die.get("freeze") is bool: return false
		assign_fields(game, record.game)
		game.board.reset_dice(game.count)
		assign_fields(game.board.physics, record.physics)
		game.board.physics.rng.state = record.get("rng", 0)
		for index in range(record.bodies.size()): assign_fields(game.board.physics.bodies[index], record.bodies[index])
		game._refresh()
	return true

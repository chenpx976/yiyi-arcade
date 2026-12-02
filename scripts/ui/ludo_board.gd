class_name LudoBoard
extends BoardCanvas

const COLORS := [Color("e96552"), Color("e9ad24"), Color("62b58c"), Color("4a9ecb")]
const BACKGROUND: Texture2D = preload("res://assets/ludo/forest-background.png")
const PLANE_ATLAS: Texture2D = preload("res://assets/ludo/forest-monsters-atlas.png")
const TILE_ATLAS: Texture2D = preload("res://assets/ludo/forest-tiles-atlas.png")
const DICE_ATLAS: Texture2D = preload("res://assets/ludo/dice-atlas.png")
var dice_textures: Array[AtlasTexture] = []
var character_textures: Array[Texture2D] = [null, null, null, null]
var plane_textures: Array[AtlasTexture] = []
var tile_textures: Array[AtlasTexture] = []
const AIRPORTS := ["珊瑚机场", "暖阳机场", "薄荷机场", "晴空机场"]
var rules: LudoRules
var animation := 1.0
var selected := -1
var interactive := false
var can_roll := false
var view_turn := 0
var rolling := false
var dice_value := 1
var age := 0.0
var anim_player := -1
var anim_piece := -1
var anim_points: Array[Vector2] = []
var captured: Array[Dictionary] = []
var return_progress := 1.0
var arrival := 0.0
var arrival_point := Vector2.ZERO
var arrival_text := ""
var move_text := ""

const TRACK := [Vector2i(6, 13), Vector2i(6, 12), Vector2i(6, 11), Vector2i(6, 10), Vector2i(6, 9), Vector2i(5, 8), Vector2i(4, 8), Vector2i(3, 8), Vector2i(2, 8), Vector2i(1, 8), Vector2i(0, 8), Vector2i(0, 7), Vector2i(0, 6), Vector2i(1, 6), Vector2i(2, 6), Vector2i(3, 6), Vector2i(4, 6), Vector2i(5, 6), Vector2i(6, 5), Vector2i(6, 4), Vector2i(6, 3), Vector2i(6, 2), Vector2i(6, 1), Vector2i(6, 0), Vector2i(7, 0), Vector2i(8, 0), Vector2i(8, 1), Vector2i(8, 2), Vector2i(8, 3), Vector2i(8, 4), Vector2i(8, 5), Vector2i(9, 6), Vector2i(10, 6), Vector2i(11, 6), Vector2i(12, 6), Vector2i(13, 6), Vector2i(14, 6), Vector2i(14, 7), Vector2i(14, 8), Vector2i(13, 8), Vector2i(12, 8), Vector2i(11, 8), Vector2i(10, 8), Vector2i(9, 8), Vector2i(8, 9), Vector2i(8, 10), Vector2i(8, 11), Vector2i(8, 12), Vector2i(8, 13), Vector2i(8, 14), Vector2i(7, 14), Vector2i(6, 14)]

func _ready() -> void:
	super._ready()
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for player in range(4):
		plane_textures.append(atlas_part(PLANE_ATLAS, player % 2, player / 2, 2, 2))
	for value in range(6):
		dice_textures.append(atlas_part(DICE_ATLAS, value % 3, value / 3, 3, 2))
	for row in range(4):
		for column in range(4):
			tile_textures.append(atlas_part(TILE_ATLAS, column, row, 4, 4))

func atlas_part(texture: Texture2D, column: int, row: int, columns: int, rows: int) -> AtlasTexture:
	var sprite := AtlasTexture.new()
	sprite.atlas = texture
	var cell := Vector2(texture.get_size()) / Vector2(columns, rows)
	sprite.region = Rect2(Vector2(column, row) * cell, cell)
	sprite.filter_clip = true
	return sprite

func grid_point(point: Vector2) -> Vector2:
	return (Vector2.ONE * 0.02 + (point + Vector2.ONE * 0.5) * (0.96 / 15)) * size

func ring(index: int) -> Vector2:
	return grid_point(Vector2(TRACK[index]))

func position_for(player: int, piece: int, progress: int) -> Vector2:
	if progress < 0:
		var origin: Vector2 = [Vector2(1.2, 10), Vector2(1.2, 1.2), Vector2(10, 1.2), Vector2(10, 10)][player]
		return grid_point(origin + Vector2(piece % 2, piece / 2) * 2.5)
	if progress >= 52:
		var step := progress - 52
		return grid_point([Vector2(7, 13 - step), Vector2(1 + step, 7), Vector2(7, 1 + step), Vector2(13 - step, 7)][player])
	return ring(LudoRules.track_index(player, progress))

func dice_rect() -> Rect2:
	return Rect2(size * 0.5 - Vector2.ONE * size.x * 0.064, Vector2.ONE * size.x * 0.128)

func reset_effects() -> void:
	animation = 1
	return_progress = 1
	captured.clear()
	arrival = 0
	selected = -1
	rolling = false
	dice_value = 1
	queue_redraw()

func animate_move(player: int, piece: int, before: int, path: Array[int]) -> void:
	anim_player = player
	anim_piece = piece
	anim_points.clear()
	anim_points.append(position_for(player, piece, before) / size)
	for progress in path:
		anim_points.append(position_for(player, piece, progress) / size)
	animation = 0
	arrival = 0
	return_progress = 0 if not captured.is_empty() else 1
	var target: int = path.back()
	move_text = LocaleText.text("冒险完成！") if target == 57 else (LocaleText.text("冒险出发！") if before < 0 else ((LocaleText.text("伙伴冲刺！") if character_textures[player] != null else [LocaleText.text("蘑菇头槌！"), LocaleText.text("小猪冲撞！"), LocaleText.text("黏液弹击！"), LocaleText.text("蓝菇旋击！")][player]) if not captured.is_empty() else (LocaleText.text("专属航线 · 飞跃！") if path.size() > 1 and abs(path[-1] - path[-2]) > 4 else (LocaleText.text("同色跳跃！") if path.size() > 1 and abs(path[-1] - path[-2]) > 1 else LocaleText.text("航点抵达")))))

func _process(delta: float) -> void:
	age += delta
	var active := rules != null
	if animation < 1:
		animation = minf(1, animation + delta / maxf(0.35, anim_points.size() * 0.085))
		if animation == 1:
			arrival = 1
			arrival_point = anim_points.back()
			arrival_text = move_text
	elif return_progress < 1:
		return_progress = minf(1, return_progress + delta / 0.45)
	if arrival > 0:
		arrival = maxf(0, arrival - delta * 0.85)
	if active:
		queue_redraw()

func _draw() -> void:
	if not has_meta("immersive_scene"):
		draw_texture_rect(BACKGROUND, Rect2(Vector2.ZERO, size), false)
	if rules == null or tile_textures.is_empty():
		return
	var unit := size.x * 0.96 / 15
	# Airport aprons: distinct names, hangars, runway markings and finished-plane lights.
	for player in range(4):
		_draw_airport(player, unit)
	var track_points := PackedVector2Array()
	for i in range(53):
		track_points.append(ring(i % 52))
	draw_polyline(track_points, Color("6eaca1", 0.22), unit * 0.78, true)
	for i in range(52):
		var pos := ring(i)
		var rect := Rect2(pos - Vector2.ONE * unit * 0.51, Vector2.ONE * unit * 1.02)
		draw_texture_rect(tile_textures[i % 4], rect, false)
		if i % 13 == 0:
			draw_arc(pos, unit * 0.35, 0, TAU, 24, COLORS[i / 13], maxf(1.5, unit * 0.07), true)
	for player in range(4):
		for progress in range(52, 57):
			var pos := position_for(player, 0, progress)
			var direction := (size * 0.5 - pos).normalized()
			draw_set_transform(pos, direction.angle() + PI / 2)
			draw_texture_rect(tile_textures[4 + player], Rect2(-Vector2.ONE * unit * 0.50, Vector2.ONE * unit), false)
			draw_set_transform(Vector2.ZERO)
	_draw_preview(unit)
	_draw_arrival(unit)
	_draw_dice()
	for player in range(4):
		for piece in range(4):
			if player == anim_player and piece == anim_piece and animation < 1:
				continue
			var returning := false
			for entry in captured:
				if entry.player == player and entry.piece == piece and return_progress < 1:
					returning = true
			if returning:
				continue
			var progress: int = rules.planes[player][piece]
			# Finished aircraft are represented by the airport's four arrival lights.
			if progress == 57:
				continue
			var pos := position_for(player, piece, progress)
			if progress >= 0:
				pos += Vector2(piece % 2 - 0.5, piece / 2 - 0.5) * unit * 0.20
			if interactive and player == rules.turn and piece in rules.legal_pieces():
				var radius := unit * (0.55 + sin(age * 4) * 0.035)
				draw_circle(pos, radius, Color(COLORS[player], 0.12))
				draw_arc(pos, radius, 0, TAU, 32, COLORS[player], 2.5 if piece == selected else 1.3, true)
			_draw_plane(pos, player, piece, unit * 0.44, 0.0)
	_draw_flight(unit)

func _draw_airport(player: int, unit: float) -> void:
	var first := position_for(player, 0, -1)
	var active := player == view_turn
	# The airport island is painted into the board. Pads and runway use the same enamel atlas.
	var runway := Rect2(first + Vector2(unit * 0.65, -unit * 0.33), Vector2(unit * 1.20, unit * 3.16))
	draw_texture_rect(tile_textures[8 + player], runway, false)
	for piece in range(4):
		var pos := position_for(player, piece, -1)
		draw_texture_rect(tile_textures[12 + player], Rect2(pos - Vector2.ONE * unit * 0.80, Vector2.ONE * unit * 1.60), false)
		if active and can_roll:
			draw_arc(pos, unit * 0.72, 0, TAU, 32, Color(COLORS[player], 0.40 + sin(age * 4) * 0.15), 1.5, true)
		if rules.planes[player][piece] != -1:
			text_at(str(piece + 1), pos, maxi(9, int(unit * 0.40)), COLORS[player].darkened(0.2))
		var light := first + Vector2(unit * (-0.27 + piece * 1.02), unit * 3.20)
		draw_circle(light, unit * 0.10, COLORS[player] if rules.planes[player][piece] == 57 else Color("c8bfa0"))

# Monsters stay upright; motion is squash/stretch rather than aircraft heading.
func _draw_plane(pos: Vector2, player: int, piece: int, radius: float, rotation: float, alpha: float = 1.0, motion: float = -1.0, hurt: bool = false) -> void:
	var edge := radius * 2.95
	var rect := Rect2(-Vector2.ONE * edge * 0.5, Vector2.ONE * edge)
	var stretch := Vector2.ONE
	var tilt := rotation
	if motion >= 0:
		var spring := sin(motion * PI)
		var strength := 0.32 if player == 2 else 0.16
		stretch = Vector2(1.0 - spring * strength, 1.0 + spring * strength)
		tilt += sin(motion * TAU) * (0.24 if player == 1 else 0.12)
	else:
		var breath := sin(age * 2.5 + piece + player) * (0.045 if player == 2 else 0.018)
		stretch = Vector2(1.0 + breath, 1.0 - breath)
		if player == anim_player and piece == anim_piece and arrival > 0.7:
			var squash := sin((1.0 - arrival) / 0.3 * PI) * 0.22
			stretch = Vector2(1.0 + squash, 1.0 - squash)
	if hurt:
		stretch *= Vector2(1.15, 0.80)
	draw_set_transform(pos + Vector2(0, radius * 0.85), 0, Vector2(1, 0.3))
	draw_circle(Vector2.ZERO, radius * 0.80, Color(0.15, 0.21, 0.18, alpha * 0.20))
	draw_set_transform(pos, tilt, stretch)
	var portrait := character_textures[player]
	if portrait != null:
		var fitted := portrait.get_size() * (radius * 2.05 / maxf(portrait.get_width(), portrait.get_height()))
		# Shared portraits are tightly cropped; original atlas cells include padding.
		draw_circle(Vector2(0, radius * 0.5), radius * 0.82, Color(COLORS[player], alpha * 0.7), true, -1, true)
		draw_texture_rect(portrait, Rect2(-fitted * 0.5, fitted), false, Color(1, 0.65 if hurt else 1.0, 0.65 if hurt else 1.0, alpha))
	else:
		draw_texture_rect(plane_textures[player], rect, false, Color(1, 0.65 if hurt else 1.0, 0.65 if hurt else 1.0, alpha))
	draw_set_transform(Vector2.ZERO)
	var badge := pos + Vector2(radius * 0.95, radius * 0.95)
	draw_circle(badge, radius * 0.49, Color(COLORS[player], alpha))
	draw_circle(badge, radius * 0.37, Color(1, 0.98, 0.9, alpha))
	text_at(str(piece + 1), badge, maxi(8, int(radius * 0.70)), Color(COLORS[player].darkened(0.4), alpha))

func _draw_dice() -> void:
	var rect := dice_rect()
	var angle := sin(age * 45) * 0.20 if rolling else 0.0
	var bounce := absf(sin(age * 22)) * size.x * 0.012 if rolling else 0.0
	var center := rect.get_center() - Vector2(0, bounce)
	if can_roll:
		draw_arc(size * 0.5, size.x * (0.080 + sin(age * 4) * 0.003), 0, TAU, 48, COLORS[view_turn], 2, true)
	var edge := rect.size.x * 1.25
	draw_set_transform(center, angle)
	draw_texture_rect(dice_textures[clampi(dice_value, 1, 6) - 1], Rect2(-Vector2.ONE * edge * 0.5, Vector2.ONE * edge), false)
	draw_set_transform(Vector2.ZERO)

func _draw_preview(unit: float) -> void:
	if not interactive or selected < 0:
		return
	var progress: int = rules.planes[rules.turn][selected]
	var destination := rules.destination(progress)
	var previous := position_for(rules.turn, selected, progress)
	var direction := 1
	for step in range(rules.die if progress >= 0 else 1):
		if progress == 57:
			direction = -1
		progress = progress + direction if progress >= 0 else 0
		var next := position_for(rules.turn, selected, progress)
		draw_dashed_line(previous, next, Color(COLORS[rules.turn], 0.8), 2, maxf(3, unit * 0.16), true)
		draw_circle(next, unit * 0.10, COLORS[rules.turn])
		previous = next
	var target := position_for(rules.turn, selected, destination)
	if destination != progress:
		draw_dashed_line(previous, target, COLORS[rules.turn], 2, maxf(4, unit * 0.24), true)
	draw_arc(target, unit * (0.53 + sin(age * 5) * 0.03), 0, TAU, 32, COLORS[rules.turn], 2.5, true)

func _draw_flight(unit: float) -> void:
	if animation < 1 and anim_points.size() > 1:
		var t := animation * (anim_points.size() - 1)
		var segment := mini(int(t), anim_points.size() - 2)
		var local := t - segment
		var start := anim_points[segment] * size
		var end := anim_points[segment + 1] * size
		var pos := start.lerp(end, smoothstep(0, 1, local))
		pos.y -= sin(local * PI) * minf(size.x * 0.09, maxf(unit * (0.65 if anim_player == 2 else 0.40), start.distance_to(end) * 0.3))
		draw_line(start, pos, Color(COLORS[anim_player], 0.28), unit * 0.18, true)
		_draw_plane(pos, anim_player, anim_piece, unit * 0.55, 0.0, 1.0, local)
	for entry in captured:
		if return_progress >= 1:
			continue
		var start: Vector2 = entry.origin * size
		var end := position_for(entry.player, entry.piece, -1)
		var t := return_progress
		var pos := start.lerp(end, smoothstep(0, 1, t))
		pos.y -= sin(t * PI) * size.x * 0.10
		# Victims remain still until impact, then wobble and tumble back to camp.
		var struck := animation >= 1
		var tilt := sin(t * TAU * 2) * 0.55 if struck else 0.0
		_draw_plane(pos, entry.player, entry.piece, unit * 0.42, tilt, 0.85 if struck else 1.0, t if struck else -1.0, struck and t < 0.35)
		if struck:
			for star in range(3):
				var angle := t * TAU * 2 + star * TAU / 3
				var point := pos + Vector2(cos(angle), sin(angle) * 0.35 - 1.0) * unit * 0.65
				draw_line(point - Vector2(unit * 0.10, 0), point + Vector2(unit * 0.10, 0), Color("ffe39b"), 2, true)
				draw_line(point - Vector2(0, unit * 0.10), point + Vector2(0, unit * 0.10), Color("ffe39b"), 2, true)

func _draw_arrival(unit: float) -> void:
	if arrival <= 0:
		return
	var pos := arrival_point * size
	var phase := 1 - arrival
	for i in range(12):
		var angle := i * TAU / 12
		var offset := Vector2(cos(angle), sin(angle)) * unit * (0.5 + phase * 0.55)
		if anim_player == 2:
			draw_circle(pos + offset, unit * 0.12 * arrival, Color("91e746", arrival * 0.8))
		elif anim_player == 1:
			draw_arc(pos, unit * (0.5 + phase * 0.55), angle, angle + 0.25, 4, Color("ffd166", arrival), 2, true)
		else:
			draw_line(pos + offset, pos + offset * 1.18, Color(COLORS[anim_player], arrival), maxf(1, unit * 0.07), true)

func piece_at(point: Vector2) -> int:
	var nearest := -1
	var distance := maxf(22, size.x * 0.04)
	for piece in rules.legal_pieces():
		var pos := position_for(rules.turn, piece, rules.planes[rules.turn][piece])
		var candidate := (pos - point * size).length()
		if candidate < distance:
			distance = candidate
			nearest = piece
	return nearest

class_name LudoBoard
extends BoardCanvas

const COLORS := [Color("cf705f"), Color("d6ad4c"), Color("649c79"), Color("6b98bb")]
var rules: LudoRules
var animation := 1.0
var selected := -1
var interactive := false
var from := Vector2.ZERO
var anim_player := -1
var anim_piece := -1
var anim_points: Array[Vector2] = []

const TRACK := [Vector2i(6, 13), Vector2i(6, 12), Vector2i(6, 11), Vector2i(6, 10), Vector2i(6, 9), Vector2i(5, 8), Vector2i(4, 8), Vector2i(3, 8), Vector2i(2, 8), Vector2i(1, 8), Vector2i(0, 8), Vector2i(0, 7), Vector2i(0, 6), Vector2i(1, 6), Vector2i(2, 6), Vector2i(3, 6), Vector2i(4, 6), Vector2i(5, 6), Vector2i(6, 5), Vector2i(6, 4), Vector2i(6, 3), Vector2i(6, 2), Vector2i(6, 1), Vector2i(6, 0), Vector2i(7, 0), Vector2i(8, 0), Vector2i(8, 1), Vector2i(8, 2), Vector2i(8, 3), Vector2i(8, 4), Vector2i(8, 5), Vector2i(9, 6), Vector2i(10, 6), Vector2i(11, 6), Vector2i(12, 6), Vector2i(13, 6), Vector2i(14, 6), Vector2i(14, 7), Vector2i(14, 8), Vector2i(13, 8), Vector2i(12, 8), Vector2i(11, 8), Vector2i(10, 8), Vector2i(9, 8), Vector2i(8, 9), Vector2i(8, 10), Vector2i(8, 11), Vector2i(8, 12), Vector2i(8, 13), Vector2i(8, 14), Vector2i(7, 14), Vector2i(6, 14)]
func grid_point(point: Vector2) -> Vector2:
	return (Vector2.ONE * 0.045 + (point + Vector2.ONE * 0.5) * (0.91 / 15)) * size

func ring(index: int) -> Vector2:
	return grid_point(Vector2(TRACK[index]))

func position_for(player: int, piece: int, progress: int) -> Vector2:
	if progress < 0:
		var origin: Vector2 = [Vector2(1.2, 10), Vector2(1.2, 1.2), Vector2(10, 1.2), Vector2(10, 10)][player]
		return grid_point(origin + Vector2(piece % 2, piece / 2) * 2.5)
	if progress >= 52:
		var step := progress - 52
		var point: Vector2 = [Vector2(7, 13 - step), Vector2(1 + step, 7), Vector2(7, 1 + step), Vector2(13 - step, 7)][player]
		return grid_point(point)
	return ring(LudoRules.track_index(player, progress))

func animate_move(player: int, piece: int, before: int, path: Array[int]) -> void:
	anim_player = player
	anim_piece = piece
	anim_points.clear()
	anim_points.append(position_for(player, piece, before) / size)
	for progress in path:
		anim_points.append(position_for(player, piece, progress) / size)
	animation = 0

func _process(delta: float) -> void:
	if animation < 1:
		animation = minf(1, animation + delta / maxf(0.35, anim_points.size() * 0.085))
		queue_redraw()

func _draw() -> void:
	draw_style_box(ArcadeUI.style(Color("fff9eb"), 24), Rect2(Vector2.ZERO, size))
	var radius := size.x * 0.025
	for i in range(52):
		var pos := ring(i)
		draw_style_box(ArcadeUI.style(COLORS[i % 4].lightened(0.55), 3), Rect2(pos - Vector2.ONE * radius, Vector2.ONE * radius * 2))
		if i % 13 == 0:
			draw_arc(pos, radius + 2, 0, TAU, 16, COLORS[i / 13], 2, true)
	for player in range(4):
		var launch := position_for(player, 0, -1)
		draw_style_box(ArcadeUI.style(COLORS[player].lightened(0.65), 14), Rect2(launch - size * 0.062, size * 0.275))
		for progress in range(52, 58):
			draw_circle(position_for(player, 0, progress), radius, COLORS[player].lightened(0.25))
		var start := ring(LudoRules.track_index(player, 16))
		var finish := ring(LudoRules.track_index(player, 28))
		draw_line(start, finish, Color(COLORS[player], 0.12), 2, true)
	text_at("飞", size * 0.5, int(size.x * 0.035), ArcadeUI.GREEN)
	if rules == null:
		return
	if interactive and selected >= 0:
		var start := position_for(rules.turn, selected, rules.planes[rules.turn][selected])
		var target := position_for(rules.turn, selected, rules.destination(rules.planes[rules.turn][selected]))
		draw_line(start, target, Color("d9a54a"), 3, true)
		draw_arc(target, radius * 1.6, 0, TAU, 32, Color("d9a54a"), 3, true)
	for player in range(4):
		for piece in range(4):
			var pos := position_for(player, piece, rules.planes[player][piece])
			if player == anim_player and piece == anim_piece and animation < 1 and anim_points.size() > 1:
				var t := animation * (anim_points.size() - 1)
				var segment := mini(int(t), anim_points.size() - 2)
				pos = anim_points[segment].lerp(anim_points[segment + 1], t - segment) * size
			elif rules.planes[player][piece] >= 0:
				pos += Vector2(piece % 2 - 0.5, piece / 2 - 0.5) * radius * 0.6
			if interactive and player == rules.turn and piece in rules.legal_pieces():
				draw_arc(pos, radius * 1.45, 0, TAU, 24, Color("d9a54a"), 3 if piece == selected else 1.5, true)
			draw_circle(pos + Vector2(0, 2), radius * 1.18, Color(0, 0, 0, 0.13))
			draw_circle(pos, radius * 1.15, COLORS[player])
			text_at(str(piece + 1), pos, maxi(10, int(radius * 1.3)), Color.WHITE)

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

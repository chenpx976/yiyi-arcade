class_name ChessBoard
extends BoardCanvas

var reversi := false
var cells: Array[int] = []
var legal: Array[int] = []
var winning: Array[int] = []
var selected := -1
var preview_player := 1
var preview_flips: Array[int] = []
var last_move := -1
var animated: Array[int] = []
var animation := 1.0
var character_textures: Array[Texture2D] = [null, null]

func _ready() -> void:
	super._ready()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func animate(indices: Array[int]) -> void:
	animated = indices.duplicate()
	animation = 0

func _process(delta: float) -> void:
	if animation < 1:
		animation = minf(1, animation + delta * 3.5)
		queue_redraw()

# Drawing and hit testing use the same inset, leaving room for edge stones.
func grid_rect() -> Rect2:
	var inset := 0.055 if reversi else 0.065
	return Rect2(size * inset, size * (1.0 - inset * 2.0))

func cell_at(point: Vector2) -> int:
	var n := 8 if reversi else 15
	var rect := grid_rect()
	var local := point * size
	var step := rect.size / (n if reversi else n - 1)
	var hit_rect := rect if reversi else rect.grow(step.x * 0.5)
	if not hit_rect.has_point(local):
		return -1
	var p := (local - rect.position) / step
	var coord := Vector2i(floori(p.x), floori(p.y)) if reversi else Vector2i(roundi(p.x), roundi(p.y))
	if coord.x < 0 or coord.y < 0 or coord.x >= n or coord.y >= n:
		return -1
	return coord.y * n + coord.x

func point_at(index: int) -> Vector2:
	var n := 8 if reversi else 15
	var coord := Vector2(index % n, index / n)
	var rect := grid_rect()
	return rect.position + ((coord + Vector2.ONE * 0.5) / n if reversi else coord / (n - 1)) * rect.size

func _draw() -> void:
	var n := 8 if reversi else 15
	var rect := grid_rect()
	var step := rect.size.x / (n if reversi else n - 1)
	var grid_color := Color("193c2b") if reversi else Color("806039")
	if not has_meta("immersive_scene"):
		draw_style_box(ArcadeUI.style(Color("244d38") if reversi else Color("dfb878"), 14, Color("183c2a") if reversi else Color("b38b51")), Rect2(Vector2.ZERO, size))
	if reversi:
		draw_rect(rect, Color("398357"))
	for i in range(n + 1 if reversi else n):
		var offset := i * step
		draw_line(rect.position + Vector2(offset, 0), Vector2(rect.position.x + offset, rect.end.y), grid_color, 1, true)
		draw_line(rect.position + Vector2(0, offset), Vector2(rect.end.x, rect.position.y + offset), grid_color, 1, true)
	draw_rect(rect, grid_color, false, 1.5)
	if not reversi:
		for index in [48, 56, 112, 168, 176]:
			draw_circle(point_at(index), maxf(2.0, step * 0.1), grid_color)
	for index in legal:
		if index != selected:
			draw_circle(point_at(index), step * 0.085, Color(1, 1, 1, 0.35))
	for index in range(cells.size()):
		if cells[index] == 0:
			continue
		var pos := point_at(index)
		var radius := step * 0.43
		var width := 1.0
		if index in animated and animation < 1:
			width = maxf(0.08, absf(cos(animation * PI))) if reversi else (0.6 + animation * 0.4)
		_draw_stone(pos, radius, cells[index], width)
		if index == last_move:
			var marker := Color("eeeeee") if cells[index] == 1 else Color("444444")
			if character_textures[cells[index] - 1] != null:
				draw_arc(pos, radius + 1, 0, TAU, 32, Color("b34c24"), 2, true)
			else:
				draw_rect(Rect2(pos - Vector2.ONE * radius * 0.16, Vector2.ONE * radius * 0.32), marker, false, 1.2)
		if index in preview_flips:
			draw_arc(pos, radius + 2, 0, TAU, 32, Color("f4c66a"), 2, true)
		if index in winning:
			draw_arc(pos, radius + 2, 0, TAU, 32, Color("c16529"), 2, true)
	if selected >= 0:
		var target := point_at(selected)
		# Keep the preview black/white; a broken ring distinguishes an unplayed stone.
		_draw_stone(target, step * 0.39, preview_player)
		var ring_color := Color("ffe19a") if reversi else Color("a34e23")
		for quadrant in range(4):
			var angle := quadrant * PI * 0.5 + 0.12
			draw_arc(target, step * 0.49, angle, angle + PI * 0.5 - 0.24, 12, ring_color, 2, true)

func _draw_stone(pos: Vector2, radius: float, player: int, width: float = 1.0) -> void:
	draw_set_transform(pos, 0, Vector2(width, 1))
	draw_circle(Vector2(0, radius * 0.12), radius, Color(0, 0, 0, 0.2))
	draw_circle(Vector2.ZERO, radius, Color("090909") if player == 1 else Color("a6a6a6"))
	draw_circle(Vector2.ZERO, maxf(1.0, radius - 1.0), Color("202020") if player == 1 else Color("fafafa"))
	draw_arc(Vector2.ZERO, radius * 0.72, PI * 1.12, PI * 1.65, 16, Color("494949") if player == 1 else Color.WHITE, 1.2, true)
	var portrait := character_textures[player - 1]
	if portrait != null:
		var fitted := portrait.get_size() * (radius * 1.65 / maxf(portrait.get_width(), portrait.get_height()))
		draw_texture_rect(portrait, Rect2(-fitted * 0.5, fitted), false)
	draw_set_transform(Vector2.ZERO)

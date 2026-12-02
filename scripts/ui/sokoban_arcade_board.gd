class_name SokobanArcadeBoard
extends BoardCanvas

var game: ClassicGame
var character_texture: Texture2D

func _ready() -> void:
	super._ready()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
const PAPER := Color("d9dfd2")
const GOLD := Color("efbd65")
const TEAL := Color("61c6ac")

func geometry() -> Rect2:
	var r: RefCounted = game.rules
	var compact := size.y < 380
	var tile := minf((size.x - 24) / r.width, (size.y - (76 if compact else 100)) / r.height)
	var extent := Vector2(r.width, r.height) * tile
	return Rect2(Vector2((size.x - extent.x) / 2, (size.y - extent.y) / 2 + (6 if compact else 10)), extent)

func index_at(point: Vector2) -> int:
	var rect := geometry()
	var local := point * size
	if not rect.has_point(local): return -1
	var p := Vector2i((local - rect.position) / (rect.size.x / game.rules.width))
	return p.y * game.rules.width + p.x

func cell_center(index: int) -> Vector2:
	var rect := geometry()
	var tile: float = rect.size.x / game.rules.width
	return rect.position + Vector2(index % game.rules.width + 0.5, index / game.rules.width + 0.5) * tile

func slab(rect: Rect2, color: Color, radius: int = 5, border: Color = Color.TRANSPARENT) -> void:
	draw_style_box(ArcadeUI.style(color, radius, border), rect)

func _draw() -> void:
	if game == null or game.rules == null: return
	var r: RefCounted = game.rules
	var rect := geometry()
	var tile: float = rect.size.x / r.width
	var scale := tile / 50.0
	if not game.has_meta("scene_palette"):
		slab(Rect2(Vector2.ZERO, size), Color("182f36"), 22)
	# Fine architectural register, rather than decorative objects over the puzzle.
	for x in range(16, int(size.x), 24):
		for y in range(18, int(size.y), 24): draw_circle(Vector2(x, y), 0.7, Color("2a444a"))
	text_at("WAREHOUSE  /  %02d" % game.level, Vector2(size.x / 2, 26), 14, GOLD)
	var chapter := LocaleText.text("入门 · 站位与顺序") if game.level <= 4 else (LocaleText.text("进阶 · 留出通道") if game.level <= 8 else LocaleText.text("挑战 · 多箱调度"))
	if size.y >= 380: text_at(chapter, Vector2(size.x / 2, 49), 14, Color("9eb4b4"))
	slab(Rect2(rect.position + Vector2(-5, -5 + 9 * scale), rect.size + Vector2(10, 10)), Color("0c2028"), 10)
	for cell in range(r.width * r.height):
		var c := cell_center(cell)
		var box := Rect2(c - Vector2.ONE * tile * 0.5, Vector2.ONE * tile)
		if cell in r.walls:
			slab(box.grow(-0.8), Color("29464d"), 4)
			slab(Rect2(box.position + Vector2(2, 2 - 4 * scale), box.size - Vector2(4, 4)), Color("3b5960"), 4)
			draw_line(box.position + Vector2(5, 3) * scale, box.position + Vector2(tile - 5 * scale, 3 * scale), Color("567279"), maxf(1, scale))
			if cell % 3 == 0:
				draw_line(c + Vector2(-8, -3) * scale, c + Vector2(8, -3) * scale, Color("304e56"), 2 * scale)
		else:
			slab(box.grow(-0.8), PAPER if (cell % r.width + cell / r.width) % 2 == 0 else Color("cfd7cd"), 3)
			draw_circle(c + Vector2(-tile * 0.36, tile * 0.35), maxf(0.7, scale), Color("aebcaf"))
			if cell in r.goals:
				slab(box.grow(-tile * 0.12), Color("c5bb91"), 5)
				draw_arc(c, tile * 0.23, 0, TAU, 32, Color("947842"), 2 * scale, true)
				draw_line(c + Vector2(-5, 0) * scale, c + Vector2(5, 0) * scale, Color("947842"), 2 * scale)
				draw_line(c + Vector2(0, -5) * scale, c + Vector2(0, 5) * scale, Color("947842"), 2 * scale)
	var duration := 0.16 if game.old_boxes != r.boxes else 0.12
	var progress := clampf(1 - game.motion / duration, 0, 1)
	var eased := progress * progress * (3 - 2 * progress)
	for i in range(r.boxes.size()):
		var cell: int = r.boxes[i]
		var c := cell_center(cell)
		if game.motion > 0 and i < game.old_boxes.size(): c = cell_center(game.old_boxes[i]).lerp(c, eased)
		crate(c, tile, cell in r.goals, cell in r.dead_squares)
	if not game.teaching.is_empty():
		var stand := cell_center(game.teaching.stand)
		draw_arc(stand, tile * 0.32, 0, TAU, 32, GOLD, maxf(2, scale * 2), true)
		var focus := Rect2(cell_center(game.teaching.box) - Vector2.ONE * tile * 0.44, Vector2.ONE * tile * 0.88)
		draw_rect(focus, Color("fff0b2"), false, maxf(2, scale * 2))
	var person := cell_center(r.player)
	if game.motion > 0: person = cell_center(game.old_player).lerp(person, eased)
	worker(person, tile, sin(progress * PI) if game.motion > 0 else 0)
	if game.hint_direction != Vector2i.ZERO:
		var origin := cell_center(r.player)
		var d := Vector2(game.hint_direction)
		var target := origin + d * tile * 0.75
		draw_line(origin + d * tile * 0.22, target, Color("fff0b2"), 4 * scale, true)
		var normal := Vector2(-d.y, d.x)
		draw_polyline(PackedVector2Array([target - d * 9 * scale + normal * 6 * scale, target, target - d * 9 * scale - normal * 6 * scale]), GOLD, 3 * scale, true)
	if r.won:
		text_at(LocaleText.text("✓  配送完成 · 下一站？"), Vector2(size.x / 2, size.y - 23), 18, TEAL)
	else:
		text_at(LocaleText.text("滑动移动  ·  点相邻格也可以"), Vector2(size.x / 2, size.y - 22), 13, Color("a7bfbe"))

func crate(c: Vector2, tile: float, docked: bool, dead: bool) -> void:
	var s := tile / 50.0
	var edge := tile * 0.77
	var rect := Rect2(c - Vector2.ONE * edge / 2, Vector2.ONE * edge)
	slab(Rect2(rect.position + Vector2(0, 4 * s), rect.size), Color("6f583b"), 5)
	slab(rect, Color("cca267") if not docked else Color("4c9c86"), 5, Color("f2d8a6") if not docked else Color("a7e6cb"))
	var inner := rect.grow(-5 * s)
	slab(inner, Color("b98b50") if not docked else Color("377e6c"), 2)
	for n in [-1, 0, 1]:
		draw_line(c + Vector2(-12, n * 8) * s, c + Vector2(12, n * 8) * s, Color("d5ae71") if not docked else Color("55ab91"), s)
	draw_line(inner.position + Vector2(2, 2) * s, inner.end - Vector2(2, 2) * s, Color("e8c68b") if not docked else Color("80cfb1"), 5 * s, true)
	for offset in [Vector2(-14, -14), Vector2(14, -14), Vector2(-14, 14), Vector2(14, 14)]: draw_circle(c + offset * s, 1.2 * s, Color("775b3a") if not docked else Color("215e54"))
	draw_circle(c + Vector2(12, -12) * s, 3.5 * s, TEAL if docked else GOLD)
	if docked:
		draw_polyline(PackedVector2Array([c + Vector2(-5, 0) * s, c + Vector2(-1, 4) * s, c + Vector2(7, -5) * s]), Color("e5fff1"), 2.5 * s, true)
	elif dead:
		draw_circle(c + Vector2(12, -12) * s, 5 * s, Color("d96c51"))
		text_at("!", c + Vector2(12, -12) * s, maxi(9, int(10 * s)), Color.WHITE)

func worker(c: Vector2, tile: float, bob: float) -> void:
	if character_texture != null:
		draw_circle(c + Vector2(0, tile * 0.22), tile * 0.29, Color(0.08, 0.18, 0.2, 0.2))
		var fitted := character_texture.get_size() * (tile * 0.78 / maxf(character_texture.get_width(), character_texture.get_height()))
		draw_texture_rect(character_texture, Rect2(c - fitted * 0.5 - Vector2(0, bob * tile * 0.04), fitted), false)
		return
	var s := tile / 50.0
	draw_set_transform(c, 0, Vector2(s, s))
	draw_ellipse_shadow()
	var y := -bob * 2
	slab(Rect2(-11, 8 + y, 8, 8), Color("203e4b"), 3)
	slab(Rect2(3, 8 - y, 8, 8), Color("203e4b"), 3)
	slab(Rect2(-13, -4 + y, 26, 18), Color("377f91"), 7)
	draw_line(Vector2(-7, 0 + y), Vector2(-7, 9 + y), Color("a0ddd7"), 3)
	draw_line(Vector2(7, 0 + y), Vector2(7, 9 + y), Color("a0ddd7"), 3)
	draw_circle(Vector2(0, -8 + y), 11, Color("f0c49b"))
	draw_circle(Vector2(-4 + game.facing.x * 2, -7 + y + game.facing.y), 1.6, Color("263c43"))
	draw_circle(Vector2(4 + game.facing.x * 2, -7 + y + game.facing.y), 1.6, Color("263c43"))
	slab(Rect2(-13, -20 + y, 26, 10), GOLD, 5)
	slab(Rect2(-16, -13 + y, 32, 4), Color("f7d58b"), 2)
	draw_line(Vector2(0, -19 + y), Vector2(0, -12 + y), Color("bc8e46"), 2)
	draw_set_transform(Vector2.ZERO)

func draw_ellipse_shadow() -> void:
	draw_circle(Vector2(0, 9), 15, Color(0.08, 0.18, 0.2, 0.2))

class_name TapMatchBoard
extends BoardCanvas

var rules: TapMatchRules
var hint := -1
var flash := 0.0
var flying := -1
var fly_from := Vector2.ZERO
var fly_to := Vector2.ZERO
var fly_progress := 1.0
var sprites: Array[AtlasTexture] = []

func _ready() -> void:
	super._ready()
	for id in range(MonsterCatalog.NAMES.size()):
		sprites.append(MonsterCatalog.portrait(id))

func _process(delta: float) -> void:
	if fly_progress < 1:
		fly_progress = minf(1, fly_progress + delta * 5)
		queue_redraw()
	if flash > 0:
		flash = maxf(0, flash - delta * 2)
		queue_redraw()

func hit(point: Vector2) -> int:
	for i in range(rules.tiles.size() - 1, -1, -1):
		if not rules.tiles[i].removed and rules.tiles[i].rect.has_point(point):
			return i
	return -1

func _draw() -> void:
	if not has_meta("immersive_scene"):
		draw_style_box(ArcadeUI.style(Color("dce8c8"), 24), Rect2(Vector2.ZERO, size))
	if rules == null:
		return
	for i in range(rules.tiles.size()):
		var tile: Dictionary = rules.tiles[i]
		if tile.removed:
			continue
		var rect := Rect2(tile.rect.position * size, tile.rect.size * size)
		draw_style_box(ArcadeUI.style(Color("a8b094"), 9), Rect2(rect.position + Vector2(0, 4), rect.size))
		draw_style_box(ArcadeUI.style(Color("fff7dd") if rules.available(i) else Color("c5c9b2"), 9, Color("d99b36") if i == hint else Color("d5c89d")), rect)
		_draw_monster(tile.type, rect.grow(-rect.size.x * 0.08), Color.WHITE if rules.available(i) else Color(0.65, 0.7, 0.6))
	if hint >= 0 and hint < rules.tiles.size() and not rules.tiles[hint].removed:
		var hinted: Dictionary = rules.tiles[hint]
		draw_rect(Rect2(hinted.rect.position * size, hinted.rect.size * size).grow(2), Color("d99b36"), false, 4)
	var slot := size.x * 0.116
	for i in range(7):
		var rect := Rect2(Vector2(size.x * 0.055 + i * slot * 1.09, size.y * 0.85), Vector2.ONE * slot)
		draw_style_box(ArcadeUI.style(Color("fff8e5") if rules.tray.size() < 6 else Color("f3d3ba"), 10), rect)
		if i < rules.tray.size():
			_draw_monster(rules.tray[i], rect.grow(-3))
	if fly_progress < 1 and flying >= 0:
		var t := 1 - pow(1 - fly_progress, 3)
		var center := fly_from.lerp(fly_to, t) * size
		center.y -= sin(fly_progress * PI) * size.y * 0.08
		var edge := size.x * 0.12
		var rect := Rect2(center - Vector2.ONE * edge / 2, Vector2.ONE * edge)
		draw_style_box(ArcadeUI.style(Color("fff7dd"), 9), rect)
		_draw_monster(flying, rect.grow(-3))
	if flash > 0:
		text_at(LocaleText.text("+100  三消！"), Vector2(size.x * 0.5, size.y * (0.79 - (1 - flash) * 0.05)), int(size.x * 0.055), Color(0.2, 0.5, 0.3, flash))

func fly(kind: int, origin: Vector2, slot: int) -> void:
	flying = kind
	fly_from = origin
	fly_to = Vector2(0.055 + slot * 0.116 * 1.09 + 0.058, 0.908)
	fly_progress = 0

func _draw_monster(id: int, rect: Rect2, tint: Color = Color.WHITE) -> void:
	var texture := sprites[id]
	var natural := texture.get_size()
	var fitted := natural * minf(rect.size.x / natural.x, rect.size.y / natural.y)
	draw_texture_rect(texture, Rect2(rect.get_center() - fitted * 0.5, fitted), false, tint)

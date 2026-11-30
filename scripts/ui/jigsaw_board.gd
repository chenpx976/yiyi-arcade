class_name JigsawBoard
extends BoardCanvas

var rules: JigsawRules
var picture: Texture2D = preload("res://assets/jigsaw/woodland-village.png")
var page := 0
var selected := -1
var drag_point := Vector2.ZERO
var dragging := false
var preview := false
var hint := -1
var flash := 0.0

func target_rect() -> Rect2:
	return Rect2(Vector2(size.x * 0.04, size.x * 0.025), Vector2.ONE * size.x * 0.92)

func target_at(point: Vector2) -> int:
	var rect := target_rect()
	var local := point * size
	if not rect.has_point(local):
		return -1
	var cell := Vector2i((local - rect.position) / rect.size * rules.dimension)
	return cell.y * rules.dimension + cell.x

func visible_pieces() -> Array[int]:
	var remaining := rules.remaining()
	var last_page := maxi(0, (remaining.size() - 1) / 4)
	page = mini(page, last_page)
	var result: Array[int] = []
	for i in range(page * 4, mini(page * 4 + 4, remaining.size())):
		result.append(remaining[i])
	return result

func tray_rect(index: int) -> Rect2:
	return Rect2(Vector2(size.x * (0.06 + index * 0.23), size.y - size.x * 0.22), Vector2.ONE * size.x * 0.19)

func piece_at(point: Vector2) -> int:
	var visible := visible_pieces()
	for i in range(visible.size()):
		if tray_rect(i).has_point(point * size):
			return visible[i]
	return -1

func _process(delta: float) -> void:
	if flash > 0:
		flash = maxf(0, flash - delta * 2)
		queue_redraw()

func draw_piece(piece: int, rect: Rect2, tint: Color = Color.WHITE) -> void:
	var image_size := Vector2(picture.get_size())
	var edge := minf(image_size.x, image_size.y)
	var crop_origin := (image_size - Vector2.ONE * edge) * 0.5
	var unit := edge / rules.dimension
	var source := Rect2(crop_origin + Vector2(piece % rules.dimension, piece / rules.dimension) * unit, Vector2.ONE * unit)
	draw_texture_rect_region(picture, rect, source, tint)
	draw_rect(rect, Color(1, 0.95, 0.8, 0.8), false, 1)

func _draw() -> void:
	draw_style_box(ArcadeUI.style(Color("e9e3d2"), 22), Rect2(Vector2.ZERO, size))
	if rules == null:
		return
	var target := target_rect()
	draw_style_box(ArcadeUI.style(Color("fff9e9"), 14), target.grow(8))
	var unit := target.size.x / rules.dimension
	for piece in range(rules.dimension * rules.dimension):
		var rect := Rect2(target.position + Vector2(piece % rules.dimension, piece / rules.dimension) * unit, Vector2.ONE * unit)
		if piece in rules.placed or preview:
			draw_piece(piece, rect, Color.WHITE if piece in rules.placed else Color(1, 1, 1, 0.6))
		else:
			draw_rect(rect.grow(-1), Color("d0d6bf"))
		if piece == hint:
			draw_rect(rect.grow(-2), Color("d9a64b"), false, 3)
	var visible := visible_pieces()
	for i in range(visible.size()):
		var rect := tray_rect(i)
		if dragging and visible[i] == selected:
			continue
		draw_style_box(ArcadeUI.style(Color("c3b99e"), 8), Rect2(rect.position + Vector2(0, 4), rect.size))
		draw_piece(visible[i], rect)
		if selected == visible[i]:
			draw_rect(rect.grow(2), Color("d9a64b"), false, 3)
	if dragging and selected >= 0:
		var edge := size.x * 0.24
		var finger := drag_point * size
		var lifted := Vector2(clampf(finger.x, edge * 0.5, size.x - edge * 0.5), maxf(edge * 0.5, finger.y - edge * 0.7))
		draw_line(finger, lifted, Color("d9a64b"), 2, true)
		draw_circle(finger, 6, Color("d9a64b"))
		draw_piece(selected, Rect2(lifted - Vector2.ONE * edge * 0.5, Vector2.ONE * edge))
	if flash > 0:
		text_at("拼合成功！", Vector2(size.x * 0.5, size.y - size.x * 0.255), int(size.x * 0.045), Color(0.2, 0.5, 0.3, flash))

func cancel_gesture() -> void:
	super.cancel_gesture()
	dragging = false
	queue_redraw()

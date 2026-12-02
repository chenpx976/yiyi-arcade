class_name JigsawBoard
extends BoardCanvas

var rules: JigsawRules
var picture: Texture2D = preload("res://assets/jigsaw/woodland-village.png")
var selected := -1
var drag_point := Vector2.ZERO
var dragging := false
var preview := false
var flash := 0.0
var animation := 0.0
var origins: Dictionary = {}

func _ready() -> void:
	super._ready()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func target_rect() -> Rect2:
	return Rect2(Vector2(size.x * 0.04, size.x * 0.26), Vector2.ONE * size.x * 0.92)

func reference_rect() -> Rect2:
	return Rect2(Vector2.ONE * size.x * 0.035, Vector2.ONE * size.x * 0.18)

func cell_rect(slot: int) -> Rect2:
	var target := target_rect()
	var unit := target.size.x / rules.dimension
	return Rect2(target.position + Vector2(slot % rules.dimension, slot / rules.dimension) * unit, Vector2.ONE * unit)

func target_at(point: Vector2) -> int:
	var rect := target_rect()
	var local := point * size
	if not rect.has_point(local): return -1
	var cell := Vector2i((local - rect.position) / rect.size * rules.dimension)
	return cell.y * rules.dimension + cell.x

func piece_at(point: Vector2) -> int:
	var slot := target_at(point)
	if slot < 0 or preview or animation > 0: return -1
	var piece := rules.order[slot]
	return -1 if piece in rules.placed else piece

func animate_swap(previous: Array[int]) -> void:
	origins.clear()
	for slot in range(previous.size()):
		if previous[slot] != rules.order[slot]: origins[previous[slot]] = cell_rect(slot).position
	animation = 1.0
	queue_redraw()

func _process(delta: float) -> void:
	if flash > 0 or animation > 0:
		flash = maxf(0, flash - delta)
		animation = maxf(0, animation - delta / 0.22)
		queue_redraw()

func draw_piece(piece: int, rect: Rect2, tint: Color = Color.WHITE) -> void:
	var image_size := Vector2(picture.get_size())
	var edge := minf(image_size.x, image_size.y)
	var crop_origin := (image_size - Vector2.ONE * edge) * 0.5
	var unit := edge / rules.dimension
	var source := Rect2(crop_origin + Vector2(piece % rules.dimension, piece / rules.dimension) * unit, Vector2.ONE * unit)
	draw_texture_rect_region(picture, rect, source, tint)

func _draw() -> void:
	if rules == null or rules.order.is_empty(): return
	var target := target_rect()
	var reference := reference_rect()
	draw_style_box(ArcadeUI.style(Color.WHITE, 8), reference.grow(4))
	for piece in range(rules.order.size()):
		var unit := reference.size.x / rules.dimension
		draw_piece(piece, Rect2(reference.position + Vector2(piece % rules.dimension, piece / rules.dimension) * unit, Vector2.ONE * unit))
	text_at(LocaleText.text("拼回这幅风景"), Vector2(size.x * 0.60, size.x * 0.09), maxi(16, int(size.x * 0.047)), ArcadeUI.INK)
	text_at(LocaleText.text("点左图放大参考"), Vector2(size.x * 0.60, size.x * 0.17), maxi(12, int(size.x * 0.033)), ArcadeUI.MUTED)
	draw_style_box(ArcadeUI.style(Color("d5c5a4"), 20), target.grow(9))
	draw_style_box(ArcadeUI.style(Color("325447"), 12), target.grow(3))
	for slot in range(rules.order.size()):
		var piece: int = rules.order[slot]
		var rect := cell_rect(slot)
		if preview or rules.complete():
			draw_piece(slot, rect)
			continue
		draw_rect(rect.grow(-2), Color("c9d5c6"))
		if dragging and piece == selected: continue
		if animation > 0 and origins.has(piece):
			rect.position = (origins[piece] as Vector2).lerp(rect.position, 1 - pow(animation, 3))
		draw_piece(piece, rect.grow(-2))
		if piece in rules.placed:
			draw_circle(rect.end - Vector2(11, 11), 7, ArcadeUI.GREEN)
			draw_polyline(PackedVector2Array([rect.end - Vector2(14, 11), rect.end - Vector2(11, 8), rect.end - Vector2(7, 14)]), Color.WHITE, 1.6, true)
		elif piece == selected:
			draw_rect(rect.grow(-2), Color("efbd65"), false, 4)
	if dragging and selected >= 0:
		var slot := target_at(drag_point)
		if slot >= 0 and rules.order[slot] not in rules.placed:
			draw_rect(cell_rect(slot).grow(-2), Color("efbd65"), false, 4)
		var edge := target.size.x / rules.dimension
		# The floating tile and drop target share the same center: no hidden offset.
		var rect := Rect2(drag_point * size - Vector2.ONE * edge / 2, Vector2.ONE * edge)
		draw_style_box(ArcadeUI.style(Color(0, 0, 0, 0.2), 8), Rect2(rect.position + Vector2(0, 6), rect.size))
		draw_piece(selected, rect.grow(-2), Color(1, 1, 1, 0.95))
		draw_rect(rect.grow(-2), Color("efbd65"), false, 3)
	var bottom := target.end.y + size.x * 0.075
	var caption := LocaleText.text("原图参考 · 再点按钮回到拼图") if preview else LocaleText.text("拖动交换 · 也可以点选两片")
	if rules.complete(): caption = LocaleText.text("风景完整了，真漂亮！")
	elif flash > 0: caption = LocaleText.text("拼对了！这片已经锁定")
	text_at(caption, Vector2(size.x / 2, bottom), maxi(12, int(size.x * 0.036)), ArcadeUI.GREEN)
	var progress := Rect2(Vector2(target.position.x, bottom + size.x * 0.055), Vector2(target.size.x, 5))
	draw_style_box(ArcadeUI.style(Color("dbe4d5"), 3), progress)
	if not rules.placed.is_empty():
		progress.size.x *= float(rules.placed.size()) / rules.order.size()
		draw_style_box(ArcadeUI.style(ArcadeUI.GREEN, 3), progress)

func cancel_gesture() -> void:
	super.cancel_gesture()
	dragging = false
	animation = 0
	origins.clear()
	queue_redraw()

class_name TetrisArcadeCover
extends TetrisArcadeBoard

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process_input(false)
	resized.connect(queue_redraw)

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, size / Vector2(400, 400))
	panel(Rect2(0, 0, 400, 400), Color("101c2c"), 16)
	panel(Rect2(60, 28, 280, 344), Color("21334a"), 20, Color("3c526b"))
	panel(Rect2(72, 64, 256, 294), Color("09131f"), 8)
	for i in range(3): draw_circle(Vector2(84 + 14 * i, 46), 3, PALETTE[i])
	text_at("BLOCK / 01", Vector2(272, 45), 12, MUTED)
	var rows := [
		[0, 0, 0, 0, 0, 0, 0, 0],
		[0, 0, 0, 0, 0, 0, 0, 0],
		[0, 0, 0, 0, 0, 0, 0, 0],
		[0, 0, 0, 0, 0, 0, 0, 0],
		[0, 0, 0, 0, 0, 0, 0, 0],
		[3, 0, 0, 0, 0, 0, 0, 0],
		[3, 3, 6, 6, 0, 0, 4, 4],
		[3, 6, 6, 7, 7, 0, 2, 2],
		[5, 5, 7, 7, 5, 0, 2, 2]
	]
	for y in range(9):
		for x in range(8):
			var rect := Rect2(80 + x * 30, 76 + y * 30, 30, 30)
			draw_rect(rect.grow(-1), Color("152539"), false, 1)
			if rows[y][x]: block(rect, PALETTE[rows[y][x] - 1])
	for y in range(4):
		block(Rect2(230, 76 + y * 30, 30, 30), PALETTE[0])
		draw_rect(Rect2(232, 226 + y * 30, 26, 26), Color("45d9e899"), false, 2)
	draw_line(Vector2(244, 198), Vector2(244, 216), Color("45d9e877"), 3, true)

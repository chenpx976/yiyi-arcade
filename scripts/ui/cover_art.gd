class_name CoverArt
extends Control

var kind := "memory"

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	var scale_factor := minf(size.x / 330.0, size.y / 220.0)
	draw_set_transform(size * 0.5, 0, Vector2.ONE * scale_factor)
	match kind:
		"memory":
			draw_circle(Vector2(0, 0), 95, Color("d6dfbd"))
			_card(Vector2(-79, -67), -0.15, Color("fff2d2"), "", Color("dc8b54"), Vector2(94, 124), 0)
			_card(Vector2(7, -55), 0.17, Color("fff2d2"), "", Color("dc8b54"), Vector2(94, 124), 0)
			_spark(Vector2(108, -58), Color("e5ac58"))
			_spark(Vector2(-113, 55), Color("91a9bd"))
		"watermelon":
			draw_circle(Vector2(8, 0), 93, Color("e2e9bc"))
			FruitArt.paint(self, Vector2(16, 8), 73, 10)
			FruitArt.paint(self, Vector2(-74, 46), 34, 3)
			FruitArt.paint(self, Vector2(85, 52), 23, 1)
			_spark(Vector2(-91, -59), Color("9eaf69"))
			_spark(Vector2(99, -48), Color("d7b854"))
		"uno":
			draw_circle(Vector2(0, 3), 94, Color("edd5ce"))
			_card(Vector2(-91, -48), -0.29, Color("578baa"), "2", Color.WHITE, Vector2(82, 120))
			_card(Vector2(-30, -68), 0.02, Color("e8b550"), "7", Color.WHITE, Vector2(82, 120))
			_card(Vector2(31, -47), 0.28, Color("d56454"), "+4", Color.WHITE, Vector2(82, 120))
			_spark(Vector2(-119, -69), Color("d29683"))
			_spark(Vector2(115, 65), Color("d29683"))
		"gomoku", "reversi":
			var green := kind == "reversi"
			draw_style_box(ArcadeUI.style(Color("5f9175") if green else Color("dbb984"), 18), Rect2(-90, -90, 180, 180))
			for i in range(5):
				var axis := -68 + i * 34
				draw_line(Vector2(axis, -68), Vector2(axis, 68), Color(0.2, 0.3, 0.2, 0.3))
				draw_line(Vector2(-68, axis), Vector2(68, axis), Color(0.2, 0.3, 0.2, 0.3))
			for i in range(5):
				draw_circle(Vector2(-68 + i * 34, -68 + i * 34), 14, ArcadeUI.INK if not green or i % 2 == 0 else Color("fff8e4"))
		"2048":
			for i in range(4):
				var rect := Rect2(Vector2(-83, -83) + Vector2(i % 2, i / 2) * 87, Vector2(80, 80))
				draw_style_box(ArcadeUI.style([Color("e9dfbc"), Color("e9bd81"), Color("e6a16d"), Color("398c70")][i], 14), rect)
				var mark: String = ["2", "4", "8", "2048"][i]
				var font := ThemeDB.fallback_font
				var fs := 26 if i == 3 else 40
				var tw := font.get_string_size(mark, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				draw_string(font, rect.get_center() + Vector2(-tw / 2, fs * 0.35), mark, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
		"snake":
			for i in range(7):
				var pos := Vector2(-70 + i * 22, sin(i * 0.8) * 36)
				draw_circle(pos, 21, Color("559568").lightened(i * 0.035))
			draw_circle(Vector2(-76, -7), 4, Color.WHITE)
			draw_circle(Vector2(-65, -7), 4, Color.WHITE)
			FruitArt.paint(self, Vector2(87, -62), 23, 0)
		"ludo":
			draw_texture_rect(LudoBoard.BACKGROUND, Rect2(-100, -100, 200, 200), false)
			var cell := Vector2(LudoBoard.PLANE_ATLAS.get_size()) / 2
			for player in range(4):
				var pos := Vector2(-44 if player % 2 == 0 else 44, -44 if player < 2 else 44)
				var source := Rect2(Vector2(player % 2, player / 2) * cell, cell)
				draw_texture_rect_region(LudoBoard.PLANE_ATLAS, Rect2(pos - Vector2.ONE * 38, Vector2.ONE * 76), source)
		"tap_match":
			for i in range(3):
				_card(Vector2(-111 + i * 75, -56 + (i % 2) * 14), (i - 1) * 0.08, Color("fff2d2"), "", Color("dc8b54"), Vector2(74, 104), 0)
		"dice":
			draw_circle(Vector2.ZERO, 95, Color("bcd4b8"))
			for i in range(2):
				var rect := Rect2(Vector2(-95 + i * 95, -65 + i * 30), Vector2(90, 90))
				draw_style_box(ArcadeUI.style(Color("fff9e9"), 16), rect)
				for pip in DiceBoard.pips(3 if i == 0 else 5):
					draw_circle(rect.get_center() + pip * 23, 6, ArcadeUI.INK)
		"jigsaw":
			var texture := preload("res://assets/jigsaw/woodland-village.png")
			draw_texture_rect(texture, Rect2(-82, -92, 164, 184), false)
			for i in range(1, 3):
				draw_line(Vector2(-82 + i * 164.0 / 3, -92), Vector2(-82 + i * 164.0 / 3, 92), Color("fff4d9"), 3)
				draw_line(Vector2(-82, -92 + i * 184.0 / 3), Vector2(82, -92 + i * 184.0 / 3), Color("fff4d9"), 3)

	draw_set_transform(Vector2.ZERO)

func _card(pos: Vector2, angle: float, color: Color, mark: String, ink: Color, card_size: Vector2, creature: int = -1) -> void:
	var factor := minf(size.x / 330.0, size.y / 220.0)
	draw_set_transform(size * 0.5 + pos * factor, angle, Vector2.ONE * factor)
	var shadow := ArcadeUI.style(Color(0.12, 0.22, 0.19, 0.09), 12)
	draw_style_box(shadow, Rect2(Vector2(0, 7), card_size))
	draw_style_box(ArcadeUI.style(color, 12), Rect2(Vector2.ZERO, card_size))
	var font := ThemeDB.fallback_font
	var font_size := 46 if mark != "+4" else 33
	var width := font.get_string_size(mark, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, Vector2((card_size.x - width) / 2, card_size.y * 0.64), mark, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)
	if creature >= 0:
		var sprite := AtlasTexture.new()
		sprite.atlas = preload("res://assets/memory/creatures.png")
		var unit := Vector2(sprite.atlas.get_size()) / Vector2(4, 2)
		sprite.region = Rect2(Vector2(creature % 4, creature / 4) * unit, unit)
		draw_texture_rect(sprite, Rect2(Vector2(8, 23), Vector2(78, 78)), false)
	draw_circle(Vector2(13, 15), 3, ink)
	draw_circle(card_size - Vector2(13, 15), 3, ink)
	draw_set_transform(size * 0.5, 0, Vector2.ONE * factor)

func _spark(pos: Vector2, color: Color) -> void:
	draw_line(pos - Vector2(7, 0), pos + Vector2(7, 0), color, 2, true)
	draw_line(pos - Vector2(0, 7), pos + Vector2(0, 7), color, 2, true)

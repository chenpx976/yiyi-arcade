class_name DiceResultPanel
extends Control

var values: Array[int] = []
var confirmed := false
var rolling := false
var font := preload("res://assets/fonts/NotoSansCJKsc-Regular.otf")
var clock := 0.0

func _init() -> void:
	custom_minimum_size.y = 76
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	if rolling:
		clock += delta
		queue_redraw()

func _draw() -> void:
	draw_style_box(ArcadeUI.style(Color("fffdf6"), 18), Rect2(Vector2.ZERO, size))
	if not confirmed or rolling:
		var title := LocaleText.text("轻触骰盘，掷出好运") if not rolling else LocaleText.text("骰子滚动中")
		var subtitle := LocaleText.text("选择 1–3 颗 · 点数落定后揭晓") if not rolling else LocaleText.text("真实碰撞，等待完全停稳")
		if size.x < 300: subtitle = LocaleText.text("停稳后显示真实点数")
		draw_string(font, Vector2(16, 29), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 18 if size.x < 300 else 20, ArcadeUI.INK)
		draw_string(font, Vector2(16, 56), subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("788579"))
		if rolling and size.x >= 300:
			for i in range(3):
				draw_circle(Vector2(size.x - 44 + i * 10, 37), 3, Color(0.25, 0.43, 0.35, 0.35 + 0.65 * maxf(0, sin(clock * 5 - i))))
		return
	var total := 0
	for i in range(values.size()):
		var value := values[i]
		total += value
		var edge := 28.0 if size.x < 300 else 38.0
		var rect := Rect2(14 + i * (edge + 10), 64 - edge, edge, edge)
		draw_style_box(ArcadeUI.style(Color("e8e7e2"), 8), rect)
		for pip in DiceBoard.pips(value):
			draw_circle(rect.get_center() + pip * rect.size.x * 0.23, 2.3 if size.x < 300 else 2.7, Color("26322f"))
	draw_string(font, Vector2(16, 19), LocaleText.text("本次点数"), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("788579"))
	var result := LocaleText.text("合计  %d") % total
	var font_size := 20 if size.x < 300 else 27
	var width := font.get_string_size(result, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, Vector2(size.x - width - 18, 51), result, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ArcadeUI.GREEN)

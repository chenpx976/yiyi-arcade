class_name TetrisArcadeBoard
extends BoardCanvas

const PALETTE := [Color("45d9e8"), Color("f5ce63"), Color("ad8bfa"), Color("64d6a1"), Color("f47d88"), Color("6599ed"), Color("f5a66b")]
const INK := Color("e6edf7")
const MUTED := Color("7d91a9")
var game: TetrisArcadeGame
var styles := {}

func logical_size() -> Vector2:
	return Vector2(400, size.y * 400 / maxf(size.x, 1))

func well() -> Rect2:
	var height := logical_size().y
	var width := minf(272, (height - 32) * 0.5)
	return Rect2(14, (height - width * 2) / 2, width, width * 2)

func panel(rect: Rect2, color: Color, radius: int = 8, border: Color = Color.TRANSPARENT) -> void:
	var key := str([color, radius, border])
	if not styles.has(key): styles[key] = ArcadeUI.style(color, radius, border)
	draw_style_box(styles[key], rect)

func block(rect: Rect2, color: Color, alpha: float = 1.0) -> void:
	# Solid bevels remain readable at phone resolution; no bitmap scaling blur.
	var outer := rect.grow(-1)
	draw_rect(outer, Color(color.darkened(0.6), alpha))
	var face := Rect2(outer.position + Vector2(1, 1), outer.size - Vector2(2, 3))
	draw_rect(face, Color(color, alpha))
	draw_line(face.position + Vector2(2, 1), face.position + Vector2(face.size.x - 2, 1), Color(color.lightened(0.55), alpha * 0.8), 1.2, true)
	draw_line(face.position + Vector2(1, 2), face.position + Vector2(1, face.size.y - 2), Color(color.lightened(0.3), alpha * 0.6), 1, true)
	var inset := face.grow(-face.size.x * 0.22)
	draw_rect(inset, Color(color.darkened(0.18), alpha * 0.5), false, 1, true)

func preview(kind: int, rect: Rect2, dim: bool = false) -> void:
	if kind < 0:
		text_at("—", rect.get_center(), 22, MUTED)
		return
	var points: Array = ClassicTetrisRules.SHAPES[kind]
	var low := Vector2(4, 4)
	var high := Vector2.ZERO
	for p in points:
		low = low.min(Vector2(p))
		high = high.max(Vector2(p) + Vector2.ONE)
	var unit := minf(19, minf(rect.size.x / (high.x - low.x), rect.size.y / (high.y - low.y)))
	var start := rect.get_center() - (high - low) * unit / 2
	for p in points:
		block(Rect2(start + (Vector2(p) - low) * unit, Vector2.ONE * unit), PALETTE[kind].darkened(0.55) if dim else PALETTE[kind])

func _draw() -> void:
	if not is_instance_valid(game) or game.rules == null: return
	var r: ClassicTetrisRules = game.rules
	var bounds := logical_size()
	draw_set_transform(Vector2.ZERO, 0, size / bounds)
	if not game.has_meta("scene_palette"):
		panel(Rect2(Vector2.ZERO, bounds), Color("101c2c"), 18)
	var area := well()
	var unit := area.size.x / 10
	var shake := sin(game.impact_clock * 65) * game.impact_clock * 12
	area.position.y += shake
	panel(area.grow(4), Color("1e3248"), 7, Color("344b64"))
	panel(area, Color("09131f"), 4)
	for x in range(1, 10):
		draw_line(area.position + Vector2(x * unit, 0), area.position + Vector2(x * unit, area.size.y), Color("ffffff08"), 1)
	for y in range(1, 20):
		draw_line(area.position + Vector2(0, y * unit), area.position + Vector2(area.size.x, y * unit), Color("ffffff08"), 1)
	var showing_clear := game.clear_clock > 0
	var cells := r.last_board if showing_clear else r.cells
	var progress := 1.0 - game.clear_clock / 0.38
	for i in range(cells.size()):
		if cells[i] == 0: continue
		var row := i / 10
		if showing_clear and row in r.last_rows:
			var rect := Rect2(area.position + Vector2(i % 10, row) * unit, Vector2.ONE * unit)
			if progress < 0.45:
				block(rect, PALETTE[cells[i] - 1].lerp(Color.WHITE, sin(progress / 0.45 * PI) * 0.75))
			else:
				var shrink := (progress - 0.45) / 0.55
				var extent := Vector2(unit, unit * (1 - shrink))
				draw_rect(Rect2(rect.get_center() - extent / 2, extent), Color(PALETTE[cells[i] - 1], 1 - shrink))
			continue
		var collapse := 0.0
		if showing_clear and progress > 0.45:
			for clear_row in r.last_rows:
				if clear_row > row: collapse += 1
			collapse *= pow((progress - 0.45) / 0.55, 2)
		block(Rect2(area.position + Vector2(i % 10, row + collapse) * unit, Vector2.ONE * unit), PALETTE[cells[i] - 1])
	if not showing_clear and not r.ended:
		var ghost := r.ghost()
		for p in r.piece:
			var rect := Rect2(area.position + Vector2(ghost + p) * unit, Vector2.ONE * unit).grow(-2)
			draw_rect(rect, Color(PALETTE[r.kind], 0.08))
			draw_rect(rect, Color(PALETTE[r.kind], 0.55), false, 1.4, true)
		for p in r.piece:
			var rect := Rect2(area.position + Vector2(r.origin + p) * unit, Vector2.ONE * unit)
			block(rect, PALETTE[r.kind])
			if game.ground_clock > 0:
				draw_rect(rect.grow(-2), Color(1, 1, 1, game.ground_clock / 0.45 * 0.28))
	if game.drop_clock > 0:
		var alpha := game.drop_clock / 0.22
		for p in game.drop_shape:
			var from := area.position + Vector2(game.drop_from + p) * unit + Vector2(unit / 2, 0)
			var to := area.position + Vector2(game.drop_to + p) * unit + Vector2(unit / 2, unit)
			draw_line(from, to, Color(PALETTE[game.drop_kind], alpha * 0.18), unit * 0.65, true)
			draw_line(to - Vector2(unit / 2, 0), to + Vector2(unit / 2, 0), Color(1, 1, 1, alpha), 2, true)
	if showing_clear:
		for row in r.last_rows:
			var y := area.position.y + (row + 0.5) * unit
			for i in range(12):
				var at := Vector2(area.position.x + (i + 0.5) * area.size.x / 12, y)
				at += Vector2(sin(i * 2.7) * 16, -20 - (i % 3) * 10) * progress
				draw_circle(at, 1.5 * (1 - progress), Color("a6edff", 1 - progress))
	_draw_sidebar(Rect2(area.end.x + 14, area.position.y, 400 - area.end.x - 26, area.size.y))
	if not game.running and not game.round_over:
		var banner := Rect2(area.position.x + 12, area.get_center().y - 66, area.size.x - 24, 132)
		panel(banner, Color("152b40f5"), 10, Color("42617e"))
		text_at(LocaleText.text("继续这一局") if game.resumed else LocaleText.text("填满一行就消除"), banner.get_center() - Vector2(0, 38), 22, INK)
		text_at(LocaleText.text("盘面已保留 · 点继续") if game.resumed else LocaleText.text("左右移动 · 旋转调整"), banner.get_center() - Vector2(0, 8), 19, MUTED)
		text_at(LocaleText.text("虚线是落点 · 落下放置"), banner.get_center() + Vector2(0, 19), 19, MUTED)
		text_at(LocaleText.text("目标：40 行") if game.mode == 1 else (LocaleText.text("目标：120 秒争高分") if game.mode == 2 else LocaleText.text("每 10 行提升速度")), banner.get_center() + Vector2(0, 46), 19, Color("59d7c1"))

func _draw_sidebar(rect: Rect2) -> void:
	var r: ClassicTetrisRules = game.rules
	var cx := rect.get_center().x
	var compact := rect.size.y < 460
	_sidebar_text(LocaleText.text("接下来"), Vector2(cx, rect.position.y + 12), 16, MUTED)
	for i in range(3):
		var tile := Rect2(rect.position.x, rect.position.y + 32 + i * (44 if compact else 54), rect.size.x, 38 if compact else 46)
		panel(tile, Color("17273b"), 7)
		preview(r.upcoming[i], tile.grow(-7))
	var hold_top := rect.position.y + (170 if compact else 210)
	_sidebar_text(LocaleText.text("暂存"), Vector2(cx, hold_top), 14, MUTED)
	var hold_rect := Rect2(rect.position.x, hold_top + 17, rect.size.x, 55)
	panel(hold_rect, Color("17273b"), 7)
	preview(r.held, hold_rect.grow(-8), r.hold_used)
	var top := hold_top + 99
	_sidebar_text(LocaleText.text("速度"), Vector2(cx, top), 14, MUTED)
	_sidebar_text("%02d" % game.speed_level(), Vector2(cx, top + 32), 32, INK)
	var progress_rect := Rect2(rect.position.x + 6, top + 56, rect.size.x - 12, 4)
	draw_rect(progress_rect, Color("2b4058"))
	progress_rect.size.x *= (r.lines % 10) / 10.0
	draw_rect(progress_rect, Color("59d7c1"))
	_sidebar_text(LocaleText.text("%d / 10 行") % (r.lines % 10), Vector2(cx, top + 78), 14, MUTED)
	var clock_y := maxf(top + 113, rect.end.y - 60)
	_sidebar_text(LocaleText.text("剩余时间") if game.mode == 2 else LocaleText.text("用时"), Vector2(cx, clock_y), 14, MUTED)
	_sidebar_text(TetrisArcadeGame.time_text(maxf(0, 120 - game.elapsed) if game.mode == 2 else game.elapsed), Vector2(cx, clock_y + 28), 22, INK)
	if game.mode == 1: _sidebar_text("%d / 40" % r.lines, Vector2(cx, rect.end.y - 4), 15, Color("59d7c1"))

func _sidebar_text(caption: String, point: Vector2, font_size: int, color: Color) -> void:
	# Sidebar labels must remain legible when the 400-unit board scales down.
	var readable := maxi(font_size, ceili(12.0 * 400.0 / maxf(size.x,1)))
	text_at(caption, point, readable, color)

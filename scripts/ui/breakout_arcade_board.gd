class_name BreakoutArcadeBoard
extends BoardCanvas

const INK := Color("101c31")
const PALETTE := [Color("58dacb"), Color("7e9dff"), Color("f4bd70"), Color("e99cbd")]
var game: ArcadeGame

func p(v: Vector2) -> Vector2:
	return v * size / Vector2(400, 480)

func box(rect: Rect2, color: Color, radius: int = 6, border: Color = Color.TRANSPARENT) -> void:
	var style := ArcadeUI.style(color, radius)
	style.border_color = border
	style.set_border_width_all(1)
	draw_style_box(style, Rect2(p(rect.position), p(rect.size)))

func _draw() -> void:
	if game == null or game.rules == null: return
	var r = game.rules
	if not game.has_meta("scene_palette"):
		box(Rect2(0, 0, 400, 480), INK, 16)
	for x in range(20, 400, 24):
		for y in range(36, 460, 24): draw_circle(p(Vector2(x, y)), 0.8, Color("25344b"))
	draw_line(p(Vector2(0, 30)), p(Vector2(400, 30)), Color("33435a"), 1)
	text_at(LocaleText.text("余 %02d 砖") % r.remaining(), p(Vector2(67, 16)), 12, Color("8192ae"))
	text_at("● ".repeat(r.lives), p(Vector2(337, 16)), 13, Color("58dacb"))
	for i in range(r.bricks.size()):
		var rect: Rect2 = r.bricks[i]
		var kind: int = r.kinds[i]
		var color: Color = PALETTE[r.colors[i]]
		if kind == 4: color = Color("45546b")
		if kind == 3: color = Color("f2ae68")
		box(Rect2(rect.position + Vector2(0, 3), rect.size), Color("080f20"), 5)
		box(rect, color.darkened(0.30), 5, color)
		draw_line(p(rect.position + Vector2(5, 3)), p(rect.position + Vector2(rect.size.x - 5, 3)), color.lightened(0.3), 1.4)
		var c := rect.get_center()
		if kind == 2:
			for k in range(r.hp[i]):
				draw_line(p(c + Vector2(-7 + k * 10, -4)), p(c + Vector2(-7 + k * 10, 4)), color.lightened(0.4), 2)
		elif kind == 3:
			draw_line(p(c - Vector2(5, 0)), p(c + Vector2(5, 0)), Color("fff3ce"), 2)
			draw_line(p(c - Vector2(0, 5)), p(c + Vector2(0, 5)), Color("fff3ce"), 2)
		elif kind == 4:
			for offset in [-12, 12]: draw_circle(p(c + Vector2(offset, 0)), 2, Color("9dabc1"))
	for i in range(game.trail.size()):
		var alpha := (1.0 - float(i) / 12) * 0.23
		draw_circle(p(game.trail[i]), (7 - i * 0.4) * size.x / 400, Color(0.5, 0.9, 1, alpha))
	if r.shield: draw_line(p(Vector2(12, 453)), p(Vector2(388, 453)), Color("75a7ff"), 3)
	for drop in r.drops:
		box(Rect2(drop.pos - Vector2(14, 10), Vector2(28, 20)), PALETTE[drop.kind].darkened(0.3), 8, PALETTE[drop.kind])
		text_at([LocaleText.text("宽"), LocaleText.text("慢"), LocaleText.text("盾")][drop.kind], p(drop.pos), 12, Color.WHITE)
	var paddle_rect := Rect2(r.paddle - r.half_width(), 430, r.half_width() * 2, 12)
	box(Rect2(paddle_rect.position + Vector2(0, 5), paddle_rect.size), Color("080f20"), 8)
	box(paddle_rect, Color("a7ede5"), 8, Color("e6fffa"))
	box(Rect2(r.paddle - 15, 432, 30, 8), Color("45a89f"), 4)
	if not r.flying:
		for i in range(1, 6): draw_circle(p(r.ball + r.launch_direction() * i * 13), 1.5, Color("668f9a"))
	draw_circle(p(r.ball), 12 * size.x / 400, Color(0.5, 0.9, 1, 0.08))
	draw_circle(p(r.ball), 7 * size.x / 400, Color("f3ffff"))
	draw_circle(p(r.ball) + Vector2(-1.5, -2), 2, Color.WHITE)
	for effect in game.effects:
		var t: float = effect.age / effect.life
		var color := Color("8eebde")
		color.a = 1 - t
		var origin := p(effect.pos)
		if effect.type in ["break", "blast"]:
			if effect.type == "break": color = PALETTE[effect.color]; color.a = 1 - t
			for j in range(8):
				var direction := Vector2.from_angle(j * TAU / 8)
				var at := origin + direction * t * 38
				draw_line(at, at + direction * (1 - t) * 7, color, 2)
		else:
			draw_arc(origin, 8 + t * 24, 0, TAU, 32, color, 2, true)
	if game.banner_time > 0 or not r.flying or game.resume_wait:
		text_at(LocaleText.text("进度已保存 · 点继续") if game.resume_wait else (game.banner if game.banner_time > 0 else LocaleText.text("拖动球拍 · 点发球")), p(Vector2(200, 355)), 14 if size.x < 350 else 16, Color("a4b5cd"))
	elif r.combo >= 2:
		text_at(LocaleText.text("%d 连击") % r.combo, p(Vector2(200, 315)), 18, Color("f4bd70"))
	var power := LocaleText.text("加宽 %ds") % ceili(r.wide_time) if r.wide_time > 0 else ""
	if r.slow_time > 0: power += LocaleText.text("  慢球 %ds") % ceili(r.slow_time)
	box(Rect2(10, 455, 380, 23), Color("1d3047"), 8)
	text_at(power if power != "" else LocaleText.text("在这里左右拖动 · 手指不挡球"), p(Vector2(200, 467)), 11, Color("a4b5cd"))
	if not r.flying and game.banner_time <= 0:
		text_at(LocaleText.text(ClassicBreakoutRules.LESSONS[game.level - 1]), p(Vector2(200, 290)), 12, Color("8192ae"))

class_name MoleArcadeBoard
extends BoardCanvas

var game: ArcadeGame
var character_theme := true
var portraits: Array[AtlasTexture] = [MonsterCatalog.portrait(54), MonsterCatalog.portrait(74), MonsterCatalog.portrait(22), MonsterCatalog.portrait(49)]
var effects: Array[Dictionary] = []
var clock := 0.0
const INK := Color("f6e9c5")
const GOLD := Color("efbd62")

func _ready() -> void:
	super._ready()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	clip_contents = true

func reset_effects() -> void:
	effects.clear()
	clock = 0
	cancel_gesture()

func tick(delta: float) -> void:
	clock += delta
	for effect in effects: effect.time -= delta
	effects = effects.filter(func(e: Dictionary) -> bool: return e.time > 0)
	queue_redraw()

func impact(index: int, result: String, points: int) -> void:
	effects.append({"index":index,"result":result,"points":points,"time":0.48})

func draw_hammer(index: int, progress: float, scale_factor: float) -> void:
	var origin := hole(index) - Vector2(0, 28 * scale_factor)
	var swing := sin(minf(1.0, progress / 0.32) * PI * 0.5)
	var recoil := maxf(0.0, (progress - 0.32) / 0.68)
	var angle := lerpf(-1.15, -0.12, swing) - recoil * 0.65
	var alpha := minf(1.0, (1.0 - progress) * 4.0)
	draw_set_transform(origin + Vector2(22, 24) * scale_factor, angle, Vector2.ONE * scale_factor)
	var wood := Color("c48b51", alpha)
	var head := Color("f1d49b", alpha)
	draw_style_box(ArcadeUI.style(wood, 4), Rect2(-5, -39, 10, 56))
	draw_style_box(ArcadeUI.style(Color("725237", alpha), 7), Rect2(-28, -58, 56, 26))
	draw_style_box(ArcadeUI.style(head, 6), Rect2(-28, -60, 56, 23))
	draw_line(Vector2(-18, -56), Vector2(18, -56), Color("fff0c7", alpha), 3, true)
	draw_set_transform(Vector2.ZERO)

func hole(index: int) -> Vector2:
	return Vector2(size.x * (0.18 + (index % 3) * 0.32), 100 + (size.y - 155) * (0.19 + (index / 3) * 0.31))

func index_at(point: Vector2) -> int:
	var p := point * size
	for i in range(9):
		var c := hole(i) - Vector2(0, size.x * 0.045)
		if absf(p.x-c.x) < size.x * 0.145 and absf(p.y-c.y) < maxf(26, (size.y-155)*0.145): return i
	return -1

func ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(48):
		var a := TAU * i / 48.0
		points.append(center + Vector2(cos(a),sin(a)) * radius)
	draw_colored_polygon(points,color)

func _draw() -> void:
	if not is_instance_valid(game): return
	var r = game.rules
	if not game.has_meta("scene_palette"):
		draw_style_box(ArcadeUI.style(Color("163b36"),24),Rect2(Vector2.ZERO,size))
	# Fine orchard contours and understated seed flecks.
	for j in range(12):
		var y := 108 + j * (size.y - 110) / 12
		draw_arc(Vector2(size.x*0.5,y+180),size.x*0.95,3.8,5.65,48,Color("21453d"),1.0,true)
	for i in range(35):
		var p := Vector2(fmod(i * 79.7 + 19,size.x-20)+10,110+fmod(i*51.3,maxf(1,size.y-130)))
		draw_line(p,p+Vector2(3,-2),Color("426052"),1.2,true)
	text_at("O R C H A R D   P A T R O L",Vector2(size.x/2,24),12,GOLD)
	text_at(LocaleText.text("目标  %d / %d") % [r.wave_hits,r.quota],Vector2(size.x*0.30,53),20,INK)
	text_at(LocaleText.text("%02d 秒") % ceili(r.remaining),Vector2(size.x*0.78,53),20,GOLD)
	draw_style_box(ArcadeUI.style(Color("0c2926"),4),Rect2(20,78,size.x-40,6))
	draw_style_box(ArcadeUI.style(GOLD,4),Rect2(20,78,(size.x-40)*minf(1,float(r.wave_hits)/r.quota),6))
	var scale_factor := minf(size.x / 400.0,(size.y-135)/330.0)
	for i in range(9):
		var p := hole(i)
		var s := scale_factor
		ellipse(p+Vector2(0,6*s),Vector2(51,22)*s,Color("102b27"))
		ellipse(p,Vector2(49,21)*s,Color("8d704b"))
		ellipse(p-Vector2(0,3*s),Vector2(43,17)*s,Color("091f1e"))
		if r.active[i] > 0:
			var rise := minf(1,r.ages[i]/0.18) * minf(1,r.active[i]/0.22)
			character(p,s,r.kinds[i],rise,r.armor[i])
			if r.ages[i] < 0.18:
				draw_arc(p, 46*s, PI, TAU, 24, INK, 2, true)
			elif r.active[i] < 0.55 and r.kinds[i] != 3:
				draw_arc(p, 46*s, PI, PI + PI*r.active[i]/0.55, 24, GOLD, 3, true)
		# Foreground soil rim conceals character's base.
		var rim := PackedVector2Array()
		for segment in range(25):
			var angle := PI * segment / 24.0
			rim.append(p + Vector2(cos(angle)*44,sin(angle)*16-3)*s)
		draw_polyline(rim,Color("a28759"),4*s,true)
		for k in range(3):
			var leaf := p+Vector2(39+k*5,6-k*2)*s
			draw_line(leaf,leaf+Vector2(3,-8-k*2)*s,Color("65815a"),2*s,true)
	for e in effects:
		var p := hole(e.index)-Vector2(0,35*scale_factor)
		var t: float = 1-e.time/0.48
		var good: bool = e.result in ["hit","armor"]
		var color := GOLD if good else Color("f0a38c")
		color.a = 1-t
		draw_arc(p, (22+t*30)*scale_factor,0,TAU,32,color,2,true)
		for k in range(6):
			var v := Vector2.from_angle(k*TAU/6)
			draw_line(p+v*(25+t*20)*scale_factor,p+v*(31+t*28)*scale_factor,color,2,true)
		var caption: String = "+%d" % e.points if e.result == "hit" else (LocaleText.text("再点一次") if e.result == "armor" else (LocaleText.text("兔子 −25") if e.result == "rabbit" else LocaleText.text("点空了")))
		text_at(caption,p-Vector2(0,28+t*23),18,color)
	if not effects.is_empty():
		var strike: Dictionary = effects.back()
		draw_hammer(strike.index, 1.0 - strike.time / 0.48, maxf(0.65, scale_factor))
	var hint := LocaleText.text("金色加分 · 连续命中提升倍率")
	if r.wave == 2: hint = LocaleText.text("长耳绿围巾是兔子 · 请放过它")
	if r.wave == 3: hint = LocaleText.text("头盔点两次 · 小心兔子")
	text_at(hint,Vector2(size.x/2,size.y-22),13,Color("c2ccb0"))
	if not r.running and not r.ended:
		var box := Rect2(20,size.y*0.43,size.x-40,164)
		draw_style_box(ArcadeUI.style(Color("f2e7ca"),16),box)
		text_at((LocaleText.text("本轮 %d 星！") % r.wave_stars()) if r.intermission else (LocaleText.text("进度已恢复") if game.resumed else LocaleText.text("守住丰收的果园")),Vector2(box.get_center().x, box.position.y + 25),23,Color("23483c"))
		if not game.has_meta("scene_palette"): text_at(LocaleText.text("点下方按钮进入下一轮") if r.intermission else (LocaleText.text("点继续，计时才会开始") if game.resumed else LocaleText.text("露头再点 · 三轮逐步挑战")),box.get_center()+Vector2(0,18),15,Color("64715c"))

func character(base: Vector2, s: float, kind: int, rise: float, armor: int) -> void:
	if not character_theme:
		_classic_character(base, s, kind, rise, armor)
		return
	var portrait := portraits[kind]
	var fitted := portrait.get_size() * (74 * s / maxf(portrait.get_width(), portrait.get_height()))
	fitted.y *= maxf(0.08, rise)
	var top := base - Vector2(0, fitted.y - 3 * s)
	draw_texture_rect(portrait, Rect2(top - Vector2(fitted.x * 0.5, 0), fitted), false)
	if kind == 1 and 16 * s * rise >= 1.0:
		var crown := PackedVector2Array()
		for v in [Vector2(-12, 0), Vector2(-14, -12), Vector2(-5, -7), Vector2(0, -16), Vector2(5, -7), Vector2(14, -12), Vector2(12, 0)]: crown.append(top + v * s * rise)
		draw_colored_polygon(crown, GOLD)
	if kind == 2 and armor > 1 and 24 * s * rise >= 1.0:
		ellipse(top + Vector2(0, 9 * s * rise), Vector2(25, 12 * rise) * s, Color("738d8e"))
		draw_line(top + Vector2(-26, 14 * rise) * s, top + Vector2(26, 14 * rise) * s, Color("e0e9df"), 4 * s, true)
	if kind == 3:
		var scarf := base - Vector2(0, fitted.y * 0.17)
		draw_line(scarf - Vector2(12 * s, 0), scarf + Vector2(12 * s, 0), Color("70a785"), 5 * s, true)
		draw_line(scarf + Vector2(8, 0) * s, scarf + Vector2(11, 9) * s, Color("70a785"), 4 * s, true)

func _classic_character(base: Vector2, s: float, kind: int, rise: float, armor: int) -> void:
	var p := base-Vector2(0,29*rise*s)
	var stretch := Vector2(s,s*maxf(0.08,rise))
	var fur := Color("ae7952")
	if kind == 1: fur = Color("dba94b")
	if kind == 3: fur = Color("e2d8bd")
	var ears := [Vector2(-23,-22),Vector2(23,-22)]
	for ear in ears:
		if kind == 3:
			ellipse(p+(ear-Vector2(0,17))*stretch,Vector2(9,26)*stretch,fur)
			ellipse(p+(ear-Vector2(0,18))*stretch,Vector2(4,17)*stretch,Color("bf9d87"))
		else:
			ellipse(p+ear*stretch,Vector2(12,12)*stretch,fur.darkened(0.18))
			ellipse(p+ear*stretch,Vector2(6,7)*stretch,Color("cc9d7e"))
	ellipse(p+Vector2(0,8)*stretch,Vector2(32,34)*stretch,fur.darkened(0.17))
	ellipse(p,Vector2(31,29)*stretch,fur)
	ellipse(p+Vector2(-7,-10)*stretch,Vector2(21,15)*stretch,fur.lightened(0.10))
	ellipse(p+Vector2(0,12)*stretch,Vector2(23,14)*stretch,Color("edcf9d") if kind != 3 else Color("f5ebd2"))
	for x in [-11,11]:
		ellipse(p+Vector2(x,-2)*stretch,Vector2(3,4)*stretch,Color("292f2a"))
		ellipse(p+Vector2(x-1,-3)*stretch,Vector2(1,1)*stretch,Color.WHITE)
	ellipse(p+Vector2(0,7)*stretch,Vector2(6,4)*stretch,Color("624638"))
	draw_line(p+Vector2(0,11)*stretch,p+Vector2(0,16)*stretch,Color("79503d"),1.4,true)
	for x in [-24,24]: ellipse(p+Vector2(x,23)*stretch,Vector2(9,6)*stretch,fur.lightened(0.15))
	if kind == 1:
		var crown := PackedVector2Array()
		for v in [Vector2(-16,-24),Vector2(-18,-38),Vector2(-7,-32),Vector2(0,-43),Vector2(7,-32),Vector2(18,-38),Vector2(16,-24)]: crown.append(p+v*stretch)
		draw_colored_polygon(crown,GOLD)
	if kind == 2 and armor > 1:
		ellipse(p+Vector2(0,-20)*stretch,Vector2(33,15)*stretch,Color("738d8e"))
		draw_line(p+Vector2(-34,-13)*stretch,p+Vector2(34,-13)*stretch,Color("c1d0bd"),5*s,true)
		ellipse(p+Vector2(0,-26)*stretch,Vector2(5,5)*stretch,GOLD)
	if kind == 3:
		draw_line(p+Vector2(-24,24)*stretch,p+Vector2(23,24)*stretch,Color("70a785"),8*s,true)
		draw_line(p+Vector2(15,24)*stretch,p+Vector2(20,35)*stretch,Color("70a785"),7*s,true)

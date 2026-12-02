class_name ClassicSpotRules
extends RefCounted

# Pixel-accurate source coordinates, normalized to the 1536 x 1024 paintings.
const HOTSPOTS := [
	Rect2(0.174, 0.215, 0.135, 0.190),
	Rect2(0.550, 0.310, 0.115, 0.170),
	Rect2(0.675, 0.062, 0.115, 0.058),
	Rect2(0.099, 0.744, 0.126, 0.073),
	Rect2(0.824, 0.425, 0.073, 0.110),
	Rect2(0.557, 0.663, 0.076, 0.080),
]
const NIGHT_HOTSPOTS := [Rect2(0.174, 0.145, 0.205, 0.305), Rect2(0.515, 0.239, 0.135, 0.220), Rect2(0.731, 0.075, 0.064, 0.090), Rect2(0.078, 0.729, 0.132, 0.074), Rect2(0.791, 0.374, 0.057, 0.087), Rect2(0.509, 0.655, 0.137, 0.090)]
const GREEN_HOTSPOTS := [Rect2(0.072, 0.13, 0.13, 0.21), Rect2(0.39, 0.115, 0.12, 0.09), Rect2(0.749, 0.16, 0.15, 0.13), Rect2(0.088, 0.359, 0.13, 0.164), Rect2(0.60, 0.532, 0.195, 0.112), Rect2(0.481, 0.719, 0.101, 0.158)]
const SNOW_HOTSPOTS := [Rect2(0.085, 0.192, 0.063, 0.1), Rect2(0.476, 0.15, 0.047, 0.083), Rect2(0.771, 0.051, 0.212, 0.142), Rect2(0.169, 0.51, 0.064, 0.048), Rect2(0.45, 0.522, 0.202, 0.15), Rect2(0.805, 0.295, 0.112, 0.144)]
const GREEN_NAMES := ["钟针的方向", "水壶的提手", "篮中的水果", "花朵的品种", "手套与园艺铲", "育苗格的幼苗"]
const SNOW_NAMES := ["灯笼里的火光", "鸟屋的入口", "风向袋的条纹", "旅行箱的提手", "雪橇篮的礼物", "雪人的帽子"]
const SCENE_TITLES := ["海风茶屋", "星夜书房", "雨后花房", "雪山邮站"]
const SCENE_SHORT := ["茶屋", "星夜", "花房", "邮站"]
const SCENE_ORDER := [0, 1, 0, 1, 0, 1, 2, 3, 2, 3]
const NIGHT_NAMES := ["星图里的行星", "柜门月亮", "星星挂旗", "花盆纹样", "船帆星星", "星形饼干"]
const NAMES := ["茶壶招牌", "窗上的心", "风中旗帜", "花盆纹样", "帆上的条纹", "盘中柠檬"]
const CHAPTERS := [[0, 1, 3], [0, 2, 4], [1, 3, 4, 5], [0, 1, 2, 5], [0, 1, 2, 3, 4, 5], [0, 1, 2, 3, 4, 5], [0, 2, 3, 5], [0, 1, 4, 5], [0, 1, 2, 3, 4, 5], [0, 1, 2, 3, 4, 5]]
var base: Array[int] = []
var changed: Array[int] = []
var differences: Array[int] = []
var found: Array[int] = []
var won := false
var misses := 0
var hints_used := 0
var level := 1
var rng := RandomNumberGenerator.new()

func start(stage: int = 1) -> void:
	level = clampi(stage, 1, CHAPTERS.size())
	base.assign([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	changed.assign(base)
	differences.assign(CHAPTERS[level - 1])
	for index in differences: changed[index] = 1
	found.clear()
	won = false
	misses = 0
	hints_used = 0

func select(index: int) -> bool:
	if won or index not in differences or index in found: return false
	found.append(index)
	won = found.size() == differences.size()
	return true

func hit(point: Vector2, image_size: Vector2) -> int:
	var nearest := -1
	var distance := INF
	for index in differences:
		var rect: Rect2 = hotspot(index)
		var pixel_rect := Rect2(rect.position * image_size, rect.size * image_size)
		var padding := Vector2(maxf(0, 44 - pixel_rect.size.x), maxf(0, 44 - pixel_rect.size.y)) / 2
		pixel_rect = Rect2(pixel_rect.position - padding, pixel_rect.size + padding * 2)
		var candidate := point * image_size
		if pixel_rect.has_point(candidate):
			var d := candidate.distance_to(pixel_rect.get_center())
			if d < distance:
				distance = d
				nearest = index
	return nearest

func hint() -> int:
	for index in differences:
		if index not in found: return index
	return -1

func rating() -> int:
	return maxi(1, 3 - int(misses >= 3) - int(hints_used > 0))

func scene_index() -> int:
	return SCENE_ORDER[level - 1]

func scene_title() -> String:
	return LocaleText.text(SCENE_TITLES[scene_index()])

func hotspot(index: int) -> Rect2:
	return [HOTSPOTS, NIGHT_HOTSPOTS, GREEN_HOTSPOTS, SNOW_HOTSPOTS][scene_index()][index]

func detail_name(index: int) -> String:
	return LocaleText.text([NAMES, NIGHT_NAMES, GREEN_NAMES, SNOW_NAMES][scene_index()][index])

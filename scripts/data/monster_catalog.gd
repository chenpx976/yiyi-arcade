class_name MonsterCatalog
extends RefCounted

# Stable append-only IDs shared by Memory and Tap Match; saved rounds store IDs.
const NAMES := [
	"蘑菇仔", "芽芽冻", "小夜翼", "花花猪", "慢慢螺", "咕咕博士", "雪球怪", "橡果精",
	"枫叶狐", "莓莓兔", "苹果刺", "荷叶蛙", "蜜糖蜂", "枝角鹿", "青壳龟", "星袋狸",
	"绿水灵", "花蘑菇", "漂漂猪", "木妖", "章鱼怪", "蓝水灵", "石头人", "火野猪",
	"蜗牛", "蓝蜗牛", "红蜗牛", "绿蘑菇", "蓝蘑菇", "刺蘑菇", "小蘑菇孢子", "蝙蝠",
	"斧木妖", "树叶木妖", "黑斧木妖", "野猪", "钢甲猪", "青蛇", "鳄鱼", "黑鳄鱼",
	"泡泡鱼", "花花鱼", "海马", "小虾", "小螃蟹", "刺鲀", "潜水企鹅", "冰海豹",
	"褐兔", "白兔", "小仙人掌", "仙人掌", "仙人掌爸爸", "沙漠狐獴", "沙鼠", "小蝎子",
	"玩具白鼠", "玩具黑鼠", "玩具蜘蛛", "绿玩具蜘蛛", "积木石人", "积木石人王", "玩具机器人", "机器人队长",
	"星光精灵", "月光精灵", "日光精灵", "小石球", "石球", "火石球", "冰石球", "食人花",
	"黑食人花", "小火狮", "小黄狮", "小蓝狮", "火狮", "黄狮", "蓝狮", "黑暗独角兽",
	"小雪人", "黑小雪人", "幼雪人", "黑幼雪人", "雪人", "黑雪人", "企鹅", "黑企鹅",
	"灰狼", "白狼", "雪人企鹅", "黑雪人企鹅", "火狸", "云狐", "三尾狐", "月兔",
	"褐色玩具熊", "粉色玩具熊", "玩具熊猫", "玩具木马", "时间幽灵", "时间幽灵队长", "时间幽灵王", "积木机器人"
]
const FAMILIES := [
	"mushroom", "slime", "bat", "pig", "snail", "owl", "yeti", "acorn",
	"fox", "rabbit", "hedgehog", "frog", "bee", "deer", "turtle", "raccoon",
	"slime", "mushroom", "pig", "stump", "octopus", "slime", "stone_golem", "boar",
	"snail", "snail", "snail", "mushroom", "mushroom", "mushroom", "mushroom", "bat",
	"stump", "stump", "stump", "boar", "boar", "snake", "crocodile", "crocodile",
	"fish", "fish", "seahorse", "shrimp", "crab", "puffer", "penguin", "seal",
	"rabbit", "rabbit", "cactus", "cactus", "cactus", "meerkat", "mouse", "scorpion",
	"mouse", "mouse", "spider", "spider", "block_golem", "block_golem", "robot", "robot",
	"pixie", "pixie", "pixie", "stone_orb", "stone_orb", "stone_orb", "stone_orb", "plant",
	"plant", "lion", "lion", "lion", "lion", "lion", "lion", "unicorn_cat",
	"yeti", "yeti", "yeti", "yeti", "yeti", "yeti", "penguin", "penguin",
	"wolf", "wolf", "yeti", "yeti", "raccoon", "fox", "fox", "rabbit",
	"teddy", "teddy", "panda", "horse", "clock", "clock", "clock", "robot"
]
const ATLASES := [
	preload("res://assets/memory/creatures.png"),
	preload("res://assets/memory/creatures-expansion.png"),
	preload("res://assets/memory/maple-01.png"),
	preload("res://assets/memory/maple-02.png"),
	preload("res://assets/memory/maple-03.png"),
	preload("res://assets/memory/maple-04.png"),
	preload("res://assets/memory/maple-05.png"),
	preload("res://assets/memory/maple-06.png"),
	preload("res://assets/memory/maple-07.png"),
	preload("res://assets/memory/maple-08.png"),
	preload("res://assets/memory/maple-09.png"),
	preload("res://assets/memory/maple-10.png"),
	preload("res://assets/memory/maple-11.png")
]
const REGIONS = preload("res://scripts/data/monster_portraits.gd").REGIONS

static func portrait(id: int) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = ATLASES[id / 8]
	texture.region = REGIONS[id]
	return texture

static func sample(count: int) -> Array[int]:
	# Keep similar silhouettes out of the same round, even when colors differ.
	var candidates: Array[int] = []
	for id in range(NAMES.size()): candidates.append(id)
	candidates.shuffle()
	var selected: Array[int] = []
	var families := {}
	for id in candidates:
		if families.has(FAMILIES[id]): continue
		selected.append(id)
		families[FAMILIES[id]] = true
		if selected.size() == count: break
	return selected

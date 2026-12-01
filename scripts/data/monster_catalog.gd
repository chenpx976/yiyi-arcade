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
# Explicit character categories aligned with NAMES; colors, age, toy/material
# modifiers and ranks do not create a new category. Snowman-penguin hybrids
# belong to snowmen. Saved rounds keep their original character IDs.
const CATEGORIES := [
	"蘑菇", "水灵", "蝙蝠", "猪", "蜗牛", "猫头鹰", "雪人", "橡果",
	"狐狸", "兔子", "刺猬", "青蛙", "蜜蜂", "鹿", "乌龟", "狸",
	"水灵", "蘑菇", "猪", "木妖", "章鱼", "水灵", "石人", "猪",
	"蜗牛", "蜗牛", "蜗牛", "蘑菇", "蘑菇", "蘑菇", "蘑菇", "蝙蝠",
	"木妖", "木妖", "木妖", "猪", "猪", "蛇", "鳄鱼", "鳄鱼",
	"鱼", "鱼", "海马", "虾", "螃蟹", "河豚", "企鹅", "海豹",
	"兔子", "兔子", "仙人掌", "仙人掌", "仙人掌", "狐獴", "老鼠", "蝎子",
	"老鼠", "老鼠", "蜘蛛", "蜘蛛", "石人", "石人", "机器人", "机器人",
	"精灵", "精灵", "精灵", "石球", "石球", "石球", "石球", "食人花",
	"食人花", "狮子", "狮子", "狮子", "狮子", "狮子", "狮子", "独角兽",
	"雪人", "雪人", "雪人", "雪人", "雪人", "雪人", "企鹅", "企鹅",
	"狼", "狼", "雪人", "雪人", "狸", "狐狸", "狐狸", "兔子",
	"熊", "熊", "熊猫", "马", "时间幽灵", "时间幽灵", "时间幽灵", "机器人"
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
	# Pick at most one character from each explicit category.
	var candidates: Array[int] = []
	for id in range(NAMES.size()): candidates.append(id)
	candidates.shuffle()
	var selected: Array[int] = []
	var categories := {}
	for id in candidates:
		if categories.has(CATEGORIES[id]): continue
		selected.append(id)
		categories[CATEGORIES[id]] = true
		if selected.size() == count: break
	return selected

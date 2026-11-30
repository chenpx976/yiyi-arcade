class_name MemoryLevels
extends RefCounted

const TOTAL := 100
const CHAPTER_NAMES := ["晨光林口", "蘑菇小径", "露珠花园", "金叶阶梯", "伙伴邮局", "古树封印", "星光回廊", "月下溪谷", "四季试炼", "森林毕业季"]
const CHAPTER_DESCRIPTIONS := ["认识伙伴，学会观察。", "先看一眼，再记住位置。", "增加伙伴，稳稳地找齐。", "每次翻牌都值得认真选择。", "按名单寻找，练习有序记忆。", "先找到伙伴，再解开封印。", "试着连续配对，让星光相连。", "少量限时关，穿插轻松休息。", "复习学过的本领，迎接组合挑战。", "从容完成最终考验，留下你的记忆之星。"]
const COLORS := [Color("327773"), Color("9c674c"), Color("66835d"), Color("9b7c3c"), Color("6f7e9a"), Color("6f7252"), Color("87739b"), Color("456b8a"), Color("9a6c71"), Color("697d48")]
# Ten intentionally paced lessons per chapter. Numbers are pair counts, letters
# select a mechanic. Every chapter ends with a review, never a random difficulty spike.
const PLANS := [
	["3c", "3c", "4c", "3p", "4c", "4p", "3c", "4c", "4p", "4r"],
	["4p", "4c", "5p", "4p", "5c", "5p", "4c", "4x", "5p", "5r"],
	["5c", "5p", "6c", "5p", "6c", "6p", "5c", "6c", "6p", "6r"],
	["5m", "5p", "6m", "6c", "6m", "7p", "6c", "6x", "7m", "7pm"],
	["5o", "5p", "6o", "6c", "6o", "7p", "6c", "7o", "7o", "7po"],
	["5s", "5c", "6s", "6p", "7s", "7c", "6p", "7x", "8s", "8ps"],
	["6b", "6p", "7b", "7c", "7b", "8p", "6c", "8b", "8b", "8pb"],
	["6t", "6c", "7t", "7p", "7t", "8c", "6p", "7x", "8t", "8pt"],
	["7om", "7p", "8sm", "7c", "8pb", "8pt", "6c", "8o", "8s", "8pom"],
	["7pm", "8o", "8ps", "7c", "8pb", "8pt", "7p", "8x", "8pom", "8f"]
]

static func level(id: int) -> Dictionary:
	id = clampi(id, 1, TOTAL)
	var chapter := (id - 1) / 10
	var position := (id - 1) % 10
	var code: String = PLANS[chapter][position]
	var pairs := int(code.left(1))
	var mechanic := code.substr(1)
	var finale := mechanic == "f"
	var preview := 3.5 if mechanic.contains("p") or finale else 0.0
	var ordered := mechanic.contains("o") or finale
	var sealed := mechanic.contains("s")
	var limited := mechanic.contains("m") or finale
	var sprint := mechanic.contains("t")
	var combo := 3 if mechanic.contains("b") else 0
	var limit := (pairs * 3 + (2 if ordered else 0)) if limited else 0
	var seconds := float(pairs * 9 + 8) if sprint else 0.0
	var names: Array[String] = []
	if preview > 0: names.append("晨光预览")
	if ordered: names.append("伙伴名单")
	if sealed: names.append("金叶封印")
	if limited: names.append("步步珍惜")
	if sprint: names.append("月光计时")
	if combo > 0: names.append("星光连击")
	if mechanic == "x": names.append("错落花圃")
	if names.is_empty(): names.append("伙伴集结" if mechanic != "r" else "章节小结")
	var three_moves := pairs + maxi(2, pairs / 2)
	if ordered:
		three_moves = pairs * 2
	return {
		"id": id, "chapter": chapter, "position": position, "pairs": pairs,
		"name": "森林毕业考" if finale else " · ".join(names),
		"columns": 2 if pairs <= 4 else (3 if pairs <= 6 else 4),
		"preview": preview, "ordered": ordered, "seal_after": mini(3, pairs - 1) if sealed else 0,
		"move_limit": limit, "time_limit": seconds, "stagger": mechanic == "x",
		"three_moves": three_moves, "two_moves": pairs * 2 + (pairs if ordered else 2),
		"three_seconds": pairs * 6 if sprint else 0, "two_seconds": pairs * 8 if sprint else 0,
		"three_combo": combo, "two_combo": 2 if combo > 0 else 0,
		"color": COLORS[chapter], "seed": 4702100 + id * 7919
	}

static func make_deck(spec: Dictionary) -> Array[int]:
	var rng := RandomNumberGenerator.new()
	rng.seed = spec.seed
	var values: Array[int] = []
	for i in range(spec.pairs):
		var kind: int = (i + spec.id - 1) % 8
		values.append(kind)
		values.append(kind)
	for i in range(values.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var value := values[i]
		values[i] = values[j]
		values[j] = value
	return values

static func order_for(spec: Dictionary) -> Array[int]:
	var result: Array[int] = []
	for i in range(spec.pairs):
		result.append((i + spec.id - 1) % 8)
	return result

static func stars(spec: Dictionary, moves: int, seconds: float, combo: int, won: bool) -> int:
	if not won: return 0
	if moves <= spec.three_moves and (spec.three_seconds == 0 or seconds <= spec.three_seconds) and combo >= spec.three_combo:
		return 3
	if moves <= spec.two_moves and (spec.two_seconds == 0 or seconds <= spec.two_seconds) and combo >= spec.two_combo:
		return 2
	return 1

static func star_target(spec: Dictionary, rank: int) -> String:
	if rank == 1:
		return "★ 找齐全部伙伴"
	var prefix := "three" if rank == 3 else "two"
	var parts: Array[String] = ["%d 次尝试内" % spec[prefix + "_moves"]]
	if spec[prefix + "_seconds"] > 0:
		parts.append("%d 秒内" % spec[prefix + "_seconds"])
	if spec[prefix + "_combo"] > 0:
		parts.append("最高 %d 连击" % spec[prefix + "_combo"])
	return "★".repeat(rank) + " " + "、".join(parts)

static func description(spec: Dictionary) -> String:
	var parts: Array[String] = ["找到 %d 对伙伴。" % spec.pairs]
	if spec.preview > 0: parts.append("开局可观察 %.1f 秒，预览不计时。" % spec.preview)
	if spec.ordered: parts.append("按提示名单依次配对；顺序不符也计一次尝试。")
	if spec.seal_after > 0: parts.append("先找到 %d 对伙伴，金叶封印卡才会解锁。" % spec.seal_after)
	if spec.move_limit > 0: parts.append("最多 %d 次尝试，失败可重新挑战。" % spec.move_limit)
	if spec.time_limit > 0: parts.append("第一次翻牌起计时，限时 %d 秒。" % spec.time_limit)
	if spec.stagger: parts.append("卡片固定错落排列，不遮挡、不移动。")
	parts.append(star_target(spec, 3))
	parts.append(star_target(spec, 2))
	parts.append(star_target(spec, 1))
	return "\n".join(parts)

class_name MemoryLevels
extends RefCounted

const TOTAL := 100
const PAIR_STAGES := [8, 10, 12, 14, 16]
const CHAPTER_NAMES := ["晨光林口", "蘑菇小径", "露珠花园", "金叶阶梯", "伙伴邮局", "古树封印", "星光回廊", "月下溪谷", "四季试炼", "森林毕业季"]
const CHAPTER_DESCRIPTIONS := ["认识伙伴，学会观察。", "先看一眼，再记住位置。", "记住全部伙伴，稳稳地找齐。", "每次翻牌都值得认真选择。", "按名单寻找，练习有序记忆。", "先找到伙伴，再解开封印。", "试着连续配对，让星光相连。", "少量限时关，穿插轻松休息。", "复习学过的本领，迎接组合挑战。", "从容完成最终考验，留下你的记忆之星。"]
const COLORS := [Color("327773"), Color("9c674c"), Color("66835d"), Color("9b7c3c"), Color("6f7e9a"), Color("6f7252"), Color("87739b"), Color("456b8a"), Color("9a6c71"), Color("697d48")]
# Ten paced lessons per chapter. Letters select mechanics; PAIR_STAGES sets
# the growing cast. Each new stage begins with a preview-only introduction.
const PLANS := [
	["c", "c", "c", "p", "c", "p", "c", "c", "p", "r"],
	["p", "c", "p", "p", "c", "p", "c", "x", "p", "r"],
	["c", "p", "c", "p", "c", "p", "c", "c", "p", "r"],
	["m", "p", "m", "c", "m", "p", "c", "x", "m", "pm"],
	["o", "p", "o", "c", "o", "p", "c", "o", "o", "po"],
	["s", "c", "s", "p", "s", "c", "p", "x", "s", "ps"],
	["b", "p", "b", "c", "b", "p", "c", "b", "b", "pb"],
	["t", "c", "t", "p", "t", "c", "p", "x", "t", "pt"],
	["om", "p", "sm", "c", "pb", "pt", "c", "o", "s", "pom"],
	["pm", "o", "ps", "c", "pb", "pt", "p", "x", "pom", "f"]
]

static func level(id: int) -> Dictionary:
	id = clampi(id, 1, TOTAL)
	var chapter := (id - 1) / 10
	var position := (id - 1) % 10
	var code: String = PLANS[chapter][position]
	var stage := (id - 1) / 20
	var pairs: int = PAIR_STAGES[stage]
	var introduction := id > 1 and (id - 1) % 20 == 0
	var mechanic := "p" if introduction else code
	var finale := mechanic == "f"
	var preview := (4.5 + (pairs - 8) * 0.45 if introduction else 3.5 + (pairs - 8) * 0.35) if mechanic.contains("p") or finale else 0.0
	var ordered := mechanic.contains("o") or finale
	var sealed := mechanic.contains("s")
	var limited := mechanic.contains("m") or finale
	var sprint := mechanic.contains("t")
	var combo := 3 if mechanic.contains("b") else 0
	var limit := (pairs * 3 + (2 if ordered else 0)) if limited else 0
	var seconds := float(pairs * 9 + 8) if sprint else 0.0
	var names: Array[String] = []
	if preview > 0: names.append(LocaleText.text("晨光预览"))
	if ordered: names.append(LocaleText.text("伙伴名单"))
	if sealed: names.append(LocaleText.text("金叶封印"))
	if limited: names.append(LocaleText.text("步步珍惜"))
	if sprint: names.append(LocaleText.text("月光计时"))
	if combo > 0: names.append(LocaleText.text("星光连击"))
	if mechanic == "x": names.append(LocaleText.text("花圃小憩"))
	if names.is_empty(): names.append(LocaleText.text("伙伴集结") if mechanic != "r" else LocaleText.text("章节小结"))
	# Opening lessons allow a careful first exploration; later chapters tighten
	# gradually, with extra room when a larger cast is introduced.
	var three_moves := ceili(pairs * (1.8 - stage * 0.06))
	if id <= 10: three_moves = 18 - (id - 1) / 4
	if introduction: three_moves = pairs * 2
	if ordered:
		three_moves = pairs * 2
	return {
		"id": id, "chapter": chapter, "position": position, "pairs": pairs, "stage": stage, "introduction": introduction,
		"name": LocaleText.text("森林毕业考") if finale else " · ".join(names),
		"columns": 2 if pairs <= 4 else (3 if pairs <= 6 else 4),
		"preview": preview, "ordered": ordered, "seal_after": mini(3, pairs - 1) if sealed else 0,
		"move_limit": limit, "time_limit": seconds,
		"three_moves": three_moves, "two_moves": maxi(three_moves + 2, pairs * 2 + (pairs if ordered else 2)),
		"three_seconds": pairs * 6 if sprint else 0, "two_seconds": pairs * 8 if sprint else 0,
		"three_combo": combo, "two_combo": 2 if combo > 0 else 0,
		"color": COLORS[chapter]
	}

static func make_deck(spec: Dictionary) -> Array[int]:
	var values: Array[int] = []
	for kind in MonsterCatalog.sample(spec.pairs):
		values.append(kind)
		values.append(kind)
	values.shuffle()
	set_round_roles(spec, values)
	return values

static func set_round_roles(spec: Dictionary, deck: Array[int]) -> void:
	var roles: Array[int] = []
	for kind in deck:
		if not kind in roles: roles.append(kind)
	roles.sort()
	var ordered: Array[int] = []
	for i in range(roles.size()):
		ordered.append(roles[(i + spec.id - 1) % roles.size()])
	spec["roles"] = ordered

static func order_for(spec: Dictionary) -> Array[int]:
	var result: Array[int] = []
	if spec.has("roles"):
		result.assign(spec.roles)
	else:
		# Legacy round order, also used before a new round is dealt.
		for i in range(spec.pairs):
			result.append((i + spec.id - 1) % int(spec.pairs))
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
		return LocaleText.text("★ 找齐全部伙伴")
	var prefix := "three" if rank == 3 else "two"
	var parts: Array[String] = [LocaleText.text("%d 次尝试内") % spec[prefix + "_moves"]]
	if spec[prefix + "_seconds"] > 0:
		parts.append(LocaleText.text("%d 秒内") % spec[prefix + "_seconds"])
	if spec[prefix + "_combo"] > 0:
		parts.append(LocaleText.text("最高 %d 连击") % spec[prefix + "_combo"])
	return "★".repeat(rank) + " " + "、".join(parts)

static func preview_spacing(spec: Dictionary) -> float:
	# Special preview stages retain their longer overall observation budget,
	# by spacing cards out rather than revealing most of the board together.
	return maxf(0.16, (float(spec.preview) - MemoryCard.PREVIEW_SPIN_SECONDS) / (int(spec.pairs) * 2 - 1))

static func description(spec: Dictionary) -> String:
	var parts: Array[String] = [LocaleText.text("从 %d 种伙伴中选出 %d 种 · %d 张牌，每种角色恰好两张。重开会更换伙伴和位置，续玩保留原局。") % [MonsterCatalog.NAMES.size(), spec.pairs, spec.pairs * 2]]
	parts.append(LocaleText.text("开局卡片逐张转一圈，留意伙伴的位置。预览不计时；尚未翻牌时重新进场会重播，开始翻牌后续玩不重复展示。"))
	if spec.ordered: parts.append(LocaleText.text("按提示名单依次配对；顺序不符也计一次尝试。"))
	if spec.seal_after > 0: parts.append(LocaleText.text("先找到 %d 对伙伴，金叶封印卡才会解锁。") % spec.seal_after)
	if spec.move_limit > 0: parts.append(LocaleText.text("最多 %d 次尝试，失败可重新挑战。") % spec.move_limit)
	if spec.time_limit > 0: parts.append(LocaleText.text("第一次翻牌起计时，限时 %d 秒。") % spec.time_limit)
	parts.append(star_target(spec, 3))
	parts.append(star_target(spec, 2))
	parts.append(star_target(spec, 1))
	return "\n".join(parts)

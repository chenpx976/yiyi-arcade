class_name UnoRules
extends RefCounted

const PLAYER_NAMES := ["你", "小橘", "小绿", "小蓝"]
const PLAYER_COUNT := 4
enum Difficulty { EASY, MEDIUM, HARD }
const DIFFICULTY_NAMES := ["简单", "中等", "困难"]
var difficulty: Difficulty = Difficulty.MEDIUM

const COLOR_NAMES := ["红色", "黄色", "绿色", "蓝色"]
var deck: Array[Dictionary] = []
var discard: Array[Dictionary] = []
var hands: Array = [[], [], [], []]
var turn := 0
var direction := 1
var current_color := 0
var winner := -1
var drawn_index := -1
var status := LocaleText.text("轮到你了，选择同色或同数字的牌。")
var empty_draws := 0
var manual_uno := false
var uno_pending := -1
var uno_declared := false

func start() -> void:
	deck.clear()
	discard.clear()
	hands = [[], [], [], []]
	turn = 0
	direction = 1
	winner = -1
	drawn_index = -1
	empty_draws = 0
	uno_pending = -1
	uno_declared = false
	for color in range(4):
		deck.append({"color": color, "value": "0"})
		for _copy in range(2):
			for value in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "skip", "reverse", "+2"]:
				deck.append({"color": color, "value": value})
		for value in ["wild", "+4"]:
			deck.append({"color": -1, "value": value})
	deck.shuffle()
	for player in range(PLAYER_COUNT):
		for _i in range(7):
			_draw_one(player)
	# Start on a number so the first turn never has a hidden action effect.
	for i in range(deck.size()):
		if str(deck[i].value).is_valid_int():
			discard.append(deck.pop_at(i))
			break
	current_color = discard.back().color
	status = LocaleText.text("轮到你了，选择同色或同数字的牌。")

func can_play(index: int) -> bool:
	if winner != -1 or index < 0 or index >= hands[turn].size():
		return false
	if drawn_index >= 0 and index != drawn_index:
		return false
	var card: Dictionary = hands[turn][index]
	if card.value == "+4":
		for other in hands[turn]:
			if other.color == current_color:
				return false
		return true
	return card.color == -1 or card.color == current_color or card.value == discard.back().value

func play(index: int, chosen_color: int = -1) -> bool:
	if not can_play(index):
		return false
	var card: Dictionary = hands[turn][index]
	if card.color == -1 and (chosen_color < 0 or chosen_color > 3):
		return false
	var player := turn
	hands[player].remove_at(index)
	discard.append(card)
	current_color = chosen_color if card.color == -1 else int(card.color)
	empty_draws = 0
	status = LocaleText.text("%s 打出 %s") % [LocaleText.text(PLAYER_NAMES[player]), card_name(card)]
	if card.color == -1:
		status += LocaleText.text("，选择") + LocaleText.text(COLOR_NAMES[current_color])
	var steps := 1
	match card.value:
		"reverse": direction *= -1
		"skip": steps = 2
		"+2", "+4":
			var target := posmod(player + direction, PLAYER_COUNT)
			var count := 2 if card.value == "+2" else 4
			for _i in range(count):
				_draw_one(target)
			status += LocaleText.text("，%s 罚抽 %d 张并跳过") % [LocaleText.text(PLAYER_NAMES[target]), count]
			steps = 2
	if hands[player].is_empty():
		winner = player
		status = LocaleText.text("你赢啦！手牌全部出完了。") if player == 0 else LocaleText.text("%s 先出完了手牌，再来一局吧！") % LocaleText.text(PLAYER_NAMES[player])
	elif hands[player].size() == 1:
		if manual_uno and player == 0 and not uno_declared:
			uno_pending = player
			status += LocaleText.text(" · 快喊 UNO！")
		else:
			status += " · UNO！"
	uno_declared = false
	_advance(steps)
	return true

func draw_turn() -> void:
	if winner != -1 or drawn_index >= 0:
		return
	var player := turn
	if _draw_one(player):
		empty_draws = 0
		drawn_index = hands[player].size() - 1
		if can_play(drawn_index):
			status = LocaleText.text("%s 抽到了可出的牌，可以打出或跳过。") % LocaleText.text(PLAYER_NAMES[player])
			return
		status = LocaleText.text("%s 抽了一张牌，本轮跳过。") % LocaleText.text(PLAYER_NAMES[player])
	else:
		empty_draws += 1
		status = LocaleText.text("牌堆暂时为空，本轮跳过。")
		if empty_draws >= PLAYER_COUNT:
			winner = -2
			status = LocaleText.text("没有可用的牌了，本局平局。")
	_advance()

func pass_drawn() -> void:
	if drawn_index < 0 or winner != -1:
		return
	status = LocaleText.text("%s 保留了抽到的牌。") % LocaleText.text(PLAYER_NAMES[turn])
	_advance()

func _advance(steps: int = 1) -> void:
	turn = posmod(turn + direction * steps, PLAYER_COUNT)
	drawn_index = -1

func _draw_one(player: int) -> bool:
	if deck.is_empty() and discard.size() > 1:
		var top: Dictionary = discard.pop_back()
		deck.assign(discard)
		discard = [top]
		deck.shuffle()
	if deck.is_empty():
		return false
	hands[player].append(deck.pop_back())
	return true

func ai_step() -> void:
	if winner != -1:
		return
	if uno_pending >= 0:
		catch_uno()
		return
	var pick := -1
	var best := -INF
	var legal: Array[int] = []
	var next_player := posmod(turn + direction, PLAYER_COUNT)
	var previous_player := posmod(turn - direction, PLAYER_COUNT)
	for index in range(hands[turn].size()):
		if not can_play(index):
			continue
		legal.append(index)
		var card: Dictionary = hands[turn][index]
		# Uses only own cards and public opponent counts, never hidden hands.
		var rating := float(card_points(card)) * 0.25
		if card.color == -1:
			rating -= 18.0 # Preserve flexible wilds while colored plays exist.
		else:
			for other in hands[turn]:
				if other.color == card.color:
					rating += 3.0
		if difficulty == Difficulty.HARD and hands[next_player].size() <= 2 and card.value in ["skip", "+2", "+4"]:
			rating += 45.0
		if difficulty == Difficulty.HARD and card.value == "reverse":
			rating += 30.0 if hands[next_player].size() < hands[previous_player].size() else -5.0
		if rating > best:
			best = rating
			pick = index
	if difficulty == Difficulty.EASY and not legal.is_empty():
		pick = legal.pick_random()
	if pick >= 0:
		play(pick, randi_range(0, 3) if difficulty == Difficulty.EASY else preferred_color(turn))
	elif drawn_index >= 0:
		pass_drawn()
	else:
		draw_turn()

func preferred_color(player: int) -> int:
	var counts := [0, 0, 0, 0]
	for card in hands[player]:
		if card.color >= 0:
			counts[card.color] += 1
	return counts.find(counts.max())

static func symbol(card: Dictionary) -> String:
	match card.value:
		"skip": return "⊘"
		"reverse": return "↺"
		"wild": return LocaleText.text("四色")
	return str(card.value)

static func card_name(card: Dictionary) -> String:
	var prefix: String = LocaleText.text(COLOR_NAMES[card.color]) + " " if card.color >= 0 else ""
	match card.value:
		"skip": return prefix + LocaleText.text("跳过")
		"reverse": return prefix + LocaleText.text("反转")
		"wild": return LocaleText.text("万能换色")
	return prefix + str(card.value)

func declare_uno() -> bool:
	if uno_pending == 0:
		uno_pending = -1
		status = LocaleText.text("你喊出了 UNO！")
		return true
	if turn == 0 and hands[0].size() == 2 and winner == -1:
		uno_declared = true
		status = LocaleText.text("UNO 已准备，打出倒数第二张牌吧。")
		return true
	return false

func catch_uno() -> void:
	if uno_pending < 0:
		return
	var player := uno_pending
	uno_pending = -1
	_draw_one(player)
	_draw_one(player)
	status = LocaleText.text("%s 忘记喊 UNO，被抓到！罚抽两张。") % LocaleText.text(PLAYER_NAMES[player])

static func card_points(card: Dictionary) -> int:
	if str(card.value).is_valid_int():
		return int(card.value)
	return 50 if card.color == -1 else 20

func round_points() -> int:
	if winner < 0:
		return 0
	var total := 0
	for player in range(PLAYER_COUNT):
		if player != winner:
			for card in hands[player]:
				total += card_points(card)
	return total

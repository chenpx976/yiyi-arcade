class_name TapMatchGame
extends ArcadeGame

var rules := TapMatchRules.new()
var level := 1
var undo_button: Button
var shuffle_button: Button
var busy := false

func _ready() -> void:
	game_id = "tap_match"
	game_title = "Tap Match"
	tagline = LocaleText.text("THREE LITTLE FRIENDS / 三个伙伴，刚刚好")
	instructions = LocaleText.text("每局从 104 种伙伴中挑选不同造型的角色。点击未被上层覆盖的伙伴，放入底部 7 格槽。三个相同伙伴会自动消除；槽满则失败，清空棋盘即过关。\n每局有 3 次撤销、2 次洗牌。洗牌保留槽中伙伴和剩余数量，优先补齐槽内已有的一对；若 6 格全不相同，必须先撤销。共四关：30 张入门、54 张进阶、限量道具挑战、90 张大师关。槽满时若还有撤销次数，可以补救。")
	super._ready()

func make_board() -> BoardCanvas:
	var result := TapMatchBoard.new()
	result.rules = rules
	result.tapped.connect(_tap)
	return result

func configure_controls() -> void:
	undo_button = add_action(LocaleText.text("撤销 ×3"), _undo)
	shuffle_button = add_action(LocaleText.text("洗牌 ×2"), _shuffle)
	add_menu_action(LocaleText.text("切换关卡"), _level_menu)
	add_action(LocaleText.text("提示一张"), _hint)

func new_round() -> void:
	super.new_round()
	rules.start(level)
	busy = false
	board.hint = -1
	board.fly_progress = 1
	_refresh()

func _tap(point: Vector2) -> void:
	if round_over or busy or board.fly_progress < 1:
		return
	var index: int = board.hit(point)
	if index < 0:
		return
	var previous := rules.score
	if not rules.select(index):
		status_label.text = LocaleText.text("先移走覆盖在上面的伙伴。")
		return
	board.hint = -1
	board.fly(rules.tiles[index].type, rules.tiles[index].rect.get_center(), mini(6, rules.tray.size() - 1 if rules.score == previous else rules.tray.size()))
	sound("match" if rules.score > previous else "flip")
	if rules.score > previous:
		board.flash = 1
	_refresh()
	if rules.ended:
		busy = true
		var serial := round_serial
		await get_tree().create_timer(0.6, false).timeout
		if is_inside_tree() and serial == round_serial:
			busy = false
			if not rules.won and rules.undos > 0:
				_offer_rescue()
			else:
				_settle()

func _refresh() -> void:
	var remaining := rules.tiles.filter(func(tile: Dictionary): return not tile.removed).size()
	score_label.text = LocaleText.text("第 %d 关 · 剩 %d 张 · %d 分") % [level, remaining, rules.score]
	status_label.text = LocaleText.text("槽位 %d / 7 · %s") % [rules.tray.size(), LocaleText.text("只剩一个空位，仔细选择！") if rules.tray.size() >= 6 else LocaleText.text("三个相同就消除。")]
	undo_button.text = LocaleText.text("撤销 ×%d") % rules.undos
	undo_button.disabled = rules.undos <= 0 or rules.snapshots.is_empty()
	shuffle_button.text = LocaleText.text("洗牌 ×%d") % rules.shuffles
	shuffle_button.disabled = rules.shuffles <= 0
	board.queue_redraw()

func _undo() -> void:
	if not round_over and not busy and board.fly_progress >= 1 and rules.undo():
		board.hint = -1
		_refresh()

func _shuffle() -> void:
	if round_over or busy or board.fly_progress < 1:
		return
	if rules.shuffle_remaining():
		board.hint = -1
		sound("match")
		_refresh()
	else:
		status_label.text = LocaleText.text("6 格图案都不同，先撤销一步，再洗牌。") if rules.shuffles > 0 else LocaleText.text("本局洗牌次数已用完。")

func _hint() -> void:
	if round_over or busy:
		return
	var choice := -1
	var best := -INF
	for i in range(rules.tiles.size()):
		if not rules.available(i):
			continue
		var matches := rules.tray.count(rules.tiles[i].type)
		if rules.tray.size() == 6 and matches < 2:
			continue
		var value := float(matches * 100)
		# Prefer exposing more matching partners when tray counts are tied.
		rules.tiles[i].removed = true
		for j in range(rules.tiles.size()):
			if rules.available(j):
				value += 3 if rules.tiles[j].type == rules.tiles[i].type else 0.1
		rules.tiles[i].removed = false
		if value > best:
			choice = i
			best = value
	board.hint = choice
	board.queue_redraw()
	status_label.text = LocaleText.text("当前没有安全的一步，请先撤销或洗牌。") if choice < 0 else LocaleText.text("优先选择金框伙伴，试着凑成三个。")

func _level_menu() -> void:
	var menu := GameMenu.open(self, LocaleText.text("选择关卡"), LocaleText.text("切换会重新开局。第 1–2 关学习配对；第 3 关减少道具；第 4 关挑战 90 张叠层。"), new_round, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	for number in [1, 2, 3, 4]:
		col.add_child(ArcadeUI.button(LocaleText.text("第 %d 关") % number, func():
			level = number
			menu.close()
			new_round()
		))

func _settle() -> void:
	finish(LocaleText.text("伙伴全部集结！") if rules.won else LocaleText.text("槽位装满啦"), LocaleText.text("第 %d 关 · %d 分") % [level, rules.score], rules.score, rules.won)

func _offer_rescue() -> void:
	var menu := GameMenu.result(self, LocaleText.text("还有一次转机"), LocaleText.text("槽位已满，可以消耗一次撤销回到上一步。"), _settle, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	col.get_child(3).text = LocaleText.text("结束并结算")
	var rescue := ArcadeUI.button(LocaleText.text("撤销补救 ×%d") % rules.undos, func():
		menu.close()
		_undo()
	, true)
	col.add_child(rescue)
	col.move_child(rescue, 2)

func show_finish(title: String, detail: String, serial: int) -> void:
	if not is_inside_tree() or serial != round_serial or not round_over:
		return
	var menu := GameMenu.result(self, title, detail, new_round, back_requested.emit)
	if rules.won and level < 4:
		var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
		var next := ArcadeUI.button(LocaleText.text("挑战第 %d 关") % (level + 1), func():
			level += 1
			menu.close()
			new_round()
		, true)
		col.add_child(next)
		col.move_child(next, 2)

class_name JigsawGame
extends ArcadeGame

var rules := JigsawRules.new()
var dimension := 3
var elapsed := 0.0
var started := false
var selected := -1
var preview_button: Button
var prev_button: Button
var next_button: Button
var hint_button: Button
var assists := 0
var preview_left := 0.0
var hinted: Array[int] = []

func _ready() -> void:
	game_id = "jigsaw"
	game_title = "森林拼图"
	tagline = "PIECE BY PIECE / 把风景，一片片拼回来"
	instructions = "把下方图片碎片拖到上方画框，位置正确会自动吸附。也可以先点碎片，再点目标位置。\n用上一组 / 下一组翻看碎片，原图按钮可开关参考图，提示会标出所选碎片的位置。原图每次显示 3 秒，提示和看原图计入辅助次数，影响星级与得分。提供 9、16、25 片难度；切换难度会重开，旋转屏幕保留进度。"
	super._ready()

func make_board() -> BoardCanvas:
	var result := JigsawBoard.new()
	result.rules = rules
	result.tapped.connect(_tap)
	result.dragged.connect(_drag)
	result.released.connect(_release)
	return result

func configure_controls() -> void:
	prev_button = add_action("← 上一组", _page.bind(-1))
	next_button = add_action("下一组 →", _page.bind(1))
	preview_button = add_action("查看原图", _preview)
	hint_button = add_action("提示位置", _hint)
	add_menu_action("选择难度", _difficulty)
	add_menu_action("边缘碎片优先", _sort_edges)

func new_round() -> void:
	super.new_round()
	rules.start(dimension)
	elapsed = 0
	assists = 0
	preview_left = 0
	hinted.clear()
	started = false
	selected = -1
	board.page = 0
	board.selected = -1
	board.dragging = false
	board.preview = false
	board.hint = -1
	_refresh()

func _tap(point: Vector2) -> void:
	if round_over or rules.complete():
		return
	var piece: int = board.piece_at(point)
	if piece >= 0:
		started = true
		selected = piece
		board.selected = piece
		hint_button.disabled = false
		status_label.text = "已选碎片 · 点目标格放入，也可以拖动"
		board.queue_redraw()
	elif selected >= 0:
		_drop(point)

func _drag(point: Vector2) -> void:
	if round_over or rules.complete():
		return
	if not board.dragging:
		selected = board.piece_at(board.pressed_at / board.size)
		board.selected = selected
		hint_button.disabled = selected < 0
	if selected >= 0:
		started = true
		board.dragging = true
		board.drag_point = point
		board.queue_redraw()

func _release(point: Vector2) -> void:
	if board.dragging:
		board.dragging = false
		_drop(point)

func _drop(point: Vector2) -> void:
	if selected < 0 or round_over:
		return
	started = true
	var target: int = board.target_at(point)
	if target >= 0 and rules.drop(selected, target):
		board.flash = 1
		sound("match", 1 + rules.placed.size() * 0.02)
		selected = -1
		board.selected = -1
		board.hint = -1
		_refresh()
		if rules.complete():
			_complete()
	else:
		status_label.text = "这片还不在这里，再看看画面中的线索。"
		board.queue_redraw()

func _process(delta: float) -> void:
	if preview_left > 0:
		preview_left = maxf(0, preview_left - delta)
		if preview_left == 0:
			board.preview = false
			_refresh()
	if started and not round_over:
		elapsed += delta
		score_label.text = _score_text()

func _refresh() -> void:
	score_label.text = _score_text()
	status_label.text = "拖动碎片到对应位置，正确后会吸附。"
	board.visible_pieces()
	score_label.text = _score_text()
	hint_button.disabled = selected < 0
	prev_button.disabled = board.page == 0
	next_button.disabled = (board.page + 1) * 4 >= rules.remaining().size()
	preview_button.text = "隐藏原图" if board.preview else "查看原图"
	board.queue_redraw()

func _score_text() -> String:
	var pages := maxi(1, ceili(rules.remaining().size() / 4.0))
	return "已拼 %d/%d · 碎片 %d/%d 组 · %d 秒" % [rules.placed.size(), dimension * dimension, board.page + 1, pages, int(elapsed)]

func _page(change: int) -> void:
	board.page = maxi(0, board.page + change)
	selected = -1
	board.selected = -1
	_refresh()

func _preview() -> void:
	if rules.complete():
		return
	board.preview = not board.preview
	preview_left = 3.0 if board.preview else 0.0
	if board.preview:
		assists += 1
		started = true
	_refresh()
	if board.preview:
		status_label.text = "记住这片风景：原图 3 秒后隐藏（辅助 +1）。"

func _hint() -> void:
	if rules.complete():
		return
	if selected < 0:
		status_label.text = "先选择一块碎片，再查看它的位置。"
		return
	if selected not in hinted:
		hinted.append(selected)
		assists += 1
	started = true
	board.hint = selected
	status_label.text = "金框是这片的位置（辅助 %d 次）。" % assists
	board.queue_redraw()

func _difficulty() -> void:
	var menu := GameMenu.open(self, "选择拼图", "选择后重新开始。碎片不旋转，重点观察图案与边缘。", new_round, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	for n in [3, 4, 5]:
		col.add_child(ArcadeUI.button("%d 片" % (n * n), func():
			dimension = n
			menu.close()
			new_round()
		))

func _sort_edges() -> void:
	rules.order.sort_custom(func(a: int, b: int):
		var a_edge := a % dimension == 0 or a % dimension == dimension - 1 or a < dimension or a >= dimension * (dimension - 1)
		var b_edge := b % dimension == 0 or b % dimension == dimension - 1 or b < dimension or b >= dimension * (dimension - 1)
		return a_edge and not b_edge
	)
	board.page = 0
	selected = -1
	board.selected = -1
	_refresh()
	status_label.text = "边缘碎片已排到前面，从画框外围开始拼吧。"

func _complete() -> void:
	started = false
	var serial := round_serial
	await get_tree().create_timer(0.65, false).timeout
	if not is_inside_tree() or serial != round_serial:
		return
	var mistakes := rules.moves - dimension * dimension
	var stars := 3 if assists == 0 and mistakes <= 2 else (2 if assists <= 3 else 1)
	finish("风景拼好了！ " + "★".repeat(stars), "%d 片 · %d 次尝试 · %d 秒 · 辅助 %d 次" % [dimension * dimension, rules.moves, int(elapsed), assists], maxi(100, dimension * dimension * 100 - int(elapsed) - mistakes * 10 - assists * 50), true)

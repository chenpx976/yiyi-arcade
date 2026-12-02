class_name JigsawGame
extends ArcadeGame

var rules := JigsawRules.new()
var dimension := 3
var elapsed := 0.0
var started := false
var selected := -1
var preview_button: Button
var hint_button: Button
var assists := 0

func _ready() -> void:
	game_id = "jigsaw"
	game_title = LocaleText.text("森林拼图")
	tagline = LocaleText.text("PIECE BY PIECE / 交换碎片，拼回风景")
	instructions = LocaleText.text("拖一片到另一片上，松手交换位置；也可以先点一片，再点另一片。拼对的碎片会亮起绿勾并锁定。\n原图随时可看，不限时间、不扣分。「帮我一片」会把选中的碎片归位；没选碎片时自动选择一片。\n提供 9、16、25 片难度，切换难度会重新开始。")
	super._ready()

func make_board() -> BoardCanvas:
	var result := JigsawBoard.new()
	result.rules = rules
	result.tapped.connect(_tap)
	result.dragged.connect(_drag)
	result.released.connect(_release)
	return result

func configure_controls() -> void:
	preview_button = add_action(LocaleText.text("看看原图"), _preview)
	hint_button = add_action(LocaleText.text("帮我一片"), _hint)
	add_menu_action(LocaleText.text("选择难度"), _difficulty)

func new_round() -> void:
	super.new_round()
	rules.start(dimension)
	elapsed = 0
	assists = 0
	started = false
	selected = -1
	board.selected = -1
	board.dragging = false
	board.preview = false
	board.animation = 0
	board.flash = 0
	_refresh()

func _tap(point: Vector2) -> void:
	if board.reference_rect().has_point(point * board.size):
		_preview()
		return
	if round_over or rules.complete() or board.preview or board.animation > 0: return
	var piece: int = board.piece_at(point)
	if piece < 0:
		selected = -1
	elif selected < 0:
		selected = piece
	elif selected == piece:
		selected = -1
	else:
		_drop(point)
		return
	board.selected = selected
	_refresh()

func _drag(point: Vector2) -> void:
	if round_over or rules.complete() or board.preview or board.animation > 0: return
	if not board.dragging:
		selected = board.piece_at(board.pressed_at / board.size)
		board.selected = selected
	if selected >= 0:
		board.dragging = true
		board.drag_point = point
		board.queue_redraw()

func _release(point: Vector2) -> void:
	if board.dragging:
		board.dragging = false
		_drop(point)

func _drop(point: Vector2) -> void:
	if selected < 0 or round_over: return
	var previous: Array[int] = rules.order.duplicate()
	var count := rules.placed.size()
	if rules.drop(selected, board.target_at(point)):
		started = true
		board.animate_swap(previous)
		if rules.placed.size() > count:
			board.flash = 1.2
			sound("match", 1 + rules.placed.size() * 0.02)
		else:
			sound("flip")
	selected = -1
	board.selected = -1
	_refresh()
	if rules.complete(): _complete()

func _process(delta: float) -> void:
	if started and not round_over and not board.preview:
		elapsed += delta

func _refresh() -> void:
	board.selected = selected
	score_label.text = LocaleText.text("森林小屋 · %d/%d 片归位 · %d 步") % [rules.placed.size(), dimension * dimension, rules.moves]
	status_label.text = LocaleText.text("选中一片，再点另一片交换位置") if selected >= 0 else LocaleText.text("慢慢观察，拼回完整的森林风景。")
	if board.preview: status_label.text = LocaleText.text("留意屋顶、树干和小路的位置。")
	hint_button.disabled = rules.complete() or board.preview
	preview_button.text = LocaleText.text("回到拼图") if board.preview else LocaleText.text("看看原图")
	board.queue_redraw()

func _preview() -> void:
	if rules.complete(): return
	board.cancel_gesture()
	selected = -1
	board.selected = -1
	board.preview = not board.preview
	_refresh()

func _hint() -> void:
	if rules.complete() or board.preview or board.animation > 0: return
	if selected < 0: selected = rules.remaining()[0]
	assists += 1
	_drop(board.cell_rect(selected).get_center() / board.size)

func _difficulty() -> void:
	var menu := GameMenu.open(self, LocaleText.text("选一个节奏"), LocaleText.text("切换后重新开始。先从 9 片找找感觉吧。"), new_round, back_requested.emit)
	var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
	for n in [3, 4, 5]:
		var caption := {3: LocaleText.text("9 片 · 轻松入门"), 4: LocaleText.text("16 片 · 仔细观察"), 5: LocaleText.text("25 片 · 慢慢挑战")}
		col.add_child(ArcadeUI.button(caption[n], func():
			dimension = n
			menu.close()
			new_round()
		))

func _complete() -> void:
	started = false
	var serial := round_serial
	await get_tree().create_timer(0.9, false).timeout
	if not is_inside_tree() or serial != round_serial: return
	finish(LocaleText.text("森林风景，拼好了！"), LocaleText.text("%d 片 · %d 次交换 · 用时 %d 秒\n再试一个难度，发现更多细节吧。") % [dimension * dimension, rules.moves, int(elapsed)], dimension * dimension * 100, true)

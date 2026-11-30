extends Control

const GAMES := {
	"memory": {"title": "记忆配对", "en": "WOODLAND FRIENDS", "tag": "记忆力", "time": "约 2 分钟", "desc": "走进森林记忆屋，寻找成双的小伙伴。", "color": Color("e7edd5")},
	"watermelon": {"title": "合成大西瓜", "en": "A LITTLE BIG MELON", "tag": "轻松合成", "time": "约 5 分钟", "desc": "碰一碰，长大一点。下一个是西瓜！", "color": Color("eef2d8")},
	"uno": {"title": "UNO", "en": "ONE CARD, MORE FUN", "tag": "卡牌对战", "time": "约 5 分钟", "desc": "颜色相遇，欢乐出牌，抢先清空手牌。", "color": Color("f5e4dc")},
	"gomoku": {"title": "五子棋", "en": "FIVE IN A ROW", "tag": "策略对弈", "time": "约 5 分钟", "desc": "黑白落子，连成属于你的五子线。", "color": Color("eee1c6")},
	"ludo": {"title": "飞行棋", "en": "READY FOR TAKEOFF", "tag": "四色竞速", "time": "约 15 分钟", "desc": "掷骰起飞，让四架飞机平安抵达。", "color": Color("e4e9ef")},
	"2048": {"title": "2048", "en": "SMALL MOVES, BIG NUMBERS", "tag": "数字合成", "time": "约 5 分钟", "desc": "滑动、相遇，向更大的数字前进。", "color": Color("f0e4cd")},
	"reversi": {"title": "翻转棋", "en": "TURN THE TIDE", "tag": "策略翻转", "time": "约 8 分钟", "desc": "黑白之间，下一步就能翻转局面。", "color": Color("d8e6d8")},
	"tap_match": {"title": "Tap Match", "en": "THREE LITTLE FRIENDS", "tag": "叠层三消", "time": "约 3 分钟", "desc": "三个相同伙伴，刚刚好一起消除。", "color": Color("e5eacb")},
	"snake": {"title": "贪吃蛇", "en": "ONE MORE BITE", "tag": "反应挑战", "time": "约 2 分钟", "desc": "吃一口果子，再长大一点点。", "color": Color("e1ead1")},
	"jigsaw": {"title": "森林拼图", "en": "PIECE BY PIECE", "tag": "图片拼合", "time": "约 4 分钟", "desc": "一片一片，把森林风景拼回来。", "color": Color("e8dfcf")}

}

var store := LibraryStore.new()
var screen: Control
var home_grid: GridContainer
var safe_frame: MarginContainer

func _ready() -> void:
	theme = ArcadeUI.make_theme()
	safe_frame = ArcadeUI.margin(0)
	safe_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(safe_frame)
	if get_viewport() is Window:
		get_window().size_changed.connect(_adapt_canvas)
		_adapt_canvas()
	get_tree().quit_on_go_back = false
	resized.connect(_update_safe_area)
	_update_safe_area()
	store.load_data()
	show_home()

func _replace_screen(next: Control) -> void:
	if is_instance_valid(screen):
		safe_frame.remove_child(screen)
		screen.queue_free()
	screen = next
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	safe_frame.add_child(screen)

func _adapt_canvas() -> void:
	var window := get_window()
	var desired := Vector2i.ZERO
	if OS.has_feature("mobile"):
		desired = DeviceLayout.logical_size(window.size, DisplayServer.screen_get_scale())
	if window.content_scale_size != desired:
		window.content_scale_size = desired
	_update_safe_area.call_deferred()

func _update_safe_area() -> void:
	if not is_instance_valid(safe_frame) or not OS.has_feature("mobile"):
		return
	apply_safe_area(DisplayServer.get_display_safe_area(), get_window().size)

func apply_safe_area(safe: Rect2i, pixels: Vector2i) -> void:
	var insets := DeviceLayout.safe_insets(safe, pixels, get_viewport_rect().size)
	for i in range(4):
		safe_frame.add_theme_constant_override("margin_" + ["left", "top", "right", "bottom"][i], insets[i])

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if is_instance_valid(screen) and not screen is ScrollContainer:
			if screen.has_method("pause_game") and not get_tree().paused:
				screen.pause_game()
		else:
			get_tree().quit()

func show_home() -> void:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 12
	_replace_screen(scroll)
	var margins := ArcadeUI.margin(32)
	margins.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(margins)
	var page := ArcadeUI.column(22)
	margins.add_child(page)
	var nav := ArcadeUI.row(12)
	var logo := ArcadeUI.panel(ArcadeUI.GREEN, 13)
	logo.add_child(ArcadeUI.label("✣", 24, Color.WHITE))
	nav.add_child(logo)
	nav.add_child(ArcadeUI.label("一一游廊", 22))
	nav.add_child(ArcadeUI.spacer())
	var nav_note := ArcadeUI.label("●  随时打开，随心玩一局", 13, ArcadeUI.MUTED)
	nav.add_child(nav_note)
	page.add_child(nav)
	var hero := ArcadeUI.row()
	var intro := ArcadeUI.column(10)
	intro.add_child(ArcadeUI.label("A LITTLE PLAY, EVERY DAY", 12, ArcadeUI.GREEN))
	var hero_title := ArcadeUI.wrapped("给日常，留一点好玩。", 36, ArcadeUI.INK)
	intro.add_child(hero_title)
	intro.add_child(ArcadeUI.wrapped("不赶时间，不刷任务。选一个喜欢的，快乐就从这里开始。", 15))
	hero.add_child(ArcadeUI.expand(intro))
	var note := ArcadeUI.column(5)
	note.alignment = BoxContainer.ALIGNMENT_CENTER
	note.add_child(ArcadeUI.label("JUST FOR FUN", 12, ArcadeUI.MUTED))
	note.add_child(ArcadeUI.label("小小游戏  /  大大开心", 15))
	hero.add_child(note)
	page.add_child(hero)
	var section := ArcadeUI.row(12)
	section.add_child(ArcadeUI.label("所有游戏", 21))
	section.add_child(ArcadeUI.pill("%02d" % GAMES.size()))
	section.add_child(ArcadeUI.spacer())
	section.add_child(ArcadeUI.label("♡ 收藏优先", 13, ArcadeUI.MUTED))
	page.add_child(section)
	home_grid = GridContainer.new()
	home_grid.columns = 3
	home_grid.add_theme_constant_override("h_separation", 22)
	home_grid.add_theme_constant_override("v_separation", 22)
	page.add_child(home_grid)
	for id in store.ordered_ids():
		home_grid.add_child(_game_card(id))
	var footer := ArcadeUI.row()
	var footer_note := ArcadeUI.label("慢慢玩，开心就好。", 13, ArcadeUI.MUTED)
	footer.add_child(footer_note)
	footer.add_child(ArcadeUI.spacer())
	footer.add_child(ArcadeUI.label("%d 款小游戏  ·  无需登录  ·  离线畅玩" % GAMES.size(), 12, ArcadeUI.MUTED))
	page.add_child(footer)
	if store.last_error != OK:
		page.add_child(ArcadeUI.wrapped("收藏暂时无法保存到本机，本次打开期间仍然有效。", 13, Color("b7634e")))
	var grid := home_grid
	var layout := func():
		var compact := scroll.size.x < 700
		grid.columns = 1 if compact else (2 if scroll.size.x < 1040 else 3)
		nav_note.visible = not compact
		note.visible = not compact
		footer_note.visible = not compact
		hero_title.add_theme_font_size_override("font_size", 29 if compact else 36)
		for side in ["left", "right", "top", "bottom"]:
			margins.add_theme_constant_override("margin_" + side, 18 if compact else 32)
	scroll.resized.connect(layout)
	layout.call()

func _game_card(id: String) -> Control:
	var data: Dictionary = GAMES[id]
	var card := ArcadeUI.panel(Color.WHITE, 24)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", ArcadeUI.style(Color.WHITE, 24, ArcadeUI.LINE))
	var col := ArcadeUI.column(12)
	card.add_child(col)
	var art_panel := ArcadeUI.panel(data.color, 17)
	art_panel.custom_minimum_size.y = 180
	var art := CoverArt.new()
	art.kind = id
	art.custom_minimum_size.y = 154
	art_panel.add_child(art)
	col.add_child(art_panel)
	var top := ArcadeUI.row(8)
	var title := ArcadeUI.column(3)
	title.add_child(ArcadeUI.label(data.en, 10, ArcadeUI.MUTED))
	title.add_child(ArcadeUI.label(data.title, 26))
	top.add_child(ArcadeUI.expand(title))
	var favorite := id in store.favorites
	var heart := ArcadeUI.button("♥" if favorite else "♡", func():
		store.toggle(id)
		show_home()
	)
	heart.name = "Favorite_" + id
	heart.tooltip_text = "取消收藏" if favorite else "收藏游戏"
	heart.add_theme_font_size_override("font_size", 26)
	heart.custom_minimum_size = Vector2(48, 48)
	if favorite:
		ArcadeUI.paint_button(heart, Color("fceae4"), Color("c87864"))
	top.add_child(heart)
	col.add_child(top)
	var desc := ArcadeUI.label(data.desc, 13, ArcadeUI.MUTED)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size.y = 28
	col.add_child(desc)
	var tags := ArcadeUI.row(8)
	tags.add_child(ArcadeUI.pill(data.tag))
	tags.add_child(ArcadeUI.label(data.time, 12, ArcadeUI.MUTED))
	col.add_child(tags)
	var play := ArcadeUI.button("开始游戏     ↗", open_game.bind(id), true)
	play.name = "Play_" + id
	play.custom_minimum_size.y = 56
	col.add_child(play)
	return card

func open_game(id: String) -> void:
	var game: Control
	match id:
		"memory":
			game = preload("res://scripts/games/memory_game.gd").new()
			game.campaign_enabled = true
		"watermelon": game = preload("res://scripts/games/watermelon_game.gd").new()
		"uno": game = preload("res://scripts/games/uno_game.gd").new()
		"gomoku", "reversi":
			game = ChessGame.new()
			game.reversi = id == "reversi"
		"ludo": game = LudoGame.new()
		"2048": game = Merge2048Game.new()
		"tap_match": game = TapMatchGame.new()
		"snake": game = SnakeGame.new()
		"jigsaw": game = JigsawGame.new()
		_: return
	game.back_requested.connect(show_home)
	_replace_screen(game)

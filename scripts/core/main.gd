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
	"jigsaw": {"title": "森林拼图", "en": "PIECE BY PIECE", "tag": "图片拼合", "time": "约 4 分钟", "desc": "一片一片，把森林风景拼回来。", "color": Color("e8dfcf")},
	"dice": {"title": "摇骰子", "en": "SHAKE & ROLL", "tag": "轻松互动", "time": "随手一摇", "desc": "点一下，或晃一晃，让骰子决定这一刻。", "color": Color("deeadc")}

}

var store := LibraryStore.new()
var screen: Control
var home_grid: GridContainer
var favorites_only := false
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
	var page := ArcadeUI.column(20)
	margins.add_child(page)
	var nav := ArcadeUI.row(12)
	var logo := ArcadeUI.panel(ArcadeUI.GREEN, 13)
	logo.add_child(ArcadeUI.label("游", 22, Color.WHITE))
	nav.add_child(logo)
	nav.add_child(ArcadeUI.label("一一游廊", 22))
	nav.add_child(ArcadeUI.spacer())
	var nav_note := ArcadeUI.label("●  随时打开，随心玩一局", 13, ArcadeUI.MUTED)
	nav.add_child(nav_note)
	page.add_child(nav)
	var hero_panel := ArcadeUI.panel(Color("e7eddf"), 22)
	var hero := ArcadeUI.column(8)
	hero_panel.add_child(hero)
	hero.add_child(ArcadeUI.label("给自己，一小段快乐。", 12, ArcadeUI.GREEN))
	var hero_title := ArcadeUI.wrapped("今天，想玩点什么？", 32, ArcadeUI.INK)
	hero.add_child(hero_title)
	hero.add_child(ArcadeUI.wrapped("不用准备，选一个就能开始。", 14))
	var surprise := ArcadeUI.button("随便玩一局  →", func(): open_game(LibraryStore.IDS.pick_random()), true)
	surprise.custom_minimum_size.y = 46
	surprise.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	hero.add_child(surprise)
	page.add_child(hero_panel)
	var section := ArcadeUI.row(8)
	var all_games := ArcadeUI.button("全部游戏 · %d" % GAMES.size(), func():
		favorites_only = false
		show_home()
	, not favorites_only)
	all_games.custom_minimum_size.y = 44
	section.add_child(all_games)
	var saved := ArcadeUI.button("我的收藏 · %d" % store.favorites.size(), func():
		favorites_only = true
		show_home()
	, favorites_only)
	saved.custom_minimum_size.y = 44
	section.add_child(saved)
	page.add_child(section)
	home_grid = GridContainer.new()
	home_grid.columns = 3
	home_grid.add_theme_constant_override("h_separation", 22)
	home_grid.add_theme_constant_override("v_separation", 22)
	page.add_child(home_grid)
	for id in store.ordered_ids():
		if not favorites_only or id in store.favorites:
			home_grid.add_child(_game_card(id))
	if favorites_only and store.favorites.is_empty():
		page.add_child(ArcadeUI.wrapped("还没有收藏。点击「全部游戏」，用卡片上的爱心留下喜欢的游戏。", 15))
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
		footer_note.visible = not compact
		hero_title.add_theme_font_size_override("font_size", 25 if compact else 32)
		for game_card in grid.get_children():
			_adapt_home_card(game_card, compact)
		for side in ["left", "right", "top", "bottom"]:
			margins.add_theme_constant_override("margin_" + side, 16 if compact else 32)
	scroll.resized.connect(layout)
	layout.call()

func _game_card(id: String) -> Control:
	var data: Dictionary = GAMES[id]
	var card := ArcadeUI.panel(Color.WHITE, 24)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", ArcadeUI.style(Color.WHITE, 24, ArcadeUI.LINE))
	var body := BoxContainer.new()
	body.vertical = true
	body.add_theme_constant_override("separation", 12)
	card.add_child(body)
	var col := ArcadeUI.column(8)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var art_panel := ArcadeUI.panel(data.color, 17)
	art_panel.custom_minimum_size.y = 124
	var art := CoverArt.new()
	art.kind = id
	art.custom_minimum_size.y = 100
	art_panel.add_child(art)
	body.add_child(art_panel)
	body.add_child(col)
	var top := ArcadeUI.row(8)
	var title := ArcadeUI.column(3)
	var english := ArcadeUI.label(data.en, 10, ArcadeUI.MUTED)
	title.add_child(english)
	var game_title := ArcadeUI.label(data.title, 23)
	title.add_child(game_title)
	top.add_child(ArcadeUI.expand(title))
	var favorite := id in store.favorites
	var heart := ArcadeUI.button("♥" if favorite else "♡", func():
		store.toggle(id)
		show_home()
	)
	heart.name = "Favorite_" + id
	heart.tooltip_text = "取消收藏" if favorite else "收藏游戏"
	heart.add_theme_font_size_override("font_size", 22)
	heart.custom_minimum_size = Vector2(44, 44)
	if favorite:
		ArcadeUI.paint_button(heart, Color("fceae4"), Color("c87864"))
	for state in ["normal", "hover", "pressed", "focus"]:
		var heart_style := ArcadeUI.style(Color("fceae4") if favorite else Color.WHITE, 12, ArcadeUI.GREEN if state == "focus" else ArcadeUI.LINE)
		if state in ["hover", "pressed"]:
			heart_style.bg_color = Color("edf4e9")
		heart_style.content_margin_left = 6
		heart_style.content_margin_right = 6
		heart_style.content_margin_top = 2
		heart_style.content_margin_bottom = 2
		heart.add_theme_stylebox_override(state, heart_style)
	top.add_child(heart)
	col.add_child(top)
	var desc := ArcadeUI.label(data.desc, 13, ArcadeUI.MUTED)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size.y = 28
	col.add_child(desc)
	var tags := ArcadeUI.row(8)
	tags.add_child(ArcadeUI.pill(data.tag))
	var duration := ArcadeUI.label(data.time, 12, ArcadeUI.MUTED)
	tags.add_child(duration)
	col.add_child(tags)
	var play := ArcadeUI.button("开始玩  →", open_game.bind(id), true)
	play.name = "Play_" + id
	play.custom_minimum_size.y = 44
	col.add_child(play)
	card.set_meta("layout", [body, art_panel, art, english, game_title, desc, duration])
	return card

func _adapt_home_card(card: Control, compact: bool) -> void:
	var parts: Array = card.get_meta("layout")
	parts[0].vertical = not compact
	var art_style := parts[1].get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	art_style.content_margin_left = 2 if compact else 18
	art_style.content_margin_right = 2 if compact else 18
	parts[1].add_theme_stylebox_override("panel", art_style)
	parts[1].custom_minimum_size = Vector2(82, 0) if compact else Vector2(0, 124)
	parts[2].custom_minimum_size = Vector2(0, 0) if compact else Vector2(0, 100)
	parts[3].visible = not compact
	parts[4].add_theme_font_size_override("font_size", 20 if compact else 23)
	parts[5].visible = not compact
	parts[6].visible = not compact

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
		"dice": game = DiceGame.new()
		_: return
	game.back_requested.connect(show_home)
	_replace_screen(game)

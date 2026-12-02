extends Control

const GAMES := {
	"memory": {"title": "记忆大挑战", "en": "WOODLAND FRIENDS", "tag": "记忆力", "time": "约 2 分钟", "desc": "走进森林记忆屋，寻找成双的小伙伴。", "color": Color("e7edd5")},
	"watermelon": {"title": "合成大西瓜", "en": "A LITTLE BIG MELON", "tag": "轻松合成", "time": "约 5 分钟", "desc": "碰一碰，长大一点。下一个是西瓜！", "color": Color("eef2d8")},
	"uno": {"title": "UNO", "en": "ONE CARD, MORE FUN", "tag": "卡牌对战", "time": "约 5 分钟", "desc": "颜色相遇，欢乐出牌，抢先清空手牌。", "color": Color("f5e4dc")},
	"gomoku": {"title": "五子棋", "en": "FIVE IN A ROW", "tag": "策略对弈", "time": "约 5 分钟", "desc": "黑白落子，连成属于你的五子线。", "color": Color("eee1c6")},
	"ludo": {"title": "飞行棋", "en": "READY FOR TAKEOFF", "tag": "四色竞速", "time": "约 15 分钟", "desc": "掷骰起飞，让四架飞机平安抵达。", "color": Color("e4e9ef")},
	"2048": {"title": "2048", "en": "SMALL MOVES, BIG NUMBERS", "tag": "数字合成", "time": "约 5 分钟", "desc": "滑动、相遇，向更大的数字前进。", "color": Color("f0e4cd")},
	"reversi": {"title": "翻转棋", "en": "TURN THE TIDE", "tag": "策略翻转", "time": "约 8 分钟", "desc": "黑白之间，下一步就能翻转局面。", "color": Color("d8e6d8")},
	"tap_match": {"title": "Tap Match", "en": "THREE LITTLE FRIENDS", "tag": "叠层三消", "time": "约 3 分钟", "desc": "三个相同伙伴，刚刚好一起消除。", "color": Color("e5eacb")},
	"snake": {"title": "贪吃蛇", "en": "ONE MORE BITE", "tag": "反应挑战", "time": "约 2 分钟", "desc": "吃一口果子，再长大一点点。", "color": Color("e1ead1")},
	"jigsaw": {"title": "森林拼图", "en": "PIECE BY PIECE", "tag": "图片拼合", "time": "约 4 分钟", "desc": "一片一片，把森林风景拼回来。", "color": Color("e8dfcf")},
	"dice": {"title": "摇骰子", "en": "SHAKE & ROLL", "tag": "轻松互动", "time": "随手一摇", "desc": "点一下，或晃一晃，让骰子决定这一刻。", "color": Color("deeadc")},
	"tetris": {"title": "俄罗斯方块", "en": "STACK · CLEAR · REPEAT", "tag": "街机挑战", "time": "2 分钟起", "desc": "暂存、连消、四行全消。三种模式，挑战你的最佳表现。", "color": Color("dee6ef")},
	"bubble": {"title": "泡泡龙", "en": "TIDAL LAB", "tag": "瞄准消除", "time": "约 3 分钟", "desc": "反弹瞄准、拆解桥梁，用有限弹药救出信标。", "color": Color("e3ecd9")},
	"mole": {"title": "打地鼠", "en": "ORCHARD PATROL", "tag": "眼明手快", "time": "约 1 分钟", "desc": "三轮果园守卫：连击、破盔，记得避开兔子。", "color": Color("e6eacd")},
	"breakout": {"title": "打砖块", "en": "ORBIT BREAKER", "tag": "弹球挑战", "time": "约 3 分钟", "desc": "八条航道、装甲与爆破，掌控每次落点反弹。", "color": Color("e6e9e0")},
	"sokoban": {"title": "推箱子", "en": "WAREHOUSE", "tag": "经典解谜", "time": "约 3 分钟", "desc": "规划站位与通道，把每个木箱送入泊位。", "color": Color("e9e1cc")},
	"link": {"title": "连连看", "en": "FOREST FRIENDS", "tag": "图案消除", "time": "约 3 分钟", "desc": "森林伙伴，两折寻路，挑战下落与限时连消。", "color": Color("e9ecd6")},
	"spot": {"title": "找不同", "en": "PAINTED JOURNEYS", "tag": "观察发现", "time": "约 2 分钟", "desc": "漫游多幅画境，放大比较，收藏你的观察之星。", "color": Color("e1ebdb")},
	"mines": {"title": "扫雷", "en": "COASTAL SURVEY", "tag": "数字推理", "time": "约 3 分钟", "desc": "翻开、插旗、连开，在经典大棋盘中步步推理。", "color": Color("e5ead2")}

}

var store := LibraryStore.new()
var screen: Control
var home_grid: GridContainer
var favorites_only := false
var home_scroll_position := 0
var last_opened_id := ""
var safe_frame: MarginContainer
var rotation_owns_pause := false
var web_layout_elapsed := 0.0
var current_game_id := ""

func _ready() -> void:
	theme = ArcadeUI.make_theme()
	process_mode = Node.PROCESS_MODE_ALWAYS
	safe_frame = ArcadeUI.margin(0)
	safe_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(safe_frame)
	if get_viewport() is Window:
		get_window().size_changed.connect(_adapt_canvas)
		_adapt_canvas()
	resized.connect(_update_safe_area)
	_update_safe_area()
	store.load_data()
	get_node("/root/Language").changed.connect(_language_changed)
	if OS.has_feature("web"):
		_language_changed("")
		apply_game_route(str(JavaScriptBridge.eval("window.YiyiShare.getGame()")))
	else:
		show_home()

func _language_changed(_locale: String) -> void:
	if not OS.has_feature("web"): return
	var titles := {}
	for id in GAMES: titles[id] = LocaleText.text(GAMES[id].title)
	JavaScriptBridge.eval("window.YiyiShare.configure(" + JSON.stringify(titles) + ")")

var session_elapsed := 0.0

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST] and is_instance_valid(screen):
		GameSessions.save(screen)

func _replace_screen(next: Control) -> void:
	if is_instance_valid(screen):
		GameSessions.save(screen)
		safe_frame.remove_child(screen)
		screen.queue_free()
	screen = next
	screen.process_mode = Node.PROCESS_MODE_PAUSABLE
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	safe_frame.add_child(screen)

func _adapt_canvas() -> void:
	var window := get_window()
	var desired := Vector2i.ZERO
	if OS.has_feature("web"):
		# CSS pixels are authoritative; screen scale can differ between Safari and PWA.
		var dimensions: Variant = JSON.parse_string(str(JavaScriptBridge.eval("JSON.stringify([document.getElementById('canvas').clientWidth, document.getElementById('canvas').clientHeight])")))
		if dimensions is Array and dimensions.size() == 2:
			desired = Vector2i(maxi(1, int(dimensions[0])), maxi(1, int(dimensions[1])))
	elif OS.has_feature("mobile"):
		desired = DeviceLayout.logical_size(window.size, DisplayServer.screen_get_scale())
	if window.content_scale_size != desired:
		window.content_scale_size = desired
	_update_safe_area.call_deferred()

func _process(delta: float) -> void:
	session_elapsed += delta
	if session_elapsed >= 2.0:
		session_elapsed = 0.0
		if is_instance_valid(screen): GameSessions.save(screen)
	if not OS.has_feature("web"):
		return
	web_layout_elapsed += delta
	if web_layout_elapsed < 0.2:
		return
	web_layout_elapsed = 0
	_adapt_canvas()
	var route := str(JavaScriptBridge.eval("window.YiyiShare.getGame()"))
	if route != current_game_id:
		apply_game_route(route)
	var rotated := bool(JavaScriptBridge.eval("!document.getElementById('rotate-device').hidden"))
	set_rotation_blocked(rotated)

func set_rotation_blocked(blocked: bool) -> void:
	if blocked and not get_tree().paused:
		if screen is ArcadeGame:
			screen.board.cancel_gesture()
		elif GameSessions.identity(screen) == "watermelon":
			screen.board.active_touch = -1
			screen.board.pointer_down = false
		rotation_owns_pause = true
		get_tree().paused = true
	elif not blocked and rotation_owns_pause:
		rotation_owns_pause = false
		get_tree().paused = false

func _update_safe_area() -> void:
	if not is_instance_valid(safe_frame):
		return
	if OS.has_feature("web"):
		var insets: Variant = JSON.parse_string(str(JavaScriptBridge.eval("JSON.stringify(['Left','Top','Right','Bottom'].map(s => parseFloat(getComputedStyle(document.getElementById('safe-area'))['padding'+s]) || 0))")))
		if insets is Array and insets.size() == 4:
			for i in range(4):
				safe_frame.add_theme_constant_override("margin_" + ["left", "top", "right", "bottom"][i], ceili(float(insets[i])))
		return
	if not OS.has_feature("mobile"):
		return
	apply_safe_area(DisplayServer.get_display_safe_area(), get_window().size)

func apply_safe_area(safe: Rect2i, pixels: Vector2i) -> void:
	var insets := DeviceLayout.safe_insets(safe, pixels, get_viewport_rect().size)
	for i in range(4):
		safe_frame.add_theme_constant_override("margin_" + ["left", "top", "right", "bottom"][i], insets[i])

func show_home() -> void:
	current_game_id = ""
	_sync_web_route()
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
	var heading := ArcadeUI.column(4)
	heading.add_child(ArcadeUI.label(LocaleText.text("一一游廊"), 32))
	heading.add_child(ArcadeUI.label(LocaleText.text("挑一款，开心一会儿。"), 14, ArcadeUI.MUTED))
	nav.add_child(ArcadeUI.expand(heading))
	var surprise := ArcadeUI.button(LocaleText.text("随心玩"), func(): enter_game(LibraryStore.IDS.pick_random()))
	surprise.custom_minimum_size.y = 44
	surprise.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	surprise.add_theme_font_size_override("font_size", 15)
	ArcadeUI.paint_button(surprise, Color("e6eee6"), ArcadeUI.GREEN)
	var settings := ArcadeUI.navigation_button("settings", LocaleText.text("设置"), show_settings)
	settings.name = "OpenSettings"
	settings.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nav.add_child(settings)
	page.add_child(nav)
	page.add_child(surprise)
	var segment := ArcadeUI.panel(Color("e9ece5"), 15)
	var segment_style := ArcadeUI.style(Color("e9ece5"), 15)
	segment_style.content_margin_left = 4
	segment_style.content_margin_right = 4
	segment_style.content_margin_top = 4
	segment_style.content_margin_bottom = 4
	segment.add_theme_stylebox_override("panel", segment_style)
	var section := ArcadeUI.row(4)
	segment.add_child(section)
	for only_saved in [false, true]:
		var text := LocaleText.text("我的收藏 · %d") % store.favorites.size() if only_saved else LocaleText.text("全部游戏 · %d") % GAMES.size()
		var tab := ArcadeUI.button(text, func():
			favorites_only = only_saved
			home_scroll_position = 0
			last_opened_id = ""
			show_home()
		)
		tab.custom_minimum_size.y = 44
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.add_theme_font_size_override("font_size", 14)
		ArcadeUI.paint_button(tab, Color.WHITE if favorites_only == only_saved else Color.TRANSPARENT, ArcadeUI.INK if favorites_only == only_saved else ArcadeUI.MUTED)
		section.add_child(tab)
	page.add_child(segment)
	home_grid = GridContainer.new()
	home_grid.columns = 3
	home_grid.add_theme_constant_override("h_separation", 22)
	home_grid.add_theme_constant_override("v_separation", 22)
	page.add_child(home_grid)
	for id in store.ordered_ids():
		if not favorites_only or id in store.favorites:
			home_grid.add_child(_game_card(id))
	if favorites_only and store.favorites.is_empty():
		page.add_child(ArcadeUI.wrapped(LocaleText.text("还没有收藏。点击「全部游戏」，用卡片上的爱心留下喜欢的游戏。"), 15))
	var footer := ArcadeUI.row()
	var footer_note := ArcadeUI.label(LocaleText.text("慢慢玩，开心就好。"), 13, ArcadeUI.MUTED)
	footer.add_child(footer_note)
	footer.add_child(ArcadeUI.spacer())
	footer.add_child(ArcadeUI.label(LocaleText.text("%d 款小游戏  ·  无需登录  ·  离线畅玩") % GAMES.size(), 12, ArcadeUI.MUTED))
	page.add_child(footer)
	if store.last_error != OK:
		page.add_child(ArcadeUI.wrapped(LocaleText.text("收藏暂时无法保存到本机，本次打开期间仍然有效。"), 13, Color("b7634e")))
	var grid := home_grid
	var layout := func():
		var compact := scroll.size.x < 700
		grid.columns = 1 if compact else (2 if scroll.size.x < 1040 else 3)
		footer_note.visible = not compact
		for game_card in grid.get_children():
			_adapt_home_card(game_card, compact)
		for side in ["left", "right", "top", "bottom"]:
			margins.add_theme_constant_override("margin_" + side, 16 if compact else 32)
	scroll.resized.connect(layout)
	layout.call()
	_allow_home_scroll(margins)
	_restore_home_position.call_deferred(scroll)

func show_settings() -> void:
	if screen is ScrollContainer:
		home_scroll_position = screen.scroll_vertical
	var settings := AppSettings.new()
	settings.back_requested.connect(show_home)
	_replace_screen(settings)

func _allow_home_scroll(node: Control) -> void:
	# Touch drags must reach ScrollContainer even when they begin on a card
	# or button. Its scroll notification also cancels pressed child buttons.
	if node.mouse_filter == Control.MOUSE_FILTER_STOP:
		node.mouse_filter = Control.MOUSE_FILTER_PASS
	for child in node.get_children():
		if child is Control:
			_allow_home_scroll(child)

func _restore_home_position(scroll: ScrollContainer) -> void:
	if not is_instance_valid(scroll) or scroll != screen:
		return
	if not last_opened_id.is_empty():
		var play := scroll.find_child("Play_" + last_opened_id, true, false) as Button
		if play: play.grab_focus()
	scroll.set_deferred("scroll_vertical", home_scroll_position)

func _game_card(id: String) -> Control:
	var data: Dictionary = GAMES[id]
	var card := preload("res://scripts/ui/home_game_card.gd").new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var frame := ArcadeUI.style(Color.WHITE, 22, Color("e8ebe4"))
	frame.content_margin_left = 12
	frame.content_margin_right = 12
	frame.content_margin_top = 12
	frame.content_margin_bottom = 12
	card.add_theme_stylebox_override("panel", frame)
	var body := BoxContainer.new()
	body.vertical = true
	body.add_theme_constant_override("separation", 14)
	card.add_child(body)
	var art := GameCover.new()
	art.game_id = id
	art.custom_minimum_size = Vector2(0, 220)
	body.add_child(art)
	var col := ArcadeUI.column(6)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	body.add_child(col)
	var title := ArcadeUI.label(LocaleText.text(data.title), 22)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(title)
	var category := ArcadeUI.label(LocaleText.text(data.tag) + " · " + LocaleText.text(data.time), 12, ArcadeUI.MUTED)
	category.clip_text = true
	col.add_child(category)
	var desc := ArcadeUI.wrapped(LocaleText.text(data.desc), 13)
	col.add_child(desc)
	var actions := ArcadeUI.row(8)
	card.activated.connect(enter_game.bind(id))
	var play := ArcadeUI.button(LocaleText.text("开始"), enter_game.bind(id))
	play.name = "Play_" + id
	play.custom_minimum_size.y = 44
	play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play.add_theme_font_size_override("font_size", 15)
	ArcadeUI.paint_button(play, Color("e7f0e9"), ArcadeUI.GREEN)
	actions.add_child(play)
	var heart := ArcadeUI.navigation_button("heart", LocaleText.text("取消收藏") if id in store.favorites else LocaleText.text("收藏游戏"), func():
		home_scroll_position = (screen as ScrollContainer).scroll_vertical
		last_opened_id = ""
		store.toggle(id)
		show_home()
	)
	heart.name = "Favorite_" + id
	heart.selected = id in store.favorites
	actions.add_child(heart)
	col.add_child(actions)
	card.set_meta("layout", [body, art, title, desc])
	return card

func _adapt_home_card(card: Control, compact: bool) -> void:
	var parts: Array = card.get_meta("layout")
	parts[0].vertical = not compact
	var edge := 100.0 if screen.size.x < 360 else 120.0
	parts[1].custom_minimum_size = Vector2(edge, edge) if compact else Vector2(0, 220)
	parts[1].size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parts[2].add_theme_font_size_override("font_size", 19 if compact else 22)
	parts[3].visible = not compact

func enter_game(id: String) -> void:
	if not GAMES.has(id): return
	_remember_library_position(id)
	if OS.has_feature("web") and not get_node("/root/WebPacks").available(id):
		var download := preload("res://scripts/ui/game_download.gd").new()
		download.game_id = id
		download.details = GAMES[id]
		download.back_requested.connect(show_home)
		download.ready_requested.connect(func():
			if screen == download and not download.is_queued_for_deletion(): enter_game(id)
		)
		current_game_id = id
		_sync_web_route()
		_replace_screen(download)
		return
	var preparation := GamePreparation.new()
	preparation.game = _create_game(id, true)
	preparation.game_id = id
	preparation.details = GAMES[id]
	preparation.back_requested.connect(show_home)
	preparation.play_requested.connect(_begin_prepared_game.bind(id))
	_replace_screen(preparation)
	current_game_id = id
	_sync_web_route()

func _remember_library_position(id: String) -> void:
	if screen is ScrollContainer:
		home_scroll_position = screen.scroll_vertical
		last_opened_id = id

func _begin_prepared_game(game: Control, new_round: bool, options: Dictionary, id: String) -> void:
	game.back_requested.connect(show_home)
	_replace_screen(game)
	game.show()
	preload("res://scripts/ui/game_atmosphere.gd").install(game, id)
	if new_round: GamePreparation.start_new_game(game, options)
	GamePreparation.resume_game(game, id)

func open_game(id: String, launch: bool = false) -> void:
	if launch:
		enter_game(id)
		return
	if not GAMES.has(id): return
	_remember_library_position(id)
	var game := _create_game(id, false)
	game.back_requested.connect(show_home)
	_replace_screen(game)
	GameSessions.restore(game, id)
	GameSessions.started(game)
	preload("res://scripts/ui/game_atmosphere.gd").install(game, id)
	current_game_id = id
	_sync_web_route()

func _create_game(id: String, pending: bool) -> Control:
	var game: Control
	var scripts := {
		"memory": "res://scripts/games/memory_game.gd",
		"watermelon": "res://scripts/games/watermelon_game.gd",
		"uno": "res://scripts/games/uno_game.gd",
		"gomoku": "res://scripts/games/chess_game.gd",
		"reversi": "res://scripts/games/chess_game.gd",
		"ludo": "res://scripts/games/ludo_game.gd",
		"2048": "res://scripts/games/merge2048_game.gd",
		"tap_match": "res://scripts/games/tap_match_game.gd",
		"snake": "res://scripts/games/snake_game.gd",
		"jigsaw": "res://scripts/games/jigsaw_game.gd",
		"dice": "res://scripts/games/dice_game.gd",
		"tetris": "res://scripts/games/tetris_arcade_game.gd",
		"bubble": "res://scripts/games/bubble_arcade_game.gd",
		"mole": "res://scripts/games/mole_arcade_game.gd",
		"breakout": "res://scripts/games/breakout_arcade_game.gd",
		"sokoban": "res://scripts/games/sokoban_arcade_game.gd",
		"link": "res://scripts/games/link_arcade_game.gd",
		"spot": "res://scripts/games/spot_arcade_game.gd",
		"mines": "res://scripts/games/mines_arcade_game.gd",
	}
	if not scripts.has(id): return null
	game = load(scripts[id]).new()
	if id == "memory": game.campaign_enabled = true
	if id in ["gomoku", "reversi"]: game.reversi = id == "reversi"
	game.set_meta("session_id", id)
	game.set_meta("session_entry_pending", pending)
	return game

func _sync_web_route() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.YiyiShare.setGame(" + JSON.stringify(current_game_id) + ")")

func apply_game_route(id: String) -> void:
	var destination := id if GAMES.has(id) else ""
	if is_instance_valid(screen) and destination == current_game_id:
		return
	# Browser navigation can leave a paused game; deferred menu deletion must not
	# change pause ownership in the new screen.
	if is_instance_valid(screen):
		if GameSessions.identity(screen) == "memory" and screen.campaign_enabled:
			screen._save_round()
		for child in screen.get_children():
			if child is GameMenu: child.owns_pause = false
	get_tree().paused = false
	rotation_owns_pause = false
	if destination.is_empty(): show_home()
	else: enter_game(destination)

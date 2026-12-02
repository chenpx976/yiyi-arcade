class_name WatermelonGame
extends Control

signal back_requested
var board: FruitBoard
var score_label: Label
var next_label: Label
var next_preview: FruitPreview
var message: Label
var content: BoxContainer
var side: VBoxContainer
var stage: FruitStage
var title: Label
var route: Label
var profile := ArcadeProgress.new()
var best_label: Label
var danger_label: Label
var sound: AudioStreamPlayer
var stats: BoxContainer

func _ready() -> void:
	var page := ArcadeUI.play_page(self)
	ArcadeUI.play_heading(page, LocaleText.text("合成大西瓜"), pause_game)
	page.add_theme_constant_override("separation", 8)
	content = BoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(content)
	stage = FruitStage.new()
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board = stage.board
	side = ArcadeUI.column(6)
	side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title = ArcadeUI.wrapped(LocaleText.text("让快乐，越变越大。"), 24, ArcadeUI.INK)
	side.add_child(title)
	var panel := ArcadeUI.panel()
	stats = BoxContainer.new()
	stats.add_theme_constant_override("separation", 16)
	panel.add_child(stats)
	score_label = ArcadeUI.label(LocaleText.text("得分  0"), 18, ArcadeUI.GREEN)
	stats.add_child(ArcadeUI.expand(score_label))
	next_preview = FruitPreview.new()
	stats.add_child(next_preview)
	next_label = ArcadeUI.wrapped("", 15)
	next_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.add_child(next_label)
	side.add_child(panel)
	route = ArcadeUI.wrapped(LocaleText.text("合成路线\n樱桃 → 草莓 → 葡萄 → 橘子\n→ 柿子 → 苹果 → 梨 → 桃子\n→ 蜜瓜 → 甜瓜 → 大西瓜"), 14)
	side.add_child(route)
	best_label = ArcadeUI.label(LocaleText.text("历史最高 %d") % profile.value("watermelon", "best_score"), 13)
	side.add_child(best_label)
	danger_label = ArcadeUI.wrapped(LocaleText.text("安全 · 松手投放"), 13, ArcadeUI.GREEN)
	side.add_child(danger_label)
	sound = AudioStreamPlayer.new()
	sound.stream = preload("res://assets/memory/match.wav")
	sound.volume_db = -18
	add_child(sound)
	content.add_child(side)
	message = ArcadeUI.wrapped(LocaleText.text("按住瞄准，松手投放"), 13)
	page.add_child(message)
	board.score_changed.connect(func(value: int): score_label.text = LocaleText.text("得分  %d") % value)
	board.preview_changed.connect(func(_current: int, next: int):
		next_preview.level = next
		next_label.text = LocaleText.text("下一颗 · ") + LocaleText.text(FruitArt.NAMES[next])
	)
	next_preview.level = board.next
	next_label.text = LocaleText.text("下一颗 · ") + LocaleText.text(FruitArt.NAMES[board.next])
	board.game_finished.connect(_finish_round)
	board.danger_changed.connect(func(ratio: float):
		danger_label.text = LocaleText.text("危险！%.1f 秒后满溢") % ((1 - ratio) * 1.6) if ratio > 0 else LocaleText.text("安全 · 松手投放")
		danger_label.add_theme_color_override("font_color", Color("c95543") if ratio > 0 else ArcadeUI.GREEN)
	)
	board.merged.connect(func(level: int, chain: int):
		message.text = LocaleText.text("%s 诞生！+%d 分%s") % [LocaleText.text(FruitArt.NAMES[level]), (level + 1) * (level + 1), LocaleText.text(" · %d 连锁") % chain if chain > 1 else ""]
		sound.pitch_scale = 0.8 + level * 0.06
		sound.play()
	)
	board.watermelon_created.connect(func():
		message.text = LocaleText.text("大西瓜诞生啦！你可以继续合成，挑战更高分。")
		message.add_theme_color_override("font_color", ArcadeUI.GREEN)
	)
	content.add_child(stage)
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	if not is_instance_valid(content):
		return
	var compact := size.y >= size.x or size.x < 900
	content.vertical = compact
	stats.vertical = not compact
	side.custom_minimum_size.x = 0 if compact else 260
	title.visible = false
	var spare_height := size.y - 205 - (size.x - 16) * FruitBoard.HEIGHT / FruitBoard.WIDTH
	route.visible = not compact or spare_height > 110
	var route_parent: Node = content.get_parent() if compact else side
	if route.get_parent() != route_parent:
		route.reparent(route_parent)
	if compact:
		route_parent.move_child(route, route_parent.get_child_count() - 2)
		route.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		route.text = LocaleText.text("合成路线\n樱桃 · 草莓 · 葡萄 · 橘子 · 柿子 · 苹果\n梨 · 桃子 · 蜜瓜 · 甜瓜 · 大西瓜")
	else:
		route.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	best_label.visible = not compact
	stage.custom_minimum_size.x = 0 if compact else 320
	stage.max_display_height = maxf(230, size.y - 205) if compact else maxf(230, size.y - 105)
	content.move_child(stage, 1 if compact else 0)
	stage._layout()

func restart() -> void:
	board.reset()
	message.text = LocaleText.text("按住瞄准，松手投放")
	message.add_theme_color_override("font_color", ArcadeUI.MUTED)

func pause_game() -> void:
	board.active_touch = -1
	board.pointer_down = false
	var menu := GameMenu.open(self, LocaleText.text("合成大西瓜"), LocaleText.text("历史最高 %d 分\n") % profile.value("watermelon", "best_score") + LocaleText.text("按住拖动，松手投放。空心圆表示当前水果的预计落点，实际会受滚动和碰撞影响。\n相同水果碰撞后升级，连续合成会显示连锁。新水果有落下宽限时间；越过虚线持续 1.6 秒才会结束，及时合成可以解除危险。\n大西瓜诞生后仍可继续挑战高分。"), restart, back_requested.emit)

	menu.organize(str(menu.content.get_child(1).text))

func _finish_round(value: int) -> void:
	profile.record("watermelon", value, false)
	best_label.text = LocaleText.text("历史最高 %d") % profile.value("watermelon", "best_score")
	# Show after physics callbacks finish so pause does not interrupt a collision.
	_show_result.call_deferred(value)

func _show_result(value: int) -> void:
	if not is_inside_tree() or not board.ended:
		return
	GameMenu.result(self, LocaleText.text("果篮装满啦"), LocaleText.text("本局得分 %d\n历史最高 %d\n保持果篮平整，为大水果留出空间。") % [value, profile.value("watermelon", "best_score")], restart, back_requested.emit)

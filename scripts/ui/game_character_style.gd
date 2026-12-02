extends RefCounted

const Picker = preload("res://scripts/ui/monster_picker.gd")

static func settings_path() -> String:
	# Follow the progress namespace so tests and previews never write player skins.
	return ArcadeProgress.storage_path.get_basename() + "_characters.cfg"

static func read_choice(section: String, key: String, fallback: int) -> int:
	var config := ConfigFile.new()
	if config.load(settings_path()) != OK: return fallback
	var value: Variant = config.get_value(section, key, fallback)
	return value if value is int and value >= -1 and value < MonsterCatalog.NAMES.size() else fallback

static func save_choice(game: ArcadeGame, section: String, key: String, value: int) -> void:
	var config := ConfigFile.new()
	config.load(settings_path())
	config.set_value(section, key, value)
	if config.save(settings_path()) != OK:
		game.status_label.text = LocaleText.text("外观已切换，但未能保存偏好")

static func install(game: ArcadeGame, key: String, label: String, fallback: int, apply: Callable, classic_name: String) -> void:
	var section := game.game_id
	var selected := [read_choice(section, key, fallback)]
	apply.call(selected[0])
	game.add_menu_action(label, func():
		Picker.choose(game, label, selected[0], func(id: int):
			selected[0] = id
			apply.call(id)
			game.board.cancel_gesture()
			game.board.queue_redraw()
			save_choice(game, section, key, id)
		, classic_name)
	)

static func install_theme(game: ArcadeGame, apply: Callable) -> void:
	var section := game.game_id
	apply.call(read_choice(section, "theme", 1) != -1)
	game.add_menu_action(LocaleText.text("角色主题"), func():
		var menu := GameMenu.open(game, LocaleText.text("角色主题"), LocaleText.text("更换外观不重开对局，玩法与操作保持不变。"), Callable(), Callable())
		var col := menu.get_child(1).get_child(0).get_child(0).get_child(0)
		for index in range(col.get_child_count() - 1, 2, -1): col.get_child(index).free()
		for enabled in [true, false]:
			col.add_child(ArcadeUI.button(LocaleText.text("森林伙伴") if enabled else LocaleText.text("经典图案"), func():
				apply.call(enabled)
				game.board.cancel_gesture()
				game.board.queue_redraw()
				save_choice(game, section, "theme", 1 if enabled else -1)
				menu.close()
			))
	)

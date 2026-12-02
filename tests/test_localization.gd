class_name TestLocalization
extends GdUnitTestSuite

const LANGUAGE_PATH := "user://test_localization_language.cfg"
var language: Node
var original_path := ""
var original_locale := ""

func before_test() -> void:
	language = get_tree().root.get_node("Language")
	original_path = language.storage_path
	original_locale = language.locale
	language.storage_path = LANGUAGE_PATH
	DirAccess.remove_absolute(LANGUAGE_PATH)
	language.set_locale("zh", false)

func after_test() -> void:
	DirAccess.remove_absolute(LANGUAGE_PATH)
	language.storage_path = original_path
	language.set_locale(original_locale, false)

func test_chinese_default_and_english_templates() -> void:
	language.load_preference()
	assert_str(language.locale).is_equal("zh")
	assert_str(LocaleText.text("开始")).is_equal("开始")
	language.set_locale("en", false)
	assert_str(LocaleText.text("开始")).is_equal("Start")
	assert_str(LocaleText.text("我的收藏 · %d") % 3).is_equal("Favorites · 3")
	assert_str(LocaleText.text(MonsterCatalog.NAMES[0])).is_not_equal(MonsterCatalog.NAMES[0])
	language.set_locale("zh", false)
	assert_str(LocaleText.text("开始")).is_equal("开始")

func test_settings_selection_persists_and_updates_current_screen() -> void:
	var settings := AppSettings.new()
	add_child(settings)
	await get_tree().process_frame
	var english := settings.find_child("Language_en", true, false) as Button
	english.pressed.emit()
	await get_tree().process_frame
	assert_str(language.locale).is_equal("en")
	assert_bool((settings.find_child("Language_en", true, false) as Button).button_pressed).is_true()
	assert_str(settings.check_button.text).is_equal("Check for updates")
	language.set_locale("zh", false)
	language.load_preference()
	assert_str(language.locale).is_equal("en")
	(settings.find_child("Language_zh", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	assert_str(settings.check_button.text).is_equal("检查更新")
	settings.queue_free()
	await get_tree().process_frame

func test_locale_preference_preserves_saved_game_records() -> void:
	var original_progress_path := ArcadeProgress.storage_path
	ArcadeProgress.storage_path = "user://test_localization_progress.cfg"
	var profile := ArcadeProgress.new()
	profile.record("memory", 420, true)
	var before := FileAccess.get_file_as_bytes(ArcadeProgress.storage_path)
	language.set_locale("en")
	language.load_preference()
	assert_array(Array(FileAccess.get_file_as_bytes(ArcadeProgress.storage_path))).is_equal(Array(before))
	assert_int(ArcadeProgress.new().value("memory", "best_score")).is_equal(420)
	DirAccess.remove_absolute(ArcadeProgress.storage_path)
	ArcadeProgress.storage_path = original_progress_path

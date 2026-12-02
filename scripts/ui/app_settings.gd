class_name AppSettings
extends Control

signal back_requested
var version_label: Label
var available_label: Label
var status_label: Label
var progress_bar: ProgressBar
var progress_label: Label
var check_button: Button
var update_button: Button
var poll_clock := 0.0
@onready var language: Node = get_node("/root/Language")

func _ready() -> void:
	language.changed.connect(_language_changed)
	_build()

func _language_changed(_locale: String) -> void:
	ArcadeUI.clear(self)
	_build()

func _build() -> void:
	var page := ArcadeUI.play_page(self)
	var bar := ArcadeUI.play_heading(page, LocaleText.text("设置"), back_requested.emit)
	bar.get_child(2).hide()
	page.add_child(ArcadeUI.label(LocaleText.text("语言"), 24, ArcadeUI.GREEN))
	page.add_child(ArcadeUI.wrapped(LocaleText.text("选择语言后立即生效，并保存在此设备上。"), 16))
	var languages := ArcadeUI.row(8)
	var group := ButtonGroup.new()
	for code in ["zh", "en"]:
		var language_button := ArcadeUI.button("中文" if code == "zh" else "English", language.set_locale.bind(code))
		language_button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		language_button.name = "Language_" + code
		language_button.toggle_mode = true
		language_button.button_group = group
		language_button.button_pressed = language.locale == code
		language_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		language_button.add_theme_stylebox_override("pressed", ArcadeUI.style(Color("d6e7dd"), 12, ArcadeUI.GREEN))
		languages.add_child(language_button)
	page.add_child(languages)
	var heading := ArcadeUI.label(LocaleText.text("应用更新"), 24, ArcadeUI.GREEN)
	page.add_child(heading)
	page.add_child(ArcadeUI.wrapped(LocaleText.text("获取最新游戏、素材和操作体验。"), 16))
	version_label = ArcadeUI.wrapped(LocaleText.text("当前版本：本地开发版"), 16)
	page.add_child(version_label)
	available_label = ArcadeUI.wrapped("", 15, ArcadeUI.GREEN)
	available_label.hide()
	page.add_child(available_label)
	status_label = ArcadeUI.wrapped("", 16)
	status_label.custom_minimum_size.y = 44
	page.add_child(status_label)
	progress_bar = ProgressBar.new()
	progress_bar.custom_minimum_size.y = 12
	progress_bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = ArcadeUI.GREEN
	fill.set_corner_radius_all(6)
	progress_bar.add_theme_stylebox_override("fill", fill)
	var track := StyleBoxFlat.new()
	track.bg_color = Color("e3e9e2")
	track.set_corner_radius_all(6)
	progress_bar.add_theme_stylebox_override("background", track)
	page.add_child(progress_bar)
	progress_label = ArcadeUI.wrapped("", 14)
	page.add_child(progress_label)
	progress_bar.hide()
	progress_label.hide()
	check_button = ArcadeUI.button(LocaleText.text("检查更新"), func():
		JavaScriptBridge.eval("window.YiyiUpdate.check()")
		refresh()
	, true)
	page.add_child(check_button)
	update_button = ArcadeUI.button(LocaleText.text("更新并重启"), func():
		JavaScriptBridge.eval("window.YiyiUpdate.apply()")
		refresh()
	, true)
	page.add_child(update_button)
	page.add_child(ArcadeUI.wrapped(LocaleText.text("更新会重新打开游廊，保留此设备上的进度和收藏。下载期间可以继续使用当前版本。"), 14))
	page.add_child(ArcadeUI.button(LocaleText.text("返回游戏列表"), back_requested.emit))
	refresh()

func _process(delta: float) -> void:
	poll_clock += delta
	if poll_clock >= 0.5:
		poll_clock = 0
		refresh()

func refresh() -> void:
	update_button.hide()
	check_button.disabled = true
	if not OS.has_feature("web"):
		status_label.text = LocaleText.text("当前为本地应用。网页和主屏幕安装版可在这里检查更新。")
		return
	var state: Variant = JSON.parse_string(str(JavaScriptBridge.eval("window.YiyiUpdate ? window.YiyiUpdate.state() : '{}'")))
	if not state is Dictionary: return
	apply_state(state)

func apply_state(state: Dictionary) -> void:
	version_label.text = LocaleText.text("当前版本：%s\n北京时间 · 发布时间") % str(state.get("currentVersion", LocaleText.text("未知")))
	var available := str(state.get("availableVersion", ""))
	available_label.visible = not available.is_empty()
	available_label.text = LocaleText.text("可更新版本：%s") % available
	var status := str(state.get("status", "idle"))
	status_label.text = str(state.get("message", LocaleText.text("更新功能正在准备，请稍后再试。")))
	check_button.disabled = status in ["checking", "downloading", "applying", "unsupported"]
	check_button.text = LocaleText.text("正在检查…") if status == "checking" else LocaleText.text("检查更新")
	update_button.visible = status in ["ready", "applying"]
	update_button.disabled = status == "applying"
	var total := float(state.get("totalBytes", 0))
	var loaded := float(state.get("bytesLoaded", 0))
	progress_bar.visible = total > 0 and status in ["downloading", "ready", "applying", "error"]
	progress_label.visible = progress_bar.visible
	progress_bar.value = float(state.get("progress", 0))
	progress_label.text = "%d%% · %.1f / %.1f MB" % [int(progress_bar.value), loaded / 1048576.0, total / 1048576.0]

	if progress_label.visible:
		var speed := maxf(0.0, float(state.get("bytesPerSecond", 0)))
		var speed_text := "%.1f MB/s" % (speed / 1048576.0) if speed >= 1048576.0 else "%.0f KB/s" % (speed / 1024.0)
		var phase := str(state.get("phase", "downloading"))
		if status == "downloading" and phase == "downloading":
			progress_label.text += LocaleText.text("\n下载速度：") + speed_text
		var packages := int(state.get("totalPackages", 0))
		var remaining := int(state.get("remainingPackages", 0))
		progress_label.text += LocaleText.text("\n资源包：剩余 %d / 共 %d 个") % [remaining, packages]

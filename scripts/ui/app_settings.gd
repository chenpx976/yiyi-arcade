class_name AppSettings
extends Control

signal back_requested
var version_label: Label
var available_label: Label
var status_label: Label
var check_button: Button
var update_button: Button
var poll_clock := 0.0

func _ready() -> void:
	var page := ArcadeUI.play_page(self)
	var bar := ArcadeUI.play_heading(page, "设置", back_requested.emit)
	bar.get_child(2).hide()
	var heading := ArcadeUI.label("应用更新", 24, ArcadeUI.GREEN)
	page.add_child(heading)
	page.add_child(ArcadeUI.wrapped("获取最新游戏、素材和操作体验。", 16))
	version_label = ArcadeUI.wrapped("当前版本：本地开发版", 16)
	page.add_child(version_label)
	available_label = ArcadeUI.wrapped("", 15, ArcadeUI.GREEN)
	available_label.hide()
	page.add_child(available_label)
	status_label = ArcadeUI.wrapped("", 16)
	status_label.custom_minimum_size.y = 72
	page.add_child(status_label)
	check_button = ArcadeUI.button("检查更新", func():
		JavaScriptBridge.eval("window.YiyiUpdate.check()")
		refresh()
	, true)
	page.add_child(check_button)
	update_button = ArcadeUI.button("更新并重启", func():
		JavaScriptBridge.eval("window.YiyiUpdate.apply()")
		refresh()
	, true)
	page.add_child(update_button)
	page.add_child(ArcadeUI.wrapped("更新会重新打开游廊，保留此设备上的进度和收藏。下载期间可以继续使用当前版本。", 14))
	page.add_child(ArcadeUI.button("返回游戏列表", back_requested.emit))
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
		status_label.text = "当前为本地应用。网页和主屏幕安装版可在这里检查更新。"
		return
	var state: Variant = JSON.parse_string(str(JavaScriptBridge.eval("window.YiyiUpdate ? window.YiyiUpdate.state() : '{}'")))
	if not state is Dictionary: return
	version_label.text = "当前版本：%s\n北京时间 · 发布时间" % str(state.get("currentVersion", "未知"))
	var available := str(state.get("availableVersion", ""))
	available_label.visible = not available.is_empty()
	available_label.text = "可更新版本：%s" % available
	var status := str(state.get("status", "idle"))
	status_label.text = str(state.get("message", "更新功能正在准备，请稍后再试。"))
	check_button.disabled = status in ["checking", "downloading", "applying", "unsupported"]
	check_button.text = "正在检查…" if status == "checking" else "检查更新"
	update_button.visible = status in ["ready", "applying"]
	update_button.disabled = status == "applying"

extends Control

signal back_requested
signal ready_requested

var game_id := ""
var details: Dictionary
var progress_bar: ProgressBar
var status: Label
var transfer: Label
var retry: Button
var finished := false
var elapsed := 0.0

func _ready() -> void:
	name = "GameDownload"
	process_mode = Node.PROCESS_MODE_ALWAYS
	var margin := ArcadeUI.margin(20)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(margin)
	var page := ArcadeUI.column(16)
	margin.add_child(page)
	var header := ArcadeUI.row(12)
	header.add_child(ArcadeUI.navigation_button("back", LocaleText.text("返回游戏列表"), func(): back_requested.emit()))
	header.add_child(ArcadeUI.label(LocaleText.text(details.title), 20))
	page.add_child(header)
	var scroll := preload("res://scripts/ui/menu_scroll.gd").new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var body := ArcadeUI.column(16)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	var art := GameCover.new()
	art.game_id = game_id
	art.custom_minimum_size.y = 160
	body.add_child(art)
	status = ArcadeUI.wrapped(LocaleText.text("正在准备这款游戏…"), 20)
	body.add_child(status)
	progress_bar = ProgressBar.new()
	progress_bar.show_percentage = false
	progress_bar.custom_minimum_size.y = 8
	body.add_child(progress_bar)
	transfer = ArcadeUI.wrapped("", 14)
	body.add_child(transfer)
	body.add_child(ArcadeUI.wrapped(LocaleText.text("下载会在后台继续，也可以返回先玩其他游戏。"), 14))
	retry = ArcadeUI.button(LocaleText.text("重试下载"), func(): get_node("/root/WebPacks").request(game_id))
	body.add_child(retry)
	body.add_child(ArcadeUI.spacer())
	get_node("/root/WebPacks").request(game_id)
	_refresh()

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= 0.2:
		elapsed = 0.0
		_refresh()

func _refresh() -> void:
	if finished or is_queued_for_deletion(): return
	var packs := get_node("/root/WebPacks")
	if packs.available(game_id):
		finished = true
		ready_requested.emit()
		return
	var state: Dictionary = packs.progress(game_id)
	progress_bar.max_value = maxf(1, state.get("totalBytes", 1))
	progress_bar.value = state.get("bytesLoaded", 0)
	var failed: bool = state.get("phase") == "error"
	retry.visible = failed
	status.text = LocaleText.text("下载暂时中断，请重试。") if failed else LocaleText.text("正在准备这款游戏…")
	transfer.text = LocaleText.text("%.1f / %.1f MB · %.0f KB/s · 剩余 %d 个资源包") % [float(state.get("bytesLoaded", 0)) / 1048576.0, float(state.get("totalBytes", 0)) / 1048576.0, float(state.get("bytesPerSecond", 0)) / 1024.0, int(state.get("remainingPackages", 0))]

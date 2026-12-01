extends SceneTree

func _init() -> void:
	call_deferred("run")

func settle() -> void:
	for _i in range(12): await process_frame

func run() -> void:
	var viewport := SubViewport.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.size = Vector2i(320, 568)
	root.add_child(viewport)
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	app.store.file_path = "user://capture_settings_library.cfg"
	viewport.add_child(app)
	for dimensions in [Vector2i(320, 568), Vector2i(440, 780), Vector2i(440, 956), Vector2i(834, 1194)]:
		viewport.size = dimensions
		await settle()
		app.show_home()
		await settle()
		var button := app.screen.find_child("OpenSettings", true, false) as Button
		assert(button.size.x >= 44 and button.size.y >= 44)
		for pressed in [true, false]:
			var event := InputEventScreenTouch.new()
			event.position = button.get_global_rect().get_center()
			event.pressed = pressed
			viewport.push_input(event, true)
		await settle()
		assert(app.screen is AppSettings)
		var settings: AppSettings = app.screen
		assert(settings.check_button.get_global_rect().end.x <= dimensions.x)
		assert(settings.check_button.size.y >= 44)
		# Preview Web metadata at its longest width without invoking a browser bridge.
		settings.set_process(false)
		settings.apply_state({"currentVersion": "2026-12-01 23:59:59", "status": "downloading",
			"message": "正在下载更新，可以继续游玩。", "bytesLoaded": 49283072,
			"totalBytes": 117440512, "progress": 41, "phase": "downloading",
			"bytesPerSecond": 1572864, "totalPackages": 66, "remainingPackages": 39})
		await settle()
		await RenderingServer.frame_post_draw
		viewport.get_texture().get_image().save_png("/tmp/yiyi-settings-%dx%d.png" % [dimensions.x, dimensions.y])
		settings.apply_state({"currentVersion": "2026-12-01 23:59:59", "availableVersion": "2026-12-02 00:00:00",
			"status": "ready", "message": "新版已下载完成，点击“更新并重启”即可使用。",
			"bytesLoaded": 117440512, "totalBytes": 117440512, "progress": 100, "totalPackages": 66, "remainingPackages": 0})
		await settle()
		assert(settings.update_button.visible and not settings.update_button.disabled)
		assert(settings.update_button.get_global_rect().end.x <= dimensions.x)
		assert(settings.update_button.get_global_rect().end.y <= dimensions.y)
		await RenderingServer.frame_post_draw
		viewport.get_texture().get_image().save_png("/tmp/yiyi-settings-ready-%dx%d.png" % [dimensions.x, dimensions.y])
		settings.back_requested.emit()
		await settle()
		assert(app.screen is ScrollContainer)
	print("SETTINGS RENDER/INPUT: PASS")
	quit()

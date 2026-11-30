extends SceneTree

func _init() -> void:
	call_deferred("start")

func start() -> void:
	root.title = "一一游廊 · 新布局预览"
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		root.title += " · " + args[1]
	app.open_game(args[0] if not args.is_empty() else "jigsaw")

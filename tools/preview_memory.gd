extends SceneTree

func _init() -> void:
	call_deferred("start")

func start() -> void:
	var app: Control = preload("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	app.open_game("memory")

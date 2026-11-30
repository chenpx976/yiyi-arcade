extends SceneTree
# Isolated interactive review: number keys select representative levels / sizes.
# No solution display, synthetic clicks, or changes to the player's save files.
var app: Control

class ReviewKeys extends Node:
	var receiver: Callable
	func _input(event: InputEvent) -> void:
		receiver.call(event)

func _initialize() -> void:
	call_deferred("start")

func start() -> void:
	ArcadeProgress.storage_path = "user://memory_manual_review.cfg"
	var store := MemoryCampaignStore.new()
	for id in range(1, 101): store.record(id, 1, 50, 180, 100)
	store.clear_round()
	app = preload("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	var keys := ReviewKeys.new()
	keys.receiver = handle_review_key
	keys.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(keys)
	app.open_game("memory")
	app.screen.muted = true
	select_level(1)
	resize_phone(0)

func handle_review_key(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1: select_level(1)
			KEY_2: select_level(43)
			KEY_3: select_level(63)
			KEY_4: select_level(71)
			KEY_5: select_level(81)
			KEY_6: select_level(91)
			KEY_7: select_level(96)
			KEY_8: resize_phone(1)
			KEY_9: resize_phone(2)
			KEY_0: resize_phone(0)

func select_level(id: int) -> void:
	paused = false
	app.screen.start_level(id)
	root.title = "记忆配对 · 隔离试玩 · 第 %d 关" % id
	print("REVIEW level=", id, " cards=", app.screen.deck.size())
	for index in range(app.screen.cards.size()):
		app.screen.cards[index].pressed.connect(func():
			if index in app.screen.opened:
				print("REVEALED index=", index, " role=", MemoryCard.NAMES[app.screen.deck[index]], " moves=", app.screen.moves)
		)

func resize_phone(preset: int) -> void:
	var dimensions: Vector2i = [Vector2i(390, 844), Vector2i(320, 568), Vector2i(844, 390)][preset]
	root.size = dimensions
	await process_frame
	await process_frame
	var area: Rect2i = [Rect2i(0, 47, 390, 763), Rect2i(0, 20, 320, 548), Rect2i(47, 0, 750, 369)][preset]
	app.apply_safe_area(area, dimensions)
	print("REVIEW size=", dimensions, " safe_area=", area)

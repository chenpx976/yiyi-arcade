class_name FruitPreview
extends Control

var level := 0:
	set(value):
		level = clampi(value, 0, FruitArt.NAMES.size() - 1)
		queue_redraw()

func _init() -> void:
	custom_minimum_size = Vector2(36, 40)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	FruitArt.paint(self, size * 0.5 + Vector2(0, 2), 15, level)

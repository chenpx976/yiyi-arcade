extends SceneTree
# Import preparation only: preserve generated artwork, crop transparent export
# padding, and downsample for 3x phone rendering. Originals remain under source/.
func _init() -> void:
	for id in ["woodland", "console", "brass", "ivory"]:
		var image := Image.load_from_file("res://assets/ui/buttons/source/" + id + ".png")
		var rect := image.get_used_rect()
		print(id, " source=", image.get_size(), " alpha=", image.detect_alpha(), " used=", rect)
		# Low-alpha antialiasing specks may sit outside the button. Use a threshold
		# only to find the crop bounds; never change the artwork's pixel alpha.
		var low := image.get_size()
		var high := Vector2i.ZERO
		for y in range(image.get_height()):
			for x in range(image.get_width()):
				if image.get_pixel(x,y).a > 0.35:
					low = low.min(Vector2i(x,y))
					high = high.max(Vector2i(x,y))
		rect = Rect2i(low, high-low+Vector2i.ONE).grow(4).intersection(Rect2i(Vector2i.ZERO,image.get_size()))
		image = image.get_region(rect)
		image.resize(768,192,Image.INTERPOLATE_LANCZOS)
		image.save_png("res://assets/ui/buttons/" + id + ".png")
	quit()

extends SceneTree
# Asset preparation: extract sprites and downsample delivery textures.
# Originals remain in source/ (excluded from imports by .gdignore).
func _init() -> void:
	var root_dir := "res://assets/classics/"
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root_dir + "art-v2.json"))
	for key in manifest.files:
		var source := Image.load_from_file(manifest.files[key].archived_source)
		assert(source != null and not source.is_empty())
		if key in ["classicMascots", "classicProps"]:
			var rows := 2 if key == "classicMascots" else 3
			var width := source.get_width() / 4
			var height := source.get_height() / rows
			for i in range(4 * rows):
				var sprite := source.get_region(Rect2i((i % 4) * width, (i / 4) * height, width, height))
				# Ignore almost-transparent generation residue when measuring padding.
				# Crop only; keep the remaining alpha values and soft fur edges intact.
				sprite = sprite.get_region(content_bounds(sprite))
				var factor := 256.0 / maxf(sprite.get_width(), sprite.get_height())
				sprite.resize(maxi(1, roundi(sprite.get_width() * factor)), maxi(1, roundi(sprite.get_height() * factor)), Image.INTERPOLATE_LANCZOS)
				assert(sprite.save_png(root_dir + "v2/" + ("friend_" if rows == 2 else "prop_") + str(i) + ".png") == OK)
		elif key == "classicTray":
			source = source.get_region(source.get_used_rect())
			source.resize(768, 768, Image.INTERPOLATE_LANCZOS)
			assert(source.save_png(root_dir + "v2/classicTray.png") == OK)
		else:
			var edge := 768 if key.begins_with("cover_") else 1024
			var ratio := float(edge) / source.get_width()
			source.resize(edge, roundi(source.get_height() * ratio), Image.INTERPOLATE_LANCZOS)
			source.convert(Image.FORMAT_RGB8)
			assert(source.save_jpg(root_dir + "v2/" + key + ".jpg", 0.9) == OK)
	print("Prepared classic artwork: 8 friends, 12 props, 3 scenes, wooden tray, 8 covers")
	quit()

func content_bounds(image: Image) -> Rect2i:
	var low := image.get_size()
	var high := Vector2i(-1, -1)
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			if image.get_pixel(x, y).a > 0.3:
				low = low.min(Vector2i(x, y))
				high = high.max(Vector2i(x, y))
	if high.x < 0: return Rect2i(Vector2i.ZERO, image.get_size())
	return Rect2i(low, high - low + Vector2i.ONE).grow(3).intersection(Rect2i(Vector2i.ZERO, image.get_size()))

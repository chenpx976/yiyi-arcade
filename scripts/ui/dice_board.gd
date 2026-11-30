class_name DiceBoard
extends BoardCanvas

signal settled(faces: Array[int])
signal invalid_roll(reason: String)
signal impact(strength: float)

var values: Array[int] = [1]
var scene_view: SubViewport
var physics: DicePhysics
var camera: Camera3D

func _ready() -> void:
	super._ready()
	scene_view = SubViewport.new()
	scene_view.own_world_3d = true
	scene_view.transparent_bg = true
	scene_view.gui_disable_input = true
	scene_view.msaa_3d = Viewport.MSAA_4X
	scene_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(scene_view)
	physics = DicePhysics.new()
	scene_view.add_child(physics)
	physics.settled.connect(func(faces: Array[int]): settled.emit(faces))
	physics.invalid_roll.connect(func(reason: String): invalid_roll.emit(reason))
	physics.impact.connect(func(strength: float): impact.emit(strength))
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 8.2
	camera.position = Vector3(0, 14, 7)
	camera.current = true
	physics.add_child(camera)
	camera.look_at(Vector3(0, 0.2, 0))
	var environment := WorldEnvironment.new()
	var settings := Environment.new()
	settings.background_mode = Environment.BG_COLOR
	settings.background_color = Color.TRANSPARENT
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color("f4f5ff")
	settings.ambient_light_energy = 0.48
	var sky := Sky.new()
	var sky_material := PanoramaSkyMaterial.new()
	sky_material.panorama = _studio_reflections()
	sky.sky_material = sky_material
	settings.sky = sky
	settings.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.environment = settings
	physics.add_child(environment)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-55, -25, 0)
	key.light_energy = 0.85
	key.light_color = Color("fff6e9")
	key.directional_shadow_max_distance = 30.0
	key.shadow_enabled = true
	key.light_angular_distance = 8.0
	key.shadow_blur = 2.5
	key.shadow_bias = 0.1
	key.shadow_normal_bias = 1.5
	physics.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-35, 135, 0)
	fill.light_color = Color("dbe8ff")
	fill.light_energy = 0.40
	physics.add_child(fill)
	var texture := TextureRect.new()
	texture.texture = scene_view.get_texture()
	texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(texture)
	resized.connect(_resize_scene)
	_resize_scene()

static func _studio_reflections() -> ImageTexture:
	# Broad softboxes produce moving highlights on the resin without screen-space effects.
	var image := Image.create(256, 128, false, Image.FORMAT_RGBF)
	for y in range(128):
		for x in range(256):
			var uv := Vector2(x / 256.0, y / 128.0)
			var panel := (1 - smoothstep(0.055, 0.075, absf(uv.x - 0.23))) * (1 - smoothstep(0.10, 0.14, absf(uv.y - 0.30)))
			var strip := (1 - smoothstep(0.018, 0.035, absf(uv.x - 0.72))) * (1 - smoothstep(0.16, 0.20, absf(uv.y - 0.40)))
			var base := Color("293b43").srgb_to_linear()
			image.set_pixel(x, y, base + Color(1.8, 1.65, 1.4) * panel + Color(1.0, 1.2, 1.5) * strip)
	return ImageTexture.create_from_image(image)

func _resize_scene() -> void:
	if is_instance_valid(scene_view):
		var resolution_scale := minf(1.5, 1536.0 / maxf(size.x, size.y))
		scene_view.size = Vector2i(size * resolution_scale).max(Vector2i(1, 1))
		var long_ratio := maxf(size.x, size.y) / maxf(1, minf(size.x, size.y))
		var elevation := clampf(6.2 * long_ratio / 9.6, 0.58, 0.97)
		camera.position = Vector3(0, 14, 14 * sqrt(1 - elevation * elevation) / elevation)
		camera.look_at(Vector3(0, 0.2, 0))
		if get_viewport_rect().size.x > get_viewport_rect().size.y:
			camera.rotate_object_local(Vector3.FORWARD, PI * 0.5)
		# Fit the actual tray corners, without stretching the 3D image.
		camera.size = 10
		var extent := Vector2.ZERO
		for x in [-3.1, 3.1]:
			for y in [0.0, 0.6]:
				for z in [-4.8, 4.8]:
					var point := camera.unproject_position(Vector3(x, y, z))
					extent = extent.max((point / Vector2(scene_view.size) - Vector2.ONE * 0.5).abs() * 2)
		camera.size *= maxf(extent.x, extent.y) / 0.95

func reset_dice(count: int) -> void:
	physics.reset(count)

func throw_dice() -> void:
	physics.throw_dice()

static func pips(value: int) -> Array[Vector2]:
	var result: Array[Vector2] = []
	if value % 2 == 1:
		result.append(Vector2.ZERO)
	if value >= 2:
		result.append_array([Vector2(-1, -1), Vector2(1, 1)])
	if value >= 4:
		result.append_array([Vector2(1, -1), Vector2(-1, 1)])
	if value == 6:
		result.append_array([Vector2(-1, 0), Vector2(1, 0)])
	return result


func die_rect(index: int) -> Rect2:
	if not is_instance_valid(camera) or index >= physics.bodies.size():
		return Rect2(size * 0.4, size * 0.2)
	var body := physics.bodies[index]
	var minimum := Vector2(INF, INF)
	var maximum := Vector2(-INF, -INF)
	for x in [-1, 1]:
		for y in [-1, 1]:
			for z in [-1, 1]:
				var corner := body.global_transform * (Vector3(x, y, z) * DicePhysics.EDGE * 0.5)
				var point := camera.unproject_position(corner) / Vector2(scene_view.size) * size
				minimum = minimum.min(point)
				maximum = maximum.max(point)
	return Rect2(minimum, maximum - minimum)

func hit(point: Vector2) -> bool:
	# The tray is a generous target; no need to chase a small moving die.
	return Rect2(Vector2.ZERO, Vector2.ONE).has_point(point)

func _draw() -> void:
	draw_style_box(ArcadeUI.style(Color("1b302a"), 26), Rect2(Vector2.ZERO, size))

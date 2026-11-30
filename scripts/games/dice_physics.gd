class_name DicePhysics
extends Node3D

signal settled(faces: Array[int])
signal invalid_roll(reason: String)
signal impact(strength: float)

const EDGE := 1.30
static var felt_texture: ImageTexture
static var wood_texture: ImageTexture
var bodies: Array[RigidBody3D] = []
var rng := RandomNumberGenerator.new()
var rolling := false
var age := 0.0
var still_time := 0.0
var impact_wait := 0.0
var floor_hits := 0
var wall_hits := 0
var dice_hits := 0

func _ready() -> void:
	rng.randomize()
	_make_static("Felt", Vector3(0, -0.15, 0), Vector3(6, 0.3, 9.4), Color("24493f"), 0.85, 0.12)
	_make_static("LeftRim", Vector3(-2.9, 0.3, 0), Vector3(0.4, 0.6, 9.6), Color("553b2c"), 0.6, 0.22)
	_make_static("RightRim", Vector3(2.9, 0.3, 0), Vector3(0.4, 0.6, 9.6), Color("553b2c"), 0.6, 0.22)
	_make_static("BackRim", Vector3(0, 0.3, -4.6), Vector3(5.4, 0.6, 0.4), Color("634634"), 0.6, 0.22)
	_make_static("FrontRim", Vector3(0, 0.3, 4.6), Vector3(5.4, 0.6, 0.4), Color("634634"), 0.6, 0.22)
	# Fine brass inlay follows the rim, away from the rolling surface.
	for x in [-2.9, 2.9]:
		_decoration(Vector3(x, 0.608, 0), Vector3(0.025, 0.015, 9.25), Color("ad8960"))
	for z in [-4.6, 4.6]:
		_decoration(Vector3(0, 0.608, z), Vector3(5.8, 0.015, 0.025), Color("ad8960"))

func _decoration(pos: Vector3, dimensions: Vector3, color: Color) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = dimensions
	mesh.mesh = box
	mesh.position = pos
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.5
	material.roughness = 0.38
	mesh.material_override = material
	add_child(mesh)

static func surface_texture(wood: bool) -> ImageTexture:
	if wood and wood_texture != null: return wood_texture
	if not wood and felt_texture != null: return felt_texture
	var image := Image.create(256, 256, false, Image.FORMAT_RGB8)
	var random := RandomNumberGenerator.new()
	random.seed = 741
	for y in range(256):
		for x in range(256):
			var grain := sin(y * 0.21 + sin(x * 0.014) * 2.0) * 0.10 if wood else sin(x * PI) * 0.025
			var shade := 0.90 + grain + random.randf_range(-0.075, 0.075)
			image.set_pixel(x, y, Color(shade, shade, shade))
	var result := ImageTexture.create_from_image(image)
	if wood: wood_texture = result
	else: felt_texture = result
	return result

func _make_static(label: String, pos: Vector3, dimensions: Vector3, color: Color, friction: float, bounce: float) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = pos
	var material := PhysicsMaterial.new()
	material.friction = friction
	material.bounce = bounce
	body.physics_material_override = material
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = dimensions
	shape.shape = box
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	if label == "Felt":
		var box_mesh := BoxMesh.new()
		box_mesh.size = dimensions
		mesh.mesh = box_mesh
	else:
		mesh.mesh = DiceModel.rounded_cube(dimensions, 0.075)
	var surface := StandardMaterial3D.new()
	surface.albedo_color = color
	surface.roughness = 0.98 if label == "Felt" else 0.38
	surface.albedo_texture = surface_texture(label != "Felt")
	surface.uv1_scale = Vector3(3, 4, 1) if label == "Felt" else Vector3(1, 2, 1)
	mesh.material_override = surface
	body.add_child(mesh)
	add_child(body)

func reset(count: int) -> void:
	rolling = false
	age = 0
	still_time = 0
	for body in bodies:
		body.freeze = true
		body.set_deferred("collision_layer", 0)
		body.set_deferred("collision_mask", 0)
		body.hide()
		body.queue_free()
	bodies.clear()
	var points: PackedVector3Array = DiceModel.rounded_cube().surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for i in range(points.size()):
		points[i] *= EDGE
	var hull := ConvexPolygonShape3D.new()
	hull.points = points
	for i in range(count):
		var body := RigidBody3D.new()
		body.name = "Die%d" % (i + 1)
		body.mass = 0.2
		body.freeze = true
		body.continuous_cd = true
		body.contact_monitor = true
		body.max_contacts_reported = 12
		body.linear_damp = 0.15
		body.angular_damp = 0.35
		var material := PhysicsMaterial.new()
		material.friction = 0.7
		material.bounce = 0.28
		body.physics_material_override = material
		var collision := CollisionShape3D.new()
		collision.shape = hull
		body.add_child(collision)
		var model := DiceModel.new()
		model.scale = Vector3.ONE * EDGE
		body.add_child(model)
		body.position = Vector3((i - (count - 1) * 0.5) * 1.55, EDGE * 0.5 + 0.005, 0)
		body.quaternion = Quaternion(Vector3.BACK, Vector3.UP)
		add_child(body)
		body.body_entered.connect(_contact.bind(body))
		bodies.append(body)

func throw_dice() -> void:
	if rolling:
		return
	rolling = true
	age = 0
	still_time = 0
	floor_hits = 0
	wall_hits = 0
	dice_hits = 0
	for i in range(bodies.size()):
		var body := bodies[i]
		body.freeze = true
		body.position = Vector3((i - (bodies.size() - 1) * 0.5) * 1.55, 1.25 + i * 0.12, -2.2)
		body.quaternion = Quaternion(rng.randfn(), rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		body.linear_velocity = Vector3.ZERO
		body.angular_velocity = Vector3.ZERO
		body.freeze = false
		body.sleeping = false
		var velocity := Vector3(rng.randf_range(-1.8, 1.8), rng.randf_range(0.3, 1.2), rng.randf_range(3.8, 5.0))
		body.apply_central_impulse(velocity * body.mass)
		body.apply_torque_impulse(Vector3(rng.randf_range(-0.22, 0.22), rng.randf_range(-0.22, 0.22), rng.randf_range(-0.22, 0.22)))

static func upward_face(basis: Basis) -> int:
	var best := -1.0
	var face := 0
	for i in range(6):
		var alignment: float = (basis.orthonormalized() * DiceModel.NORMALS[i]).dot(Vector3.UP)
		if alignment > best:
			best = alignment
			face = i + 1
	return face if best >= 0.97 else 0

func _physics_process(delta: float) -> void:
	impact_wait = maxf(0, impact_wait - delta)
	if not rolling:
		return
	age += delta
	var stable := true
	var faces: Array[int] = []
	for body in bodies:
		if body.position.y < -1 or absf(body.position.x) > 3.5 or absf(body.position.z) > 5.2:
			_end_invalid("骰子飞出了骰盘，请重新投掷。")
			return
		if body.linear_velocity.length() > 0.045 or body.angular_velocity.length() > 0.08 or body.get_contact_count() == 0:
			stable = false
		faces.append(upward_face(body.basis))
	still_time = still_time + delta if stable and age > 0.5 else 0.0
	if still_time >= 0.7:
		if 0 in faces:
			_end_invalid("骰子斜卡着，点数不明确，请重新投掷。")
		else:
			rolling = false
			settled.emit(faces)
	elif age >= 20:
		_end_invalid("骰子尚未稳定，这次不计点数，请重新投掷。")

func _end_invalid(reason: String) -> void:
	rolling = false
	invalid_roll.emit(reason)

func _contact(other: Node, source: RigidBody3D) -> void:
	if not rolling:
		return
	if other is RigidBody3D:
		dice_hits += 1
	elif other.name == "Felt":
		floor_hits += 1
	else:
		wall_hits += 1
	var speed := source.linear_velocity.length() + source.angular_velocity.length() * 0.12
	if impact_wait <= 0 and speed > 0.3:
		impact_wait = 0.065
		impact.emit(clampf(speed / 5.0, 0.08, 1.0))

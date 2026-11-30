class_name DiceModel
extends Node3D

# Opposite faces add to seven. Local +Z is the front face.
const NORMALS := [Vector3.FORWARD * -1, Vector3.UP, Vector3.RIGHT, Vector3.LEFT, Vector3.DOWN, Vector3.FORWARD]
const FACE_U := [Vector3.RIGHT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK, Vector3.RIGHT, Vector3.LEFT]

static var body_mesh: ArrayMesh
var contact_shadow: MeshInstance3D
var shadow_material: ShaderMaterial

func _ready() -> void:
	if body_mesh == null: body_mesh = crafted_cube()
	var shell := MeshInstance3D.new()
	shell.name = "DiceShell"
	shell.mesh = body_mesh
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var porcelain := StandardMaterial3D.new()
	porcelain.vertex_color_use_as_albedo = true
	porcelain.roughness = 0.38
	porcelain.metallic_specular = 0.30
	porcelain.clearcoat_enabled = true
	porcelain.clearcoat = 0.18
	porcelain.clearcoat_roughness = 0.22
	shell.material_override = porcelain
	add_child(shell)
	contact_shadow = MeshInstance3D.new()
	contact_shadow.top_level = true
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 2.0
	contact_shadow.mesh = plane
	contact_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow_material = ShaderMaterial.new()
	shadow_material.shader = preload("res://assets/shaders/dice_contact_shadow.gdshader")
	contact_shadow.material_override = shadow_material
	add_child(contact_shadow)

func _process(_delta: float) -> void:
	if not is_instance_valid(contact_shadow): return
	var center := global_position
	var height := maxf(0, center.y - DicePhysics.EDGE * 0.5)
	contact_shadow.global_position = Vector3(center.x + 0.10, 0.018, center.z + 0.12)
	contact_shadow.scale = Vector3.ONE * (0.90 + height * 0.20)
	shadow_material.set_shader_parameter("strength", 0.48 / (1.0 + height * 1.8))

static func crafted_cube() -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	const STEPS := 48
	const RADIUS := 0.075
	for face in range(6):
		var n: Vector3 = NORMALS[face]
		var u: Vector3 = FACE_U[face]
		var v := n.cross(u)
		var offset := vertices.size()
		var ink := Color("26322f")
		for y in range(STEPS + 1):
			for x in range(STEPS + 1):
				var uv := Vector2(float(x) / STEPS - 0.5, float(y) / STEPS - 0.5)
				var point := n * 0.5 + u * uv.x + v * uv.y
				var core := point.clamp(Vector3.ONE * -0.455, Vector3.ONE * 0.455)
				var normal := (point - core).normalized()
				point = core + normal * 0.045
				var color := Color("e8e7e2")
				for pip in DiceBoard.pips(face + 1):
					var delta := uv - pip * 0.235
					var ratio := delta.length() / RADIUS
					if ratio < 1.0:
						var bowl := 1.0 - ratio * ratio
						point -= n * 0.025 * bowl * bowl
						var gradient := delta * (-4.0 * 0.025 * bowl / (RADIUS * RADIUS))
						normal = (n + u * gradient.x + v * gradient.y).normalized()
						color = ink.lerp(color, smoothstep(0.76, 1.0, ratio))
				vertices.append(point)
				normals.append(normal)
				colors.append(color.srgb_to_linear())
		for y in range(STEPS):
			for x in range(STEPS):
				var a := offset + y * (STEPS + 1) + x
				indices.append_array([a, a + STEPS + 1, a + 1, a + 1, a + STEPS + 1, a + STEPS + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

static func rounded_cube(dimensions: Vector3 = Vector3.ONE, bevel: float = 0.08) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	const STEPS := 12
	for face in range(6):
		var n: Vector3 = NORMALS[face]
		var u: Vector3 = FACE_U[face]
		var v := n.cross(u)
		var offset := vertices.size()
		for y in range(STEPS + 1):
			for x in range(STEPS + 1):
				var point := n * 0.5 + u * (float(x) / STEPS - 0.5) + v * (float(y) / STEPS - 0.5)
				point *= dimensions
				var core := point.clamp(-dimensions * 0.5 + Vector3.ONE * bevel, dimensions * 0.5 - Vector3.ONE * bevel)
				var normal := (point - core).normalized()
				vertices.append(core + normal * bevel)
				normals.append(normal)
				uvs.append(Vector2(float(x) / STEPS, float(y) / STEPS))
		for y in range(STEPS):
			for x in range(STEPS):
				var a := offset + y * (STEPS + 1) + x
				indices.append_array([a, a + STEPS + 1, a + 1, a + 1, a + STEPS + 1, a + STEPS + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

class_name DiceModel
extends Node3D

# Opposite faces add to seven. Local +Z is the front face.
const NORMALS := [Vector3.FORWARD * -1, Vector3.UP, Vector3.RIGHT, Vector3.LEFT, Vector3.DOWN, Vector3.FORWARD]
const FACE_U := [Vector3.RIGHT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK, Vector3.RIGHT, Vector3.LEFT]

static var resin_mesh: ArrayMesh
static var pip_instances: MultiMesh
var contact_shadow: MeshInstance3D
var shadow_material: ShaderMaterial
const RESIN_SHADER = preload("res://assets/shaders/dice_resin.gdshader")

func _ready() -> void:
	if resin_mesh == null: resin_mesh = rounded_cube(Vector3.ONE, 0.045)
	var shell := MeshInstance3D.new()
	shell.name = "RubyShell"
	shell.mesh = resin_mesh
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var resin := ShaderMaterial.new()
	resin.shader = RESIN_SHADER
	shell.material_override = resin
	add_child(shell)
	# Keep inlays opaque. Rear pips are seen through the red absorption shader.
	if pip_instances == null:
		pip_instances = MultiMesh.new()
		pip_instances.transform_format = MultiMesh.TRANSFORM_3D
		var pip := SphereMesh.new()
		pip.radius = 0.072
		pip.height = 0.018
		pip.radial_segments = 20
		pip.rings = 8
		pip_instances.mesh = pip
		pip_instances.instance_count = 21
		var index := 0
		for face in range(6):
			var n: Vector3 = NORMALS[face]
			var u: Vector3 = FACE_U[face]
			var v := n.cross(u)
			for point in DiceBoard.pips(face + 1):
				var transform := Transform3D(Basis(Quaternion(Vector3.UP, n)), n * 0.495 + u * point.x * 0.235 + v * point.y * 0.235)
				pip_instances.set_instance_transform(index, transform)
				index += 1
	var inlays := MultiMeshInstance3D.new()
	inlays.name = "OpaqueInlays"
	inlays.multimesh = pip_instances
	inlays.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var enamel := StandardMaterial3D.new()
	enamel.albedo_color = Color("fff8eb")
	enamel.roughness = 0.32
	enamel.metallic_specular = 0.35
	inlays.material_override = enamel
	add_child(inlays)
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

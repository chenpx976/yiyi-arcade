class_name DiceModel
extends Node3D

# Opposite faces add to seven. Local +Z is the front face.
const NORMALS := [Vector3.FORWARD * -1, Vector3.UP, Vector3.RIGHT, Vector3.LEFT, Vector3.DOWN, Vector3.FORWARD]
const FACE_U := [Vector3.RIGHT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK, Vector3.RIGHT, Vector3.LEFT]

static var resin_mesh: ArrayMesh

func _ready() -> void:
	if resin_mesh == null:
		resin_mesh = crafted_cube()
	var resin := StandardMaterial3D.new()
	resin.vertex_color_use_as_albedo = true
	resin.roughness = 0.16
	resin.clearcoat_enabled = true
	resin.clearcoat = 0.9
	resin.clearcoat_roughness = 0.10
	resin.metallic_specular = 0.8
	var shell := MeshInstance3D.new()
	shell.mesh = resin_mesh
	shell.material_override = resin
	add_child(shell)

# White resin inlays have shallow physical recesses; tight bevels catch the light.
static func crafted_cube() -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	const STEPS := 64
	const RADIUS := 0.075
	for face in range(6):
		var n: Vector3 = NORMALS[face]
		var u: Vector3 = FACE_U[face]
		var v := n.cross(u)
		var offset := vertices.size()
		var ink := Color("fff9ed")
		for y in range(STEPS + 1):
			for x in range(STEPS + 1):
				var uv := Vector2(float(x) / STEPS - 0.5, float(y) / STEPS - 0.5)
				var point := n * 0.5 + u * uv.x + v * uv.y
				var core := point.clamp(Vector3.ONE * -0.455, Vector3.ONE * 0.455)
				var normal := (point - core).normalized()
				point = core + normal * 0.045
				var color := Color("a61932").lerp(Color("d94459"), clampf((1 - normal.dot(n)) * 0.9 + (uv.y + 0.5) * 0.12, 0, 0.45))
				for pip in DiceBoard.pips(face + 1):
					var delta := uv - pip * 0.235
					var ratio := delta.length() / RADIUS
					if ratio < 1.0:
						var bowl := 1.0 - ratio * ratio
						point -= n * 0.010 * bowl * bowl
						var gradient := delta * (-4.0 * 0.010 * bowl / (RADIUS * RADIUS))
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

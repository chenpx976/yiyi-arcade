class_name DiceModel
extends Node3D

# Opposite faces add to seven. Local +Z is the front face.
const NORMALS := [Vector3.FORWARD * -1, Vector3.UP, Vector3.RIGHT, Vector3.LEFT, Vector3.DOWN, Vector3.FORWARD]
const FACE_U := [Vector3.RIGHT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK, Vector3.RIGHT, Vector3.LEFT]

func _ready() -> void:
	var ivory := StandardMaterial3D.new()
	ivory.albedo_color = Color("fff3d7")
	ivory.roughness = 0.24
	var shell := MeshInstance3D.new()
	shell.mesh = rounded_cube()
	shell.material_override = ivory
	add_child(shell)
	for face in range(6):
		var normal: Vector3 = NORMALS[face]
		var u: Vector3 = FACE_U[face]
		var v := normal.cross(u)
		var ink := StandardMaterial3D.new()
		ink.albedo_color = Color("b9382e") if face == 0 else Color("15352b")
		ink.roughness = 0.55
		for pip in DiceBoard.pips(face + 1):
			var dot := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.063
			cylinder.bottom_radius = 0.063
			cylinder.height = 0.006
			cylinder.radial_segments = 24
			dot.mesh = cylinder
			dot.material_override = ink
			dot.position = normal * 0.502 + (u * pip.x + v * pip.y) * 0.245
			dot.quaternion = Quaternion(Vector3.UP, normal)
			add_child(dot)

static func rounded_cube() -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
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
				var core := point.clamp(Vector3.ONE * -0.42, Vector3.ONE * 0.42)
				var normal := (point - core).normalized()
				vertices.append(core + normal * 0.08)
				normals.append(normal)
		for y in range(STEPS):
			for x in range(STEPS):
				var a := offset + y * (STEPS + 1) + x
				indices.append_array([a, a + STEPS + 1, a + 1, a + 1, a + STEPS + 1, a + STEPS + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

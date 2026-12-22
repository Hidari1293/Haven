class_name HavenGeometry
extends RefCounted

static var _rounded_meshes: Dictionary = {}
static var _quilt_meshes: Dictionary = {}
static var _rounded_cylinders: Dictionary = {}


static func refine_furniture(root: Node3D) -> void:
	for model: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if model.mesh is CylinderMesh:
			_refine_cylinder(model)
			continue
		if not model.mesh is BoxMesh:
			continue
		var box := model.mesh as BoxMesh
		var size := box.size
		var name_lower := String(model.name).to_lower()
		var padded := "cushion" in name_lower or "padded" in name_lower or "duvet" in name_lower or "backrest" in name_lower or "armrest" in name_lower
		var thickness := size[size.min_axis_index()]
		if thickness < 0.010:
			continue
		var radius := minf(thickness * (0.38 if padded else 0.22), 0.047 if padded else 0.014)
		var key := Vector4(size.x, size.y, size.z, radius)
		var quilt := maxi(box.subdivide_width, box.subdivide_depth) >= 8
		var cache := _quilt_meshes if quilt else _rounded_meshes
		if not cache.has(key):
			cache[key] = _rounded_box(size, radius, 9 if quilt else 0)
		var old_mesh := model.mesh
		if model.material_override == null:
			model.material_override = old_mesh.surface_get_material(0)
		model.mesh = cache[key]


static func _refine_cylinder(model: MeshInstance3D) -> void:
	var cylinder := model.mesh as CylinderMesh
	var narrow := minf(cylinder.top_radius, cylinder.bottom_radius)
	if not cylinder.cap_top or not cylinder.cap_bottom or narrow < 0.011 or cylinder.height < 0.024:
		return
	var segments := clampi(cylinder.radial_segments, 28, 64)
	var key := Vector4(cylinder.bottom_radius, cylinder.top_radius, cylinder.height, float(segments))
	if not _rounded_cylinders.has(key):
		_rounded_cylinders[key] = _rounded_cylinder(cylinder, segments)
	if model.material_override == null:
		model.material_override = cylinder.material
	model.mesh = _rounded_cylinders[key]


static func _rounded_cylinder(mesh: CylinderMesh, segments: int) -> ArrayMesh:
	var bottom := mesh.bottom_radius
	var top := mesh.top_radius
	var half := mesh.height * 0.5
	var edge := minf(0.0065, minf(minf(top, bottom) * 0.18, mesh.height * 0.16))
	var slope := (bottom - top) / mesh.height
	var rings := PackedVector4Array([
		Vector4(0.0, -half, 0.0, -1.0),
		Vector4(bottom - edge, -half, 0.0, -1.0),
		Vector4(bottom - edge * 0.25, -half + edge * 0.26, 0.73, -0.68),
		Vector4(bottom, -half + edge, 1.0, slope),
		Vector4(top, half - edge, 1.0, slope),
		Vector4(top - edge * 0.25, half - edge * 0.26, 0.73, 0.68),
		Vector4(top - edge, half, 0.0, 1.0),
		Vector4(0.0, half, 0.0, 1.0),
	])
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	for ring in rings:
		for index in range(segments + 1):
			var turn := float(index) / segments
			var direction := Vector2.from_angle(TAU * turn)
			vertices.append(Vector3(direction.x * ring.x, ring.y, direction.y * ring.x))
			normals.append(Vector3(direction.x * ring.z, ring.w, direction.y * ring.z).normalized())
			uv.append(Vector2(turn, ring.y / mesh.height + 0.5))
	for level in range(rings.size() - 1):
		for index in range(segments):
			var a := level * (segments + 1) + index
			var b := a + 1
			var d := a + segments + 1
			var c := d + 1
			indices.append_array(PackedInt32Array([a, b, c, a, c, d]))
	return _indexed_mesh(vertices, normals, uv, indices)


static func _rounded_box(size: Vector3, radius: float, inner_steps: int) -> ArrayMesh:
	var half := size * 0.5
	var inner := half - Vector3.ONE * radius
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	for axis in range(3):
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		var us := _edge_samples(half[u], radius, inner_steps)
		var vs := _edge_samples(half[v], radius, inner_steps)
		for side: float in [1.0, -1.0]:
			var first := vertices.size()
			for y in range(vs.size()):
				for x in range(us.size()):
					var point := Vector3.ZERO
					point[axis] = half[axis] * side
					point[u] = us[x]
					point[v] = vs[y]
					var center := point.clamp(-inner, inner)
					var normal := (point - center).normalized()
					vertices.append(center + radius * normal)
					normals.append(normal)
					uv.append(Vector2(us[x] / size[u] + 0.5, vs[y] / size[v] + 0.5))
			for y in range(vs.size() - 1):
				for x in range(us.size() - 1):
					var a := first + y * us.size() + x
					var b := a + 1
					var d := a + us.size()
					var c := d + 1
					indices.append_array(PackedInt32Array([a, d, c, a, c, b] if side > 0.0 else [a, b, c, a, c, d]))
	return _indexed_mesh(vertices, normals, uv, indices)


static func _indexed_mesh(vertices: PackedVector3Array, normals: PackedVector3Array, uv: PackedVector2Array, indices: PackedInt32Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _edge_samples(half: float, radius: float, steps: int) -> PackedFloat32Array:
	var samples := PackedFloat32Array([-half, -half + 0.4 * radius, -half + radius])
	for index in range(1, steps + 1):
		samples.append(lerpf(-half + radius, half - radius, float(index) / (steps + 1)))
	samples.append_array(PackedFloat32Array([half - radius, half - 0.4 * radius, half]))
	return samples


static func surface(color: Color, roughness := 0.85, metallic := 0.0) -> StandardMaterial3D:
	var value := StandardMaterial3D.new()
	value.albedo_color = color
	value.roughness = roughness
	value.metallic = metallic
	return value


static func glow(color: Color, energy: float) -> StandardMaterial3D:
	var value := surface(color)
	value.emission_enabled = true
	value.emission = color
	value.emission_energy_multiplier = energy
	return value


static func box(parent: Node3D, label: String, center: Vector3, size: Vector3, style: Material, solid := false) -> Node3D:
	var geometry := BoxMesh.new()
	geometry.size = size
	var model := MeshInstance3D.new()
	model.mesh = geometry
	model.material_override = style
	return mount(parent, label, center, model, size if solid else Vector3.ZERO)


static func mount(parent: Node3D, label: String, center: Vector3, model: MeshInstance3D, collider_size: Vector3) -> Node3D:
	if collider_size == Vector3.ZERO:
		model.name = label
		model.position = center
		parent.add_child(model)
		return model
	var body := StaticBody3D.new()
	body.name = label
	body.position = center
	add_collision(body, Vector3.ZERO, collider_size)
	body.add_child(model)
	parent.add_child(body)
	return body


static func add_collision(body: StaticBody3D, center: Vector3, size: Vector3) -> void:
	var collision := CollisionShape3D.new()
	var bounds := BoxShape3D.new()
	bounds.size = size
	collision.shape = bounds
	collision.position = center
	body.add_child(collision)

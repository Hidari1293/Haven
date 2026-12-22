extends RefCounted

# Cushions and the continuous rolled arms are built in the chair's own frame.
# The same surfaces provide the path of the upholstery welts.
const Bedding := preload("res://world/bedding.gd")
const CROSS_SECTION := 48
const ARC := 92

var _piping := SurfaceTool.new()


func build(chair: Node3D, room: PrototypeRoom, walnut: Material, brass: Material, compact := false) -> void:
	var cloth := room._finish(Color("869184") if compact else Color("b5663a"), 2, 0.91, 1.65)
	var ticking := room._finish(Color("d18b59"), 2, 0.94, 1.3)
	var trim := room._finish(Color("985031"), 2, 0.95, 1.27)
	var natural := room._finish(Color("dfc298"), 2, 0.97, 2.7)
	if not compact:
		var mat := FurnitureCatalog._round(chair, "Reading rug", Vector3(0, 0.009, -0.095), 0.79, 0.79, 0.014, _fabric(true))
		mat.scale.x = 0.83
	else:
		ticking = room._finish(Color("aabb99"), 2, 0.94, 1.3)
		trim = room._finish(Color("58685c"), 2, 0.95, 1.27)
	for x: float in [-0.31, 0.31]:
		for z: float in [-0.285, 0.285]:
			var foot := FurnitureCatalog._round(chair, "Splayed walnut leg", Vector3(x, 0.111, z), 0.034, 0.021, 0.198, walnut)
			foot.rotation = Vector3(-0.10 * signf(z), 0, 0.105 * signf(x))
			FurnitureCatalog._round(foot, "Brass shoe", Vector3.DOWN * 0.084, 0.022, 0.021, 0.023, brass)
	_piping.begin(Mesh.PRIMITIVE_TRIANGLES)
	_piece(chair, "Upholstered deck", _seat(false), trim)
	_piece(chair, "Loose seat cushion", _seat(true), cloth).set_meta("finish_base", cloth)
	_piece(chair, "Curved back and arms", _arms(), cloth).set_meta("finish_base", cloth)
	var pillow := _piece(chair, "Reading cushion", Bedding.pillow(Vector3(0.426, 0.166, 0.401), 0.8), natural)
	pillow.position = Vector3(-0.094, 0.678, 0.096)
	pillow.rotation = Vector3(-1.247, 0.18, -0.083)
	# Follow the pillow equator including its individual pinches and twists.
	var seam := PackedVector3Array()
	var shape := pillow.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = shape[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = shape[Mesh.ARRAY_TEX_UV]
	for i in range(uv.size()):
		var edge := (uv[i] - Vector2.ONE * 0.5).abs()
		if pow(2.0 * edge.x, 7) + pow(2.0 * edge.y, 7) > 0.98:
			seam.append(pillow.transform * verts[i])
	if seam.size() >= 3:
		seam.append(seam[0])
		_cord(_piping, seam, 0.0035)
	_piece(chair, "Rolled upholstery welt", _piping.commit(), ticking)
	if compact:
		return
	_piece(chair, "Wool blanket", _blanket(), _fabric(false))
	_piece(chair, "Wool tassels", _fringe(), natural)


func _piece(host: Node3D, label: String, shape: ArrayMesh, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = shape
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	return HavenGeometry.mount(host, label, Vector3.ZERO, part, Vector3.ZERO) as MeshInstance3D


func _fabric(rug: bool) -> ShaderMaterial:
	var wool := ShaderMaterial.new()
	wool.shader = preload("res://assets/materials/reading_weave.gdshader")
	wool.set_shader_parameter("braided", rug)
	return wool


func _signed_power(x: float, power: float) -> float:
	return signf(x) * pow(absf(x), power)


func _seat(top: bool) -> ArrayMesh:
	var size := Vector3(0.344, 0.082, 0.350) if top else Vector3(0.399, 0.089, 0.387)
	var origin := Vector3(0, 0.418, -0.049) if top else Vector3(0, 0.268, -0.011)
	var verts := PackedVector3Array()
	var uv := PackedVector2Array()
	const STEPS := 84
	for j in range(-11, 12):
		var angle := j * PI / 24
		var rim := PackedVector3Array()
		for i in range(STEPS):
			var t := TAU * i / STEPS
			var point := Vector2.from_angle(t)
			point /= pow(pow(absf(point.x), 6) + pow(absf(point.y), 6), 1.0 / 6.0)
			var side := _signed_power(cos(angle), 0.42)
			var radius := side * (1.0 + 0.004 * sin(t * 17.0 + j * 0.17))
			var lift := _signed_power(sin(angle), 0.51)
			var pos := size * Vector3(point.x * radius, lift, point.y * radius)
			if top:
				pos.y -= 0.009 * maxf(0.0, lift) * (1.0 - side)
			rim.append(pos + origin)
			verts.append(pos)
			uv.append(Vector2(i / float(STEPS), j / 24.0 + 0.5))
		if j == 4 or (top and j == -4):
			rim.append(rim[0])
			_cord(_piping, rim, 0.0036)
	var mesh := Bedding._grid(verts, uv, STEPS, true)
	var shifted := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = shifted[Mesh.ARRAY_VERTEX]
	for i in range(points.size()):
		points[i] += origin
	shifted[Mesh.ARRAY_VERTEX] = points
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, shifted)
	return result


func _arms() -> ArrayMesh:
	var arc := PackedVector3Array([Vector3(0.388, 0.614, -0.361), Vector3(0.394, 0.648, -0.164),
		Vector3(0.392, 0.710, 0.054), Vector3(0.368, 0.811, 0.225), Vector3(0.288, 0.892, 0.308),
		Vector3(0.146, 0.931, 0.338), Vector3(0, 0.946, 0.345)])
	for i in range(5, -1, -1):
		arc.append(arc[i] * Vector3(-1, 1, 1))
	var verts := PackedVector3Array()
	var uv := PackedVector2Array()
	for j in range(CROSS_SECTION + 1):
		var angle := TAU * j / CROSS_SECTION
		var seam := PackedVector3Array()
		for i in range(ARC + 1):
			var u := clampf((i - 6.0) / (ARC - 12.0), 0.0, 1.0)
			var taper := minf(1.0, (mini(i, ARC - i) + 0.02) / 6.02)
			var center := _sample(arc, u)
			var direction := _sample(arc, u + 0.001) - _sample(arc, u - 0.001)
			var out := Vector3(direction.z, 0, -direction.x).normalized()
			var fraction := _signed_power(sin(angle), 0.43) * sin(taper * PI / 2.0)
			var y := lerpf(0.194, center.y, fraction * 0.5 + 0.5)
			var width := 0.083 + 0.022 * smoothstep(0.2, 0.34, center.z)
			var radial := _signed_power(cos(angle), 0.70) * width * sin(taper * PI / 2.0)
			radial += 0.004 * cos(u * 61.0 + fraction * 2.0) * smoothstep(0.62, 0.90, y)
			var p := Vector3(center.x, y, center.z) + out * radial
			p.z += 0.045 * fraction - 0.067 * cos(taper * PI / 2.0)
			verts.append(p)
			uv.append(Vector2(u, j / float(CROSS_SECTION)))
			seam.append(p)
		if j == 9:
			_cord(_piping, seam, 0.0033)
	return Bedding._grid(verts, uv, ARC + 1)


func _sample(path: PackedVector3Array, t: float) -> Vector3:
	var progress := clampf(t, 0.0, 1.0) * (path.size() - 1)
	var i := mini(path.size() - 2, floori(progress))
	return path[i].cubic_interpolate(path[i + 1], path[maxi(i - 1, 0)], path[mini(i + 2, path.size() - 1)], progress - i)


func _blanket() -> ArrayMesh:
	# Arc runs from the hanging tassels over the cushion and the curved back.
	var path := PackedVector3Array([Vector3(0.136, 0.110, -0.448), Vector3(0.139, 0.250, -0.435),
		Vector3(0.141, 0.402, -0.422), Vector3(0.151, 0.49, -0.384), Vector3(0.164, 0.516, -0.274),
		Vector3(0.172, 0.518, -0.087), Vector3(0.155, 0.532, 0.063), Vector3(0.144, 0.561, 0.168),
		Vector3(0.152, 0.682, 0.191), Vector3(0.169, 0.822, 0.215), Vector3(0.168, 0.917, 0.262),
		Vector3(0.175, 0.945, 0.353), Vector3(0.183, 0.925, 0.455), Vector3(0.19, 0.862, 0.476)])
	var verts := PackedVector3Array()
	var uv := PackedVector2Array()
	for row in range(85):
		var v := row / 84.0
		var center := _sample(path, v)
		var up := (_sample(path, v + 0.001) - _sample(path, v - 0.001)).cross(Vector3.RIGHT).normalized()
		for col in range(43):
			var u := col / 42.0
			var wave := 0.007 * sin(19.0 * u + sin(11.5 * v)) + 0.004 * sin(38.0 * u + 2.0 * cos(8.0 * v))
			wave += 0.019 * exp(-pow((v - 0.475 - 0.035 * sin(u * 4.0)) * 46.0, 2))
			var point := center + up * (wave + smoothstep(0.58, 0.88, v) * 0.013)
			point.x += (u - 0.5) * (0.245 + 0.018 * cos(v * 5.0))
			point.y += (1.0 - smoothstep(0.0, 0.18, v)) * (0.014 * sin(5.0*u) + 0.024 * u)
			point.y -= smoothstep(0.68, 0.87, v) * 0.037 * u * u
			verts.append(point)
			uv.append(Vector2(u, v))
	return Bedding._grid(verts, uv, 43)


func _fringe() -> ArrayMesh:
	var thread := SurfaceTool.new()
	thread.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(29):
		var u := (i + 0.5) / 29.0
		var start := Vector3(0.136 + (u - 0.5) * 0.263, 0.113 + 0.014 * sin(5.0*u) + 0.024 * u, -0.448 - 0.007 * sin(19.0*u) - 0.004 * sin(38.0*u + 2.0))
		var end := start + Vector3(0.013 * sin(12.0*u), -0.076 + 0.009 * cos(15.0*u), -0.005)
		_cord(thread, PackedVector3Array([start, start.lerp(end, 0.35), end]), 0.0028)
	return thread.commit()


func _cord(surface: SurfaceTool, path: PackedVector3Array, radius: float) -> void:
	var previous := PackedVector3Array()
	for i in range(path.size()):
		var axis := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var right := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
		var ring := PackedVector3Array()
		for j in range(6):
			ring.append(right.rotated(axis, j * TAU / 6))
		if i > 0:
			for j in range(6):
				var k := (j + 1) % 6
				for sample: int in [j, j + 6, k, k, j + 6, k + 6]:
					var normal := previous[sample] if sample < 6 else ring[sample - 6]
					surface.set_normal(normal)
					surface.add_vertex(path[i - 1 if sample < 6 else i] + normal * radius)
		previous = ring

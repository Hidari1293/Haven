extends RefCounted

# Each hardware finish is instanced as a single batch per furniture root.
var _nickel := _finish(0)
var _lacquer := _finish(1)
var _cherry := _finish(2)
var _maple := _finish(3)
var _rubber := HavenGeometry.surface(Color("252326"), 0.62)
var _bone := HavenGeometry.surface(Color("f4e5c4"), 0.42)
var _gold := HavenGeometry.surface(Color("d9ad63"), 0.27, 0.42)
var _hardware := {}
var _head := ShaderMaterial.new()


func _finish(index: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/materials/instrument_finish.gdshader")
	mat.set_shader_parameter("finish", index)
	return mat


func _pin(a: Vector3, b: Vector3, radius: float, material: Material) -> void:
	var axis := (b - a).normalized()
	var edge := axis.cross(Vector3.FORWARD if absf(axis.z) < 0.95 else Vector3.RIGHT).normalized()
	var frame := Basis(edge * radius, b - a, edge.cross(axis) * radius)
	if not _hardware.has(material):
		_hardware[material] = []
	_hardware[material].append(Transform3D(frame, (a + b) * 0.5))


func _flush(parent: Node3D) -> void:
	for material: Material in _hardware:
		var mesh := CylinderMesh.new()
		mesh.height = 1.0
		mesh.top_radius = 1.0
		mesh.bottom_radius = 1.0
		mesh.radial_segments = 12
		mesh.material = material
		var group := MultiMesh.new()
		group.transform_format = MultiMesh.TRANSFORM_3D
		group.mesh = mesh
		var entries: Array = _hardware[material]
		group.instance_count = entries.size()
		for index in range(entries.size()):
			group.set_instance_transform(index, entries[index])
		var fittings := MultiMeshInstance3D.new()
		fittings.name = "Hardware"
		fittings.multimesh = group
		parent.add_child(fittings)


func _mesh(parent: Node3D, label: String, surface: Mesh, origin: Vector3, material: Material, rotation := 0.0) -> void:
	var part := MeshInstance3D.new()
	part.mesh = surface
	part.material_override = material
	part.rotation.x = rotation
	HavenGeometry.mount(parent, label, origin, part, Vector3.ZERO)


func _ring(parent: Node3D, center: Vector3, radius: float, tube: float, material: Material, tilt := 0.0) -> void:
	var hoop := TorusMesh.new()
	hoop.inner_radius = radius - tube
	hoop.outer_radius = radius + tube
	hoop.rings = 56
	hoop.ring_segments = 8
	_mesh(parent, "Hoop", hoop, center, material, tilt)


func _plate(parent: Node3D, label: String, contour: PackedVector2Array, center: Vector3, depth: float, bevel: float, material: Material) -> void:
	# Subdivide the silhouette, then sweep a quarter-circle around both edges.
	if Geometry2D.is_polygon_clockwise(contour):
		contour.reverse()
	for level in range(2):
		var rounded := PackedVector2Array()
		for i in range(contour.size()):
			var next := contour[(i + 1) % contour.size()]
			rounded.append(contour[i].lerp(next, 0.21))
			rounded.append(contour[i].lerp(next, 0.79))
		contour = rounded
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var inset := PackedVector2Array()
	var count := contour.size()
	for layer in range(10):
		var side := -1.0 if layer < 5 else 1.0
		var angle := absf(layer - 4.5) * PI / 8.0 - PI / 16.0
		for i in range(count):
			var tangent := (contour[(i + 1) % count] - contour[(i - 1 + count) % count]).normalized()
			var outward := Vector2(tangent.y, -tangent.x)
			var xy := contour[i] - outward * bevel * (1.0 - cos(angle))
			if layer == 0:
				inset.append(xy)
			verts.append(Vector3(xy.x, xy.y, side * (depth * 0.5 - bevel * (1.0 - sin(angle)))))
			normals.append(Vector3(outward.x * cos(angle), outward.y * cos(angle), side * sin(angle)))
			if layer < 9:
				var a := layer * count + i
				var b := layer * count + (i + 1) % count
				indices.append_array(PackedInt32Array([a, a + count, b, b, a + count, b + count]))
	var front := Geometry2D.triangulate_polygon(inset)
	indices.append_array(front)
	front.reverse()
	for i in front:
		indices.append(i + 9 * count)
	var uv := PackedVector2Array()
	uv.resize(verts.size())
	_mesh(parent, label, HavenGeometry._indexed_mesh(verts, normals, uv, indices), center, material)


func bass(parent: Node3D) -> void:
	var body := PackedVector2Array([
		Vector2(-0.16, 0.12), Vector2(-0.085, 0.085), Vector2(0.056, 0.086), Vector2(0.145, 0.115),
		Vector2(0.178, 0.18), Vector2(0.178, 0.253), Vector2(0.146, 0.319), Vector2(0.111, 0.378),
		Vector2(0.114, 0.430), Vector2(0.151, 0.50), Vector2(0.142, 0.563), Vector2(0.112, 0.581),
		Vector2(0.086, 0.488), Vector2(0.052, 0.456), Vector2(-0.033, 0.445), Vector2(-0.074, 0.413),
		Vector2(-0.117, 0.449), Vector2(-0.137, 0.502), Vector2(-0.163, 0.485), Vector2(-0.166, 0.444),
		Vector2(-0.13, 0.355), Vector2(-0.136, 0.307), Vector2(-0.183, 0.239), Vector2(-0.19, 0.172)])
	# Keep the inset inside the two tight turns at the tips of the horns.
	_plate(parent, "BlackOffsetBody", body, Vector3.ZERO, 0.053, 0.0055, _lacquer)
	var guard := PackedVector2Array([
		Vector2(-0.091, 0.287), Vector2(-0.078, 0.408), Vector2(-0.026, 0.425), Vector2(0.054, 0.427),
		Vector2(0.116, 0.515), Vector2(0.10, 0.369), Vector2(0.13, 0.299), Vector2(0.104, 0.25),
		Vector2(0.063, 0.243), Vector2(0.031, 0.274), Vector2(-0.052, 0.274)])
	_plate(parent, "PearloidPickguard", guard, Vector3.FORWARD * 0.028, 0.004, 0.001, _bone)
	var neck := PackedVector2Array([Vector2(-0.032, 0.41), Vector2(0.032, 0.41), Vector2(0.031, 0.44), Vector2(0.022, 1.015), Vector2(0.021, 1.047), Vector2(-0.021, 1.047), Vector2(-0.022, 1.015), Vector2(-0.031, 0.44)])
	_plate(parent, "Maple neck", neck, Vector3.FORWARD * 0.015, 0.036, 0.004, _maple)
	# A second tapered fingerboard keeps the flat frets flush at the nut.
	var fretboard := PackedVector2Array([Vector2(-0.032, 0.409), Vector2(0.032, 0.409), Vector2(0.021, 1.043), Vector2(-0.021, 1.043)])
	var board := SurfaceTool.new()
	board.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in [0, 1, 2, 2, 3, 0]:
		board.add_vertex(Vector3(fretboard[i].x, fretboard[i].y, -0.034))
	board.generate_normals()
	_mesh(parent, "Fingerboard", board.commit(), Vector3.ZERO, _maple)
	var headstock := PackedVector2Array([
		Vector2(-0.021, 1.009), Vector2(0.021, 1.009), Vector2(0.023, 1.077), Vector2(0.043, 1.111),
		Vector2(0.046, 1.158), Vector2(0.014, 1.192), Vector2(0.007, 1.232), Vector2(-0.043, 1.247),
		Vector2(-0.072, 1.223), Vector2(-0.067, 1.191), Vector2(-0.029, 1.072)])
	_plate(parent, "Maple headstock", headstock, Vector3.FORWARD * 0.012, 0.032, 0.003, _maple)
	HavenGeometry.box(parent, "Bone nut", Vector3(0, 1.034, -0.037), Vector3(0.043, 0.008, 0.008), _bone)
	for fret in range(1, 21):
		var y := 1.034 - 0.857 * (1.0 - pow(2.0, -float(fret) / 12.0))
		var half := 0.021 + (1.034 - y) * 0.018
		_pin(Vector3(-half, y, -0.034), Vector3(half, y, -0.034), 0.0011, _nickel)
		if fret in [3, 5, 7, 9, 12, 15, 17, 19]:
			var center := y + (y - 0.177) * 0.029
			HavenGeometry.box(parent, "Block inlay", Vector3(0, center, -0.0345), Vector3(half * 1.37, 0.008, 0.0007), _rubber)
	HavenGeometry.box(parent, "Bridge plate", Vector3(0, 0.171, -0.029), Vector3(0.088, 0.044, 0.006), _nickel)
	for y: float in [0.24, 0.319]:
		HavenGeometry.box(parent, "Pickup", Vector3(0, y, -0.033), Vector3(0.094, 0.021, 0.011), _rubber)
		for i in range(4):
			for pair: float in [-0.0033, 0.0033]:
				var pole := Vector3((i - 1.5) * 0.017 + pair, y, -0.038)
				_pin(pole, pole + Vector3.FORWARD * 0.001, 0.002, _nickel)
	for i in range(4):
		var bridge := Vector3((i - 1.5) * 0.018, 0.177 + i * 0.002, -0.048)
		var nut := Vector3((i - 1.5) * 0.011, 1.034, -0.041)
		var post := Vector3(-0.016 - i * 0.011, 1.076 + i * 0.041, -0.038)
		var radius := 0.00134 - i * 0.00021
		_pin(bridge, nut, radius, _nickel)
		_pin(nut, post, radius, _nickel)
		var seat := bridge + Vector3.BACK * 0.008
		_pin(seat + Vector3.LEFT * 0.008, seat + Vector3.RIGHT * 0.008, 0.008, _nickel)
		_pin(seat, seat + Vector3.DOWN * 0.024, 0.003, _nickel)
		_pin(post, post + Vector3.BACK * 0.052, 0.006, _nickel)
		_pin(post + Vector3.BACK * 0.006, post + Vector3.BACK * 0.012, 0.010, _nickel)
		var bolt := post + Vector3.BACK * 0.048
		_pin(bolt, bolt + Vector3.LEFT * 0.042, 0.004, _nickel)
		var key := bolt + Vector3.LEFT * 0.044
		_pin(key - Vector3.BACK * 0.004, key + Vector3.BACK * 0.004, 0.012, _nickel)
	for point: Vector2 in [Vector2(-0.077, 0.206), Vector2(-0.105, 0.232), Vector2(-0.121, 0.265)]:
		var knob := Vector3(point.x, point.y, -0.026)
		_pin(knob, knob + Vector3.FORWARD * 0.004, 0.014, _nickel)
		_pin(knob, knob + Vector3.FORWARD * 0.020, 0.011, _rubber)
		_pin(knob + Vector3.FORWARD * 0.020, knob + Vector3.FORWARD * 0.022, 0.009, _gold)
	for sign_x: float in [-1.0, 1.0]:
		var foot := Vector3(0.155 * sign_x, 0.014, -0.122)
		var top := Vector3(0, 0.405, 0.069)
		var back := Vector3(0.088 * sign_x, 0.014, 0.131)
		var cradle := Vector3(sign_x * 0.092, 0.085, -0.058)
		_pin(back, top, 0.012, _rubber)
		_pin(back, foot, 0.013, _rubber)
		_pin(foot, cradle, 0.010, _rubber)
		_pin(cradle, cradle + Vector3.BACK * 0.137, 0.013, _rubber)
		_pin(cradle, cradle + Vector3.UP * 0.055, 0.011, _rubber)
		_pin(top, Vector3(sign_x * 0.043, 0.405, 0.042), 0.015, _rubber)
	_flush(parent)


func drums(parent: Node3D) -> void:
	_head.shader = preload("res://assets/materials/drum_surface.gdshader")
	_head.set_shader_parameter("bronze", false)
	_head.set_shader_parameter("tint", Color("eee5d4"))
	HavenGeometry.box(parent, "DrumRug", Vector3(0, 0.009, 0), Vector3(2.02, 0.016, 1.74), _finish(4)).scale = Vector3(1.38,1,1.34)
	_drum(parent, Vector3(0, 0.338, -0.411), 0.293, 0.424, PI * 0.5)
	_drum(parent, Vector3(0.472, 0.473, 0.124), 0.212, 0.354, 0.0)
	_drum(parent, Vector3(-0.29, 0.575, 0.175), 0.177, 0.138, 0.08)
	_drum(parent, Vector3(-0.166, 0.77, -0.31), 0.132, 0.202, 0.30)
	_drum(parent, Vector3(0.17, 0.792, -0.32), 0.156, 0.217, 0.29)
	# The two rack toms share the kick-mounted central post.
	var crossbar := Vector3(0, 0.72, -0.338)
	_pin(Vector3(0, 0.60, -0.338), crossbar, 0.016, _nickel)
	_pin(crossbar - Vector3.RIGHT * 0.20, crossbar + Vector3.RIGHT * 0.20, 0.012, _nickel)
	_pin(crossbar + Vector3.DOWN * 0.076, crossbar + Vector3.DOWN * 0.10, 0.03, _nickel)
	for side: float in [-1.0, 1.0]:
		var spur := Vector3(side * 0.341, 0.029, -0.646)
		_pin(Vector3(side * 0.251, 0.218, -0.538), spur, 0.012, _nickel)
		_pin(spur + Vector3.DOWN * 0.010, spur + Vector3.UP * 0.011, 0.020, _rubber)
	for i in range(3):
		var angle := i * TAU / 3.0
		var radial := Vector3(cos(angle), 0, sin(angle))
		var leg := Vector3(0.472, 0, 0.124) + radial * 0.223
		var foot := leg + radial * 0.063 + Vector3.UP * 0.028
		_pin(leg + Vector3.UP * 0.46, leg + Vector3.UP * 0.245, 0.008, _nickel)
		_pin(leg + Vector3.UP * 0.245, foot, 0.009, _nickel)
		_pin(foot + Vector3.DOWN * 0.010, foot + Vector3.UP * 0.020, 0.014, _rubber)
	_tripod(Vector3(-0.29, 0.51, 0.175), 0.154)
	_tripod(Vector3(0, 0.48, 0.62), 0.194)
	FurnitureCatalog._round(parent, "Leather throne", Vector3(0, 0.472, 0.62), 0.196, 0.20, 0.086, _rubber)
	_ring(parent, Vector3(0, 0.497, 0.62), 0.196, 0.003, _gold)
	for offset: float in [-0.043, 0.041]:
		var grip := Vector3(-0.429, 0.665, 0.179 + offset)
		var tip := Vector3(-0.157, 0.662, 0.176 + offset * 0.56)
		_pin(grip, tip, 0.0064, _maple)
		_pin(tip, tip + Vector3.RIGHT * 0.049, 0.0038, _maple)
		_pin(tip + Vector3.RIGHT * 0.045, tip + Vector3.RIGHT * 0.056, 0.0057, _maple)
	_cymbal(parent, Vector3(-0.661, 0.872, 0.155), 0.182, 0.021, true)
	_cymbal(parent, Vector3(-0.558, 1.101, -0.432), 0.229, 0.17, false)
	_cymbal(parent, Vector3(0.643, 0.989, -0.323), 0.268, 0.23, false)
	_cymbal(parent, Vector3(0.165, 1.139, -0.693), 0.159, 0.22, false)
	HavenGeometry.box(parent, "Pedal spring plate", Vector3(0, 0.042, -0.038), Vector3(0.089, 0.021, 0.273), _nickel)
	HavenGeometry.box(parent, "Pedal grip", Vector3(0, 0.054, -0.014), Vector3(0.057, 0.006, 0.171), _rubber)
	_pin(Vector3(0, 0.052, -0.154), Vector3(0, 0.334, -0.145), 0.007, _nickel)
	_pin(Vector3(0, 0.334, -0.179), Vector3(0, 0.334, -0.136), 0.025, _bone)
	_flush(parent)


func _drum(parent: Node3D, point: Vector3, radius: float, depth: float, tilt: float) -> void:
	var frame := Basis(Vector3.RIGHT, tilt)
	var axis := frame.y
	var kick := radius > 0.25
	var shell := FurnitureCatalog._round(parent, "Lacquered shell", point, radius, radius, depth, _cherry)
	shell.rotation.x = tilt
	if kick or radius>0.17 or point.x<0:
		shell.name = "Strike%d"%(0 if kick else (3 if radius>0.20 else (1 if radius>0.15 else 2)))
	for side: float in [-1.0, 1.0]:
		var edge := point + axis * side * depth * 0.5
		var head := FurnitureCatalog._round(parent, "Coated drumhead", edge + axis * side * 0.003, radius, radius, 0.005, _head)
		head.rotation.x = tilt
		_ring(parent, edge, radius, 0.009, _rubber, tilt)
		_ring(parent, edge + axis * side * 0.010, radius, 0.006, _nickel, tilt)
		_ring(parent, edge - axis * side * 0.010, radius, 0.004, _nickel, tilt)
		_ring(parent, edge + axis * side * 0.0056, radius * 0.91, 0.0013, _rubber, tilt)
		if kick and side < 0.0:
			var port := edge + Vector3(0.132, -0.11, -0.007)
			_pin(port, port + Vector3.FORWARD * 0.002, 0.058, _rubber)
			_ring(parent, port, 0.059, 0.003, _gold, tilt)
			# A small enamel crescent and horizon, free of logos and lettering.
			_ring(parent, edge + Vector3(0, 0.185, -0.008), 0.026, 0.003, _rubber, tilt)
			for i in range(3):
				_pin(edge + Vector3(-0.069 + i * 0.012, 0.159 - 0.009 * i, -0.008), edge + Vector3(0.069 - i * 0.012, 0.159 - 0.009 * i, -0.008), 0.002, _rubber)
	var count := 10 if kick else 8
	for i in range(count):
		var angle := (i + 0.5) * TAU / count
		var radial := frame * Vector3(sin(angle), 0, cos(angle))
		var mount := point + radial * (radius + 0.008)
		for side: float in [-1.0, 1.0]:
			var lug := mount + axis * side * depth * 0.18
			var bolt := mount + axis * side * depth * 0.50
			_pin(lug - radial * 0.014, lug + radial * 0.008, 0.016, _rubber)
			_pin(lug, lug + radial * 0.012, 0.013, _nickel)
			_pin(lug, bolt, 0.004, _nickel)
			_pin(bolt - axis * side * 0.008, bolt + axis * side * 0.014, 0.009, _nickel)
			_pin(bolt + axis * side * 0.014, bolt + axis * side * 0.021, 0.005, _nickel)


func _tripod(point: Vector3, span: float) -> void:
	var base := Vector3(point.x, 0.0, point.z)
	_pin(base + Vector3.UP * 0.105, point, 0.0085, _nickel)
	_pin(base + Vector3.UP * 0.084, base + Vector3.UP * point.y * 0.61, 0.013, _nickel)
	for y: float in [0.121, 0.259, point.y * 0.61]:
		var center := base + Vector3.UP * y
		_pin(center, center + Vector3.UP * 0.022, 0.020, _rubber)
		_pin(center, center + Vector3.RIGHT * 0.029, 0.005, _nickel)
	for i in range(3):
		var angle := i * TAU / 3.0
		var foot := base + Vector3(cos(angle) * span, 0.03, sin(angle) * span)
		var top := base + Vector3.UP * 0.26
		_pin(foot, top, 0.009, _nickel)
		_pin(foot.lerp(top, 0.29), base + Vector3.UP * 0.122, 0.005, _nickel)
		_pin(foot - Vector3.UP * 0.012, foot + Vector3.UP * 0.024, 0.017, _rubber)


func _cymbal(parent: Node3D, center: Vector3, radius: float, tilt: float, pair: bool) -> void:
	var brass := ShaderMaterial.new()
	brass.shader = preload("res://assets/materials/drum_surface.gdshader")
	brass.set_shader_parameter("tint", Color("e8b65c"))
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	const SEGMENTS := 64
	const RINGS := 22
	for i in range(RINGS + 1):
		var t := float(i) / RINGS
		var r := lerpf(0.004, radius, t)
		var bell := exp(-t * t * 28.0)
		var y := radius * (0.10 * bell + 0.076 * (1.0 - t * t))
		var slope := 0.152 * t + 5.6 * t * bell
		for j in range(SEGMENTS):
			var angle := float(j) * TAU / SEGMENTS
			var radial := Vector3(cos(angle), 0, sin(angle))
			verts.append(radial * r + Vector3.UP * y)
			normals.append((Vector3.UP + radial * slope).normalized())
			uv.append(Vector2(radial.x, radial.z) * t)
			if i < RINGS:
				var a := i * SEGMENTS + j
				var b := i * SEGMENTS + (j + 1) % SEGMENTS
				indices.append_array(PackedInt32Array([a, a + SEGMENTS, b, b, a + SEGMENTS, b + SEGMENTS]))
	var dish := HavenGeometry._indexed_mesh(verts, normals, uv, indices)
	_mesh(parent, "Strike%d"%(4 if pair else (5 if radius<0.18 else (6 if radius>0.25 else 7))), dish, center, brass, tilt)
	_ring(parent, center, radius, 0.0015, brass, tilt)
	if pair:
		_mesh(parent, "Hi hat lower", dish, center - Vector3.UP * 0.017, brass, PI)
	_tripod(center, 0.174)
	var axis := Vector3.UP.rotated(Vector3.RIGHT, tilt)
	var collar := center + axis * radius * 0.176
	_pin(center - axis * 0.025, collar + axis * 0.04, 0.0048, _nickel)
	_pin(collar, collar + axis * 0.012, 0.013, _rubber)
	_pin(collar + axis * 0.015 - Vector3.RIGHT * 0.017, collar + axis * 0.015 + Vector3.RIGHT * 0.017, 0.004, _nickel)

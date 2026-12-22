extends RefCounted

# Profile coordinates are radius and height above the baffle, in driver radii.
# Build a single shared mesh for the turned hardware of each speaker model.
const BRONZE := Color("dcac71")
const MATTE := Color("292a2b")
const RUBBER := Color("131519")
const REAR := Basis(Vector3(-1, 0, 0), Vector3.UP, Vector3.FORWARD)
const DOWN := Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)
static var _hardware: Dictionary[String, ArrayMesh] = {}
var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _finishes := PackedVector2Array()
var _indices := PackedInt32Array()


func build(body: StaticBody3D, type: String, size: Vector3) -> void:
	var studio := type == "speaker_studio"
	var column := type == "speaker_column"
	var depth := size.z
	var h := size.y
	var w := size.x * (0.84 if column else 0.92)
	var front := -0.5 * depth + 0.036
	var back := 0.5 * depth - 0.027
	var foot := 0.021 if studio else 0.048
	var trim := HavenGeometry.surface(Color("bb8c55"), 0.32, 0.58)
	var graphite := HavenGeometry.surface(MATTE, 0.48, 0.26)
	var wood := _surface(Color("78503a") if type == "original" else Color("906044"), 1, 0.46)
	var finish: Material = wood
	if studio or column:
		finish = HavenGeometry.surface(Color("c1a482") if column else Color("dfd8c7"), 0.41, 0.44 if column else 0.0)
	var shell := HavenGeometry.box(body, "Acoustic enclosure", Vector3(0, (h + foot) * 0.5, (front + back + 0.018) * 0.5),
		Vector3(w, h - foot, back - front - 0.018), finish)
	shell.set_meta("finish_base", finish)
	var cloth := _surface(Color("464440") if studio else Color("28272a"), 2, 0.95)
	var panel_w := w - (0.022 if column else 0.032)
	HavenGeometry.box(body, "Acoustic grille", Vector3(0, (h + foot) * 0.5, front + 0.010),
		Vector3(panel_w, h - foot - 0.029, 0.021), cloth)
	if not studio:
		HavenGeometry.box(body, "Isolation plinth", Vector3.UP * 0.032, Vector3(size.x, 0.024, depth), graphite)
		HavenGeometry.box(body, "Bronze reveal", Vector3.UP * 0.046, Vector3(w - 0.023, 0.006, depth - 0.071), trim)
	var badge := Vector3(0, foot + 0.055, front - 0.002)
	HavenGeometry.box(body, "Inset badge", badge, Vector3(0.059, 0.016, 0.005), trim)
	HavenGeometry.box(body, "Enamel insert", badge + Vector3.FORWARD * 0.003, Vector3(0.055, 0.013, 0.002), graphite)
	for i in range(-2, 3):
		var rise := 0.010 - 0.003 * absf(i)
		HavenGeometry.box(body, "Inlaid bars", badge + Vector3(i * 0.0045, 0, -0.004), Vector3(0.002, rise, 0.001), trim)
	var plate := Vector3(0, foot + 0.112, back + 0.002)
	HavenGeometry.box(body, "Terminal cup", plate, Vector3(0.122, 0.106, 0.008), graphite)
	HavenGeometry.box(body, "Terminal recess", plate + Vector3.BACK * 0.004, Vector3(0.106, 0.071, 0.002), HavenGeometry.surface(Color("121315")))
	var indicator := HavenGeometry.glow(Color("ffbc75"), 0.79)
	HavenGeometry.box(body, "Status indicator", Vector3(0, foot + 0.035, front - 0.001), Vector3(0.008, 0.0028, 0.0018), indicator)
	if not _hardware.has(type):
		match type:
			"speaker_studio":
				_driver(Vector3(0, 0.218, front), 0.099, false, Color("8b775e"))
				_driver(Vector3(0, 0.411, front), 0.060, true, BRONZE)
			"speaker_walnut":
				_driver(Vector3(0, 0.406, front), 0.147, false, Color("906a4c"))
				_driver(Vector3(0, 0.711, front), 0.090, true, BRONZE)
			"speaker_column":
				for y: float in [0.416, 0.642, 0.868]:
					_driver(Vector3(0, y, front), 0.086, false, Color("66615e"))
				_driver(Vector3(0, 1.068, front), 0.057, true, BRONZE)
			_:
				for y: float in [0.287, 0.538]:
					_driver(Vector3(0, y, front), 0.112, false, Color("5c5752"))
				_driver(Vector3(0, 0.768, front), 0.087, false, Color("926849"))
				_driver(Vector3(0, 0.934, front), 0.055, true, BRONZE)
		_connections(plate + Vector3.BACK * 0.005, Vector3(0, h * 0.73, back), size)
		_hardware[type] = _bake()
	var model := MeshInstance3D.new()
	model.mesh = _hardware[type]
	HavenGeometry.mount(body, "Transducers and fittings", Vector3.ZERO, model, Vector3.ZERO)


func _surface(color: Color, pattern: int, roughness: float) -> ShaderMaterial:
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://assets/materials/interior.gdshader")
	finish.set_shader_parameter("color", color)
	finish.set_shader_parameter("pattern", pattern)
	finish.set_shader_parameter("roughness", roughness)
	finish.set_shader_parameter("grain", 1.4)
	return finish


func _driver(center: Vector3, r: float, tweeter: bool, cone: Color) -> void:
	if tweeter:
		_turn(center, r, [0,0.197, 0.094,0.188, 0.163,0.158, 0.205,0.107, 0.24,0.04], cone, 0.39, 0.38)
		_turn(center, r, [0.24,0.04, 0.30,0.032, 0.37,0.038, 0.54,0.096, 0.66,0.122, 0.78,0.125], MATTE, 0.52, 0.11)
	else:
		_turn(center, r, [0,0.156, 0.103,0.146, 0.192,0.112, 0.244,0.062, 0.261,0.025], RUBBER, 0.49, 0.04)
		_turn(center, r, [0.261,0.025, 0.28,0.022, 0.41,0.036, 0.53,0.061, 0.638,0.093, 0.667,0.113], cone, 0.74, 0.07)
		_turn(center, r, [0.667,0.113, 0.673,0.135, 0.692,0.151, 0.724,0.160, 0.752,0.15, 0.769,0.126, 0.78,0.087], RUBBER, 0.54, 0.0)
	_turn(center, r, [0.777,0.09, 0.793,0.129, 0.811,0.138, 0.829,0.125], BRONZE, 0.29, 0.69)
	_turn(center, r, [0.829,0.125, 0.937,0.125, 0.963,0.116, 0.978,0.090], Color("454341"), 0.43, 0.52)
	_turn(center, r, [0.978,0.09, 0.995,0.082, 1.0,0.059, 1.0,0.0], BRONZE, 0.35, 0.57)
	for i in range(6):
		var angle := (i + 0.5) * TAU / 6.0
		var head := center + Vector3(cos(angle), sin(angle), -0.14) * r * 0.895
		_screw(head, minf(r * 0.046, 0.0045), Basis.IDENTITY)


func _screw(point: Vector3, r: float, axis: Basis) -> void:
	_turn(point, r, [0,0.12, 0.47,0.12, 0.47,0.31], Color("09090a"), 0.69, 0.0, axis, 6)
	_turn(point, r, [0.45,0.30, 0.74,0.34, 0.97,0.22, 1.0,-0.08], Color("8e877b"), 0.35, 0.54, axis, 12)


func _connections(plate: Vector3, port: Vector3, size: Vector3) -> void:
	_turn(port, 0.049, [0,0.02, 0.61,0.02, 0.65,0.09, 0.68,0.15, 0.8,0.20, 0.94,0.20, 1.0,0.13, 1.0,-0.01], MATTE, 0.56, 0.0, REAR)
	_turn(port, 0.049, [0,0.025, 0.617,0.025], Color("08080a"), 0.96, 0.0, REAR)
	for side: float in [-1.0, 1.0]:
		var terminal := plate + Vector3.RIGHT * side * 0.028
		_turn(terminal, 0.013, [0.62,0.82, 0.88,0.82, 1.0,0.61, 1.0,0], Color("982e23") if side > 0 else MATTE, 0.51, 0.1, REAR, 16)
		_turn(terminal, 0.013, [0,0.84, 0.25,0.84, 0.28,1.25, 0.63,1.25, 0.69,1.05, 0.69,0.8], BRONZE, 0.34, 0.7, REAR, 16)
		for sign_y: float in [-1.0, 1.0]:
			_screw(plate + Vector3(side * 0.051, sign_y * 0.043, -0.0007), 0.004, REAR)
			var foot := Vector3(size.x * side * 0.345, 0.021, size.z * sign_y * 0.319)
			_turn(foot, 0.021, [0,1, 0.68,1, 0.76,0.91, 0.77,0.77, 0.95,0.47, 1.0,0.27, 1.0,-0.05], MATTE, 0.48, 0.35, DOWN, 24)
			_turn(foot, 0.021, [0.97,0.47, 1.0,0.41, 1.0,0.22], BRONZE, 0.30, 0.61, DOWN, 24)


func _turn(point: Vector3, scale: float, section: Array, color: Color, roughness: float, metallic: float, axis := Basis.IDENTITY, sides := 64) -> void:
	var rings := section.size() >> 1
	for row in range(rings):
		var before := maxi(0, row - 1) * 2
		var after := mini(row + 1, rings - 1) * 2
		var slope := Vector2(section[before + 1] - section[after + 1], section[before] - section[after]).normalized()
		var r: float = section[2 * row]
		var lift: float = section[2 * row + 1]
		var start := _points.size()
		for i in range(sides):
			var v := Vector2.from_angle(TAU * i / sides)
			_points.append(point + axis * Vector3(v.x * r, v.y * r, -lift) * scale)
			_normals.append(axis * Vector3(v.x * slope.x, v.y * slope.x, slope.y))
			_colors.append(color)
			_finishes.append(Vector2(roughness, metallic))
			if row == 0:
				continue
			var a := start + i
			var b := start + (i + 1) % sides
			_indices.append_array(PackedInt32Array([a - sides, a, b]))
			if section[2 * row - 2] != 0:
				_indices.append_array(PackedInt32Array([a - sides, b, b - sides]))


func _bake() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _finishes
	arrays[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://assets/materials/speaker_hardware.gdshader")
	mesh.surface_set_material(0, finish)
	return mesh

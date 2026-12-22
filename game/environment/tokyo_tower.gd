extends MultiMeshInstance3D

# Slender steel lattice with tapering legs, arched braces and two galleries.
# All members, glazing bars and luminaires share a single draw.
const VERMILION := Color(1.0, 0.135, 0.018, 2.1)
const COPPER := Color(1.0, 0.074, 0.01, 0.85)
const CREAM := Color(1.0, 0.52, 0.17, 2.25)
const GOLD := Color(1.0, 0.30, 0.031, 4.7)
const RED := Color(1.0, 0.022, 0.005, 5.1)
const GLASS := Color(0.12, 0.28, 0.46, 0.068)
const LEVELS := [0.18, 0.88, 1.67, 2.5, 3.35, 4.15, 4.98, 5.8, 6.54, 7.1, 7.64,
	8.2, 8.75, 9.32, 9.88, 10.42, 10.98, 11.56, 12.03, 12.46, 12.87, 13.25]
const RADII := [2.26, 1.84, 1.50, 1.22, 1.00, 0.84, 0.70, 0.585, 0.51, 0.47, 0.43,
	0.395, 0.36, 0.32, 0.287, 0.255, 0.222, 0.20, 0.18, 0.15, 0.114, 0.086]

var _members: Array[Transform3D] = []
var _finish: Array[Color] = []


func _ready() -> void:
	rotation.y = 0.21
	_box(Vector3(0, 0.12, 0), Vector3(4.93, 0.24, 4.93), GLASS)
	for face in range(4):
		var side := Basis(Vector3.UP, face * PI * 0.5)
		_frame(side)
		# Low plinth with a glazed entrance beneath the four arches.
		_box(side * Vector3(0, 0.63, 1.06), Vector3(2.12, 0.87, 0.11), GLASS, side)
		for i in range(-6, 7):
			_box(side * Vector3(i * 0.157, 0.53, 1.13), Vector3(0.11, 0.41, 0.036), CREAM if i % 3 else COPPER, side)
	_box(Vector3(0, 1.08, 0), Vector3(2.36, 0.047, 2.36), VERMILION)
	_box(Vector3(0, 1.15, 0), Vector3(2.33, 0.089, 2.33), GLASS)
	_box(Vector3(0, 3.6, 0), Vector3(0.31, 7.2, 0.31), COPPER)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(side * 0.19, 4.0, 0.17), Vector3(0.028, 6.0, 0.038), GOLD)
	_gallery(7.10, 0.82, 0.41, 8)
	_gallery(11.92, 0.334, 0.235, 12)
	# Service mast, antenna collars and red aircraft warning light.
	for i in range(7):
		var width := 0.149 - i * 0.017
		var y := 13.25 + 0.342 * i
		_box(Vector3(0, y + 0.171, 0), Vector3(width, 0.342, width), CREAM if i % 2 == 0 else VERMILION)
		_box(Vector3(0, y, 0), Vector3(width * 1.35, 0.044, width * 1.35), COPPER)
	_box(Vector3(0, 15.67, 0), Vector3(0.085, 0.085, 0.085), RED)
	var steel := ShaderMaterial.new()
	steel.shader = preload("res://assets/materials/tokyo_steel.gdshader")
	var beam := BoxMesh.new()
	beam.size = Vector3.ONE
	beam.material = steel
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = beam
	multimesh.instance_count = _members.size()
	for index in range(_members.size()):
		multimesh.set_instance_transform(index, _members[index])
		multimesh.set_instance_custom_data(index, _finish[index])
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_members.clear()
	_finish.clear()


func set_daylight(day: float) -> void:
	(multimesh.mesh.material as ShaderMaterial).set_shader_parameter("daylight", day)


func _frame(orientation: Basis) -> void:
	for i in range(LEVELS.size() - 1):
		var a := Vector3(-RADII[i], LEVELS[i], RADII[i])
		var b := Vector3(-RADII[i + 1], LEVELS[i + 1], RADII[i + 1])
		var c := Vector3(-b.x, b.y, b.z)
		var d := Vector3(-a.x, a.y, a.z)
		var style := CREAM if i in [10, 11, 15, 16, 19] else VERMILION
		var width := 0.077 if i < 9 else 0.042
		_beam(orientation * a, orientation * b, width, style)
		# Built-up corner girders with an inner chord and alternating webs.
		if i < 9:
			var e := a.lerp(d, 0.18)
			var f := b.lerp(c, 0.18)
			_beam(orientation * e, orientation * f, 0.046, GOLD)
			_beam(orientation * e, orientation * b, 0.023, style)
			_beam(orientation * a, orientation * f, 0.023, style)
		if i >= 2:
			_beam(orientation * a, orientation * c, 0.028, style)
			_beam(orientation * d, orientation * b, 0.028, style)
			_beam(orientation * b, orientation * c, 0.037, COPPER)
			if i < 17:
				_beam(orientation * a.lerp(b, 0.5), orientation * d.lerp(c, 0.5), 0.017, GOLD)
				_beam(orientation * a.lerp(d, 0.5), orientation * b.lerp(c, 0.5), 0.019, COPPER)
		if i in [5, 8, 12, 17]:
			_box(orientation * b, Vector3.ONE * 0.069, RED if i == 17 else GOLD)
	# Braced arch under the first crossbeam.
	for j in range(-7, 7):
		var x := j / 7.0
		var nx := (j + 1) / 7.0
		var a := Vector3(x * 1.53, 2.41 - x * x * 0.84, 1.26 + x * x * 0.28)
		var b := Vector3(nx * 1.53, 2.41 - nx * nx * 0.84, 1.26 + nx * nx * 0.28)
		_beam(orientation * a, orientation * b, 0.046, GOLD)
		_beam(orientation * a, orientation * Vector3(x * 1.22, 2.5, 1.22), 0.021, VERMILION)


func _gallery(y: float, radius: float, height: float, segments: int) -> void:
	var half_angle := PI / segments
	var width := 2.0 * radius * tan(half_angle)
	for i in range(segments):
		var basis := Basis(Vector3.UP, 2.0 * i * half_angle)
		_box(basis * Vector3(0, y, radius), Vector3(width, height, 0.045), GLASS, basis)
		for side: float in [-1.0, 1.0]:
			_box(basis * Vector3(0, y + side * 0.51 * height, radius * 0.58),
				Vector3(width * 1.08, 0.053, radius), GOLD if side > 0 else CREAM, basis)
		_box(basis * Vector3(0, y - 0.22 * height, radius + 0.026), Vector3(width, 0.034, 0.032), VERMILION, basis)
		for pane in range(6):
			var x := ((pane + 0.5) / 6.0 - 0.5) * width
			var paint := GOLD if (pane + i * 2) % 7 < 3 else COPPER
			_box(basis * Vector3(x, y + 0.095 * height, radius + 0.025),
				Vector3(width * 0.108, height * 0.49, 0.014), paint, basis)


func _box(origin: Vector3, size: Vector3, tint: Color, basis := Basis.IDENTITY) -> void:
	_members.append(Transform3D(basis.scaled_local(size), origin))
	_finish.append(tint)


func _beam(a: Vector3, b: Vector3, width: float, tint: Color) -> void:
	var direction := (b - a).normalized()
	var up := Vector3.RIGHT if absf(direction.y) > 0.96 else Vector3.UP
	_box((a + b) * 0.5, Vector3(width, width, a.distance_to(b)), tint, Basis.looking_at(direction, up))

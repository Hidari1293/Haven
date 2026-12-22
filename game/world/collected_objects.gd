extends RefCounted

# Small hardback bindings, albums and models use one vertex-coloured surface per shelf.
const JACKETS := ["29393d", "70837b", "343d51", "993d2d", "6a5036", "be9968", "d8c6a3", "475446", "593730"]
const PAPER := Color("dccba4")
const GOLD := Color("dcac66")
const INK := Color("262628")
var _tool := SurfaceTool.new()
var _random := RandomNumberGenerator.new()


func _init(variation: int) -> void:
	_random.seed = 907 + 47 * variation
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)


func block(center: Vector3, size: Vector3, color: Color, basis := Basis.IDENTITY) -> void:
	var half := size * 0.5
	for axis in range(3):
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		for side: float in [-1.0, 1.0]:
			var face := center + basis[axis] * half[axis] * side
			var right := basis[u] * half[u] * side
			var up := basis[v] * half[v]
			_tool.set_color(color)
			_tool.set_normal(basis[axis] * side)
			for corner: Vector3 in [face-right-up, face-right+up, face+right+up, face-right-up, face+right+up, face+right-up]:
				_tool.add_vertex(corner)


func volumes(left: float, span: float, depth: float, tall: float, leaning := false) -> void:
	var cursor := left
	var limit := left + span
	while cursor < limit - 0.022:
		var width := minf(_random.randf_range(0.023, 0.060), limit - cursor)
		var height := tall * _random.randf_range(0.73, 1.0)
		var paper := PAPER.darkened(_random.randf_range(0.01, 0.21))
		var jacket := Color(JACKETS[_random.randi_range(0, JACKETS.size() - 1)])
		var foil := GOLD if jacket.get_luminance() < 0.42 else INK
		var angle := -0.16 if leaning and cursor + width + 0.022 >= limit else 0.0
		var axes := Basis(Vector3.BACK, angle)
		var bottom := Vector3(cursor + width * 0.5, absf(sin(angle)) * width * 0.5, depth + _random.randf_range(-0.016, 0.013))
		var center := bottom + axes.y * (height * 0.5)
		var length := height * _random.randf_range(0.58, 0.74)
		block(center + Vector3.BACK * (length * 0.5), Vector3(width - 0.004, height - 0.006, length - 0.005), paper, axes)
		for side: float in [-1.0, 1.0]:
			block(center + Vector3.BACK * (length * 0.5) + axes.x * side * (width * 0.5 - 0.001), Vector3(0.002, height, length), jacket, axes)
		block(center, Vector3(width, height, 0.009), jacket, axes)
		var label := _random.randi_range(0, 3)
		if label == 1:
			block(center + axes.y * (height * 0.17) - Vector3.BACK * 0.0051, Vector3(width * 0.82, 0.051, 0.002), paper, axes)
			foil = INK
		for line in range(2 + label % 2):
			block(center + axes.y * (height * 0.17 + 0.009 - 0.009 * line) - Vector3.BACK * 0.0064,
				Vector3(width * _random.randf_range(0.29, 0.63), 0.0028, 0.001), foil, axes)
		for h: float in [0.08, 0.11, 0.90]:
			if h == 0.11 and label < 2:
				continue
			block(bottom + axes.y * h * height - Vector3.BACK * 0.005, Vector3(width * 0.96, 0.003, 0.002), GOLD, axes)
		cursor += width + 0.0016


func stack(point: Vector3, count: int) -> void:
	var pos := point
	for i in range(count):
		var height := _random.randf_range(0.026, 0.048)
		var width := _random.randf_range(0.222, 0.29)
		var axes := Basis(Vector3.UP, _random.randf_range(-0.13, 0.15))
		var jacket := Color(JACKETS[_random.randi_range(0, JACKETS.size() - 1)])
		var mid := pos + Vector3.UP * height * 0.5
		block(mid, Vector3(width - 0.006, height - 0.004, 0.172), PAPER.darkened(i * 0.047), axes)
		for side: float in [-1.0, 1.0]:
			block(mid + Vector3.UP * side * (height * 0.5 - 0.0012), Vector3(width, 0.0024, 0.18), jacket, axes)
		block(mid - axes.z * 0.088, Vector3(width, height, 0.006), jacket, axes)
		block(mid - axes.z * 0.092, Vector3(width * 0.42, 0.004, 0.002), GOLD, axes)
		pos.y += height


func miniature_train() -> void:
	var green := Color("355c52")
	block(Vector3(0, 0.011, -0.039), Vector3(0.61, 0.022, 0.142), Color("513325"))
	for rail: float in [-0.072, -0.008]:
		block(Vector3(0, 0.026, rail), Vector3(0.59, 0.008, 0.006), GOLD)
	for car: float in [-0.135, 0.135]:
		for x: float in [-0.091, 0.091]:
			block(Vector3(car + x, 0.043, -0.04), Vector3(0.057, 0.031, 0.071), INK)
		block(Vector3(car, 0.103, -0.04), Vector3(0.264, 0.097, 0.095), green)
		block(Vector3(car, 0.119, -0.04), Vector3(0.265, 0.054, 0.096), PAPER)
		block(Vector3(car, 0.155, -0.04), Vector3(0.261, 0.012, 0.092), Color("989487"))
		block(Vector3(car, 0.166, -0.04), Vector3(0.088, 0.015, 0.058), Color("75736c"))
		for window in range(9):
			var x := car + 0.028 * (window - 4)
			if window in [1, 7]:
				block(Vector3(x, 0.101, -0.089), Vector3(0.025, 0.089, 0.004), Color("726c55"))
			block(Vector3(x, 0.119, -0.092), Vector3(0.020, 0.038, 0.003), Color("26383a"))
		for sign_x: float in [-1.0, 1.0]:
			block(Vector3(car + sign_x * 0.133, 0.119, -0.04), Vector3(0.003, 0.041, 0.072), INK)
			block(Vector3(car + sign_x * 0.134, 0.072, -0.04), Vector3(0.003, 0.012, 0.065), GOLD)


func mount(parent: Node3D, label: String, point := Vector3.ZERO) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	_tool.index()
	model.mesh = _tool.commit()
	var finish := HavenGeometry.surface(Color.WHITE, 0.72)
	finish.vertex_color_use_as_albedo = true
	finish.vertex_color_is_srgb = true
	model.material_override = finish
	HavenGeometry.mount(parent, label, point, model, Vector3.ZERO)
	return model

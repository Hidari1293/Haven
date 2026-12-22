extends RefCounted

# All the spines, jackets, end papers and foil details of a shelf share one mesh.
const DYES := ["395653", "515c63", "c0a37b", "754236", "83664c", "c3ad86", "baa282", "565440", "263d49", "dbccad", "765c56"]
const GILT := Color("d7b57e")
const PAPER := Color("d4c2a1")
var _paper := SurfaceTool.new()
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 305913
	_paper.begin(Mesh.PRIMITIVE_TRIANGLES)


func library(shelf: Node3D) -> void:
	for row in range(4):
		var support: float = [0.590, 1.090, 1.560, 2.030][row]
		# The right-hand quarter stays open for movable items.
		if row == 1:
			_stack(-0.695, support, 0.266, 5)
		if row == 2:
			_stack(-0.201, support, 0.254, 4)
		var start := -0.816 if row != 1 else -0.526
		var finish := -0.358 if row == 2 else -0.040
		_row(start, finish, support, 0.20 if row == 3 else 0.305, -0.122, 0.230)
		if row == 3:
			_row(0.032, 0.825, support, 0.20, -0.122, 0.230)
		elif row == 1:
			_row(0.038, 0.366, support, 0.259, -0.105, 0.21)
		else:
			_row(0.043, 0.354, support, 0.310, -0.116, 0.238)
		if row < 3:
			_row(0.744, 0.822, support, 0.261, -0.121, 0.205)
	_finish(shelf)


func coffee(bar: Node3D, shelf_surface: float) -> void:
	_row(0.159, 0.486, shelf_surface, 0.18, -0.017, 0.15)
	_stack(-0.474, shelf_surface, 0.24, 4)
	_finish(bar)


func walnut_wall(host: Node3D, wing: bool) -> void:
	if wing:
		_row(-0.55,0.043,0.155,0.344,-0.113,0.23)
		_stack(0.204,0.155,0.227,5)
		_row(-0.094,0.652,0.69,0.346,-0.114,0.237)
		_stack(0.822,0.69,0.266,4)
		_row(-0.626,-0.221,1.23,0.286,-0.112,0.24)
		_stack(0.177,1.23,0.233,3)
		_row(0.523,0.96,1.23,0.292,-0.116,0.219)
		_row(0.005,0.699,1.68,0.361,-0.123,0.234)
	else:
		_row(1.984,2.675,0.155,0.353,-0.113,0.241)
		_row(1.84,2.064,0.69,0.30,-0.132,0.239)
		_stack(2.625,0.69,0.226,5)
		_row(2.432,2.743,1.23,0.298,-0.128,0.24)
		_row(1.65,2.046,1.68,0.356,-0.111,0.208)
		_stack(2.334,1.68,0.255,4)
		_row(-2.982,-2.407,1.532,0.345,-0.106,0.235)
		_stack(-2.036,1.532,0.236,5)
		_row(-1.85,-1.538,1.532,0.28,-0.109,0.22)
		_stack(-2.334,1.23,0.284,3)
		_row(-1.895,-1.552,1.23,0.208,-0.085,0.198)
		_row(-1.197,-0.577,1.68,0.31,-0.105,0.223)
		_row(0.056,0.571,1.23,0.29,-0.113,0.223)
		_stack(0.828,1.23,0.243,5)
		_row(-0.264,0.183,0.69,0.32,-0.11,0.226)
		_stack(0.738,0.69,0.286,4)
	_finish(host)


func _row(start: float, end: float, y: float, max_height: float, z: float, depth: float) -> void:
	var x := start
	var index := 0
	var hue := _rng.randi_range(0, DYES.size() - 1)
	while x < end - 0.028:
		if _rng.randf() > 0.41:
			hue = _rng.randi_range(0, DYES.size() - 1)
		var tint := Color(DYES[hue])
		var w := minf(_rng.randf_range(0.024, 0.053), end - x)
		var h := max_height * _rng.randf_range(0.73, 1.00)
		var front := z + _rng.randf_range(-0.015, 0.012)
		var p := Vector3(x + 0.5 * w, y, front)
		var thick := 0.0026
		var d := depth * _rng.randf_range(0.85, 1.0)
		_box(p + Vector3(0, h * 0.5, d * 0.50), Vector3(w, h, d), tint)
		_box(p + Vector3(0, h + 0.0003, d * 0.50), Vector3(w - thick * 2.0, 0.001, d - 0.012), PAPER)
		# Round over each spine with a shallow faceted arc.
		for section in range(6):
			var a := float(section) / 3.0 - 1.0
			var b := a + 1.0 / 3.0
			var left := p + Vector3(0.5 * w * a, 0, -0.005 * (1.0 - a * a))
			var right := p + Vector3(0.5 * w * b, 0, -0.005 * (1.0 - b * b))
			_face(left, right, Vector3.UP * h, tint)
		p.z -= 0.0054
		var foil := GILT if tint.v < 0.7 else Color("564137")
		for stripe: float in [0.084, 0.114, 0.872]:
			_mark(p + Vector3.UP * h * stripe, w * 0.76, 0.0023, foil)
		if index % 3 == 0:
			_mark(p + Vector3.UP * h * 0.670, w * 0.86, h * 0.229, foil)
			p.z -= 0.0008
			foil = tint
		for line in range(_rng.randi_range(3, 6)):
			_mark(p + Vector3.UP * (h * 0.738 - line * 0.007), w * _rng.randf_range(0.32, 0.65), 0.003, foil)
		_mark(p + Vector3.UP * h * 0.222, 0.007, 0.008, foil)
		index += 1
		x += w + 0.0024


func _stack(x: float, y: float, width: float, count: int) -> void:
	for i in range(count):
		var h := 0.034 if count == 5 else _rng.randf_range(0.026, 0.042)
		var w := width - 0.009 * i
		var p := Vector3(x + _rng.randf_range(-0.014, 0.014), y + h * 0.5, 0.023 + _rng.randf_range(-0.02, 0.02))
		var tint := Color(DYES[_rng.randi_range(0, DYES.size() - 1)])
		_box(p, Vector3(w, h, 0.172), tint)
		_box(p - Vector3(0, 0, 0.071), Vector3(w - 0.009, h - 0.007, 0.033), PAPER)
		y += h


func _mark(center: Vector3, w: float, h: float, tone: Color) -> void:
	_face(center - Vector3(w, h, 0) * 0.5, center + Vector3(w, -h, 0) * 0.5, Vector3.UP * h, tone)


func _box(center: Vector3, size: Vector3, tone: Color) -> void:
	for axis in range(3):
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		var a := Vector3.ZERO
		var b := Vector3.ZERO
		var c := Vector3.ZERO
		a[axis] = size[axis] * 0.5
		b[u] = size[u] * 0.5
		c[v] = size[v] * 0.5
		_face(center - a - b - c, center - a + b - c, 2.0 * c, tone)
		_face(center + a + b - c, center + a - b - c, 2.0 * c, tone)


func _face(a: Vector3, b: Vector3, height: Vector3, tone: Color) -> void:
	_paper.set_color(tone)
	_paper.set_normal(height.cross(b - a).normalized())
	for p: Vector3 in [a, b, b + height, a, b + height, a + height]:
		_paper.add_vertex(p)


func _finish(host: Node3D) -> void:
	var books := MeshInstance3D.new()
	books.mesh = _paper.commit()
	var binding := HavenGeometry.surface(Color.WHITE, 0.83)
	binding.vertex_color_use_as_albedo = true
	binding.vertex_color_is_srgb = true
	books.material_override = binding
	HavenGeometry.mount(host, "Bound volumes", Vector3.ZERO, books, Vector3.ZERO)

extends RefCounted

# Batch the curved leaves and stems of each plant into a single surface.
var _plant := SurfaceTool.new()
var _rng := RandomNumberGenerator.new()


func _init(seed_value: int) -> void:
	_rng.seed = seed_value
	_plant.begin(Mesh.PRIMITIVE_TRIANGLES)


func _triangle(a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	var up := (c - a).cross(b - a).normalized()
	if up.y < 0.0:
		up = -up
		var temp := b
		b = c
		c = temp
	_plant.set_normal(up)
	_plant.set_color(tint)
	_plant.add_vertex(a)
	_plant.add_vertex(b)
	_plant.set_color(tint.lightened(0.014))
	_plant.add_vertex(c)


func _stem(a: Vector3, b: Vector3, width: float) -> void:
	var offset := (b - a).normalized().cross(Vector3.FORWARD) * width
	var tint := Color("54462a")
	_triangle(a + offset, a - offset, b - offset, tint)
	_triangle(a + offset, b - offset, b + offset, tint)


func _leaf(origin: Vector3, axis: Vector3, roll: float, green: Color) -> void:
	var side := axis.cross(Vector3.UP).normalized().rotated(axis.normalized(), roll)
	var last := origin
	var left := origin
	var right := origin
	for step in range(1, 8):
		var t := step / 7.0
		var span := axis.length() * 0.33 * pow(sin(t * PI * 0.9999), 0.76) * (1.34 - 0.8 * t)
		var mid := origin + axis * t + Vector3.UP * axis.length() * (t * (1.0 - t) - 0.32 * t)
		var a := mid - side * span - Vector3.UP * span * 0.36
		var b := mid + side * span - Vector3.UP * span * 0.36
		_triangle(last, a, mid, green)
		_triangle(last, mid, b, green.darkened(0.19))
		if step > 1:
			_triangle(last, left, a, green)
			_triangle(last, b, right, green.darkened(0.20))
		last = mid
		left = a
		right = b


func vine(parent: Node3D, base: Vector3, reach: float, length: float, direction: float) -> void:
	var pot := Node3D.new()
	parent.add_child(pot)
	pot.position = base
	pot.rotation.y = direction
	var clay := HavenGeometry.surface(Color("b69a72"), 0.61)
	FurnitureCatalog._round(pot, "Clay cachepot", Vector3.UP * 0.078, 0.108, 0.076, 0.156, clay)
	FurnitureCatalog._round(pot, "Pot collar", Vector3.UP * 0.148, 0.112, 0.112, 0.017, clay)
	FurnitureCatalog._round(pot, "Potting soil", Vector3.UP * 0.155, 0.099, 0.099, 0.007, HavenGeometry.surface(Color("312922")))
	for shoot in range(10):
		var last := Vector3.UP * 0.154
		var spread := _rng.randf_range(-0.245, 0.245)
		var fall := length * _rng.randf_range(0.3, 1.0)
		var steps := 5 + ceili(fall * 13.0)
		for j in range(steps):
			var u := float(j) / (steps - 1)
			var curl := minf(u * 3.33, 1.0)
			var drop := maxf(0.0, (u - 0.30) / 0.7)
			var point := Vector3(spread * curl + 0.026 * sin(11.0 * u + shoot),
				0.16 + 0.12 * sin(PI * curl) - drop * fall, -curl * reach - 0.022 * sin(u * 13 + shoot))
			_stem(last, point, 0.0025)
			var angle := (-1.0 if j % 2 == 0 else 1.0) * _rng.randf_range(0.52, 1.6)
			var axis := Vector3(sin(angle), _rng.randf_range(-0.52, 0.20), -cos(angle))
			var green := Color("30482c").lerp(Color("91a24a"), _rng.randf() * 0.85)
			_leaf(point, axis * (0.124 - drop * 0.043), _rng.randf_range(-0.8, 0.8), green)
			last = point
	_mount(pot, "Trailing pothos")


func ficus(parent: Node3D) -> void:
	var bark := HavenGeometry.surface(Color("725236"), 0.77)
	for trunk in range(3):
		var top := 1.32 - trunk * 0.231
		var last := Vector3.UP * 0.301
		var turn := 2.38 * trunk
		var direction := Vector3(cos(turn), 0, sin(turn))
		for step in range(1, 14):
			var u := float(step) / 13.0
			var stem := Vector3.UP * lerpf(0.301, top, u) + direction * (0.030 * sin(u * 5.0) + (0.075 + 0.027 * trunk) * u)
			var width := 0.003 + 0.008 * (1.0 - u)
			var branch := FurnitureCatalog._round(parent, "Ficus branch", last.lerp(stem, 0.5), width, width + 0.001, last.distance_to(stem) + 0.002, bark)
			branch.quaternion = Quaternion(Vector3.UP, (stem - last).normalized())
			last = stem
			if step < 5:
				continue
			var angle := step * 2.399 + turn
			var out := Vector3(cos(angle), _rng.randf_range(0.24, 0.65), sin(angle))
			var petiole := stem + out * 0.042
			_stem(stem, petiole, 0.003)
			_leaf(petiole, out * _rng.randf_range(0.136, 0.191), _rng.randf_range(-0.54, 0.54), Color("224130").lerp(Color("8ca14e"), _rng.randf()))
	_mount(parent, "Ficus canopy")


func evergreen(parent: Node3D) -> void:
	# Irregular whorls with drooping branchlets and short upturned tips.
	for tier in range(17):
		var u := tier / 16.0
		var radius := lerpf(0.67, 0.075, u)
		var count := 14 - int(u * 6.0)
		for branch in range(count):
			var angle := TAU * branch / count + tier * 2.39 + _rng.randf_range(-0.13, 0.13)
			var axis := Vector3(cos(angle), 0, sin(angle))
			var side := axis.cross(Vector3.UP)
			var root := Vector3.UP * (0.56 + 1.56 * u + _rng.randf_range(-0.042, 0.042))
			var span := radius * _rng.randf_range(0.85, 1.08)
			var last := root
			var green := Color("15372c").lerp(Color("427044"), _rng.randf())
			for sprig in range(10):
				var t := float(sprig + 1) * 0.1
				var drop := (0.24 * u - 0.20) * t + 0.11 * pow(t, 4.0)
				var point := root + axis * (t * span) + Vector3.UP * drop
				_stem(last, point, 0.004)
				for k in range(5):
					var tilt := (k - 2.0) * 0.5
					var shoot := (axis * 0.068 + side * tilt * (0.043 + 0.16 * span * (1.0 - t)) + Vector3.UP * _rng.randf_range(0.012, 0.095))
					var tip := point + shoot
					var wing := shoot.cross(Vector3.UP).normalized() * 0.021
					var ridge := point + shoot * 0.52 + Vector3.UP * 0.019
					var tint := green.darkened(_rng.randf_range(0.0, 0.36))
					_triangle(last - wing, tip, ridge, tint)
					_triangle(last + wing, ridge, tip, tint.darkened(0.14))
					_triangle(last - wing, ridge, last + wing, tint)
				last = point
	_mount(parent, "Fir branches")


func _mount(parent: Node3D, label: String) -> void:
	var model := MeshInstance3D.new()
	model.mesh = _plant.commit()
	var leaf := HavenGeometry.surface(Color.WHITE, 0.75)
	leaf.vertex_color_use_as_albedo = true
	leaf.vertex_color_is_srgb = true
	leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
	model.material_override = leaf
	HavenGeometry.mount(parent, label, Vector3.ZERO, model, Vector3.ZERO)

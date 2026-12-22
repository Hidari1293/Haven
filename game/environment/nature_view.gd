class_name NatureView
extends Node3D

const WATER := preload("res://assets/materials/lake.gdshader")
var lakeside := false
var _rng := RandomNumberGenerator.new()
var _trunks: Array[Transform3D] = []
var _crowns: Array = [[], [], [], []]
var _water: ShaderMaterial


func _ready() -> void:
	_rng.seed = 887722 if lakeside else 513132
	if lakeside:
		_lake()
	else:
		_forest()
	var trunks := CylinderMesh.new()
	trunks.top_radius = 0.075
	trunks.bottom_radius = 0.17
	trunks.height = 1
	trunks.radial_segments = 8
	_batch("Trees", trunks, HavenGeometry.surface(Color("745c43")), _trunks)
	var leaves := SphereMesh.new()
	leaves.radial_segments = 13
	leaves.rings = 7
	var colors := ["677448", "758661", "415844", "8b9b67"] if lakeside else ["bb7837", "db9d48", "764e34", "c99652"]
	for index in range(colors.size()):
		var material := ShaderMaterial.new()
		material.shader = preload("res://assets/materials/canopy.gdshader")
		material.set_shader_parameter("foliage", Color(colors[index]).lightened(0.04))
		_batch("Canopy", leaves, material, _crowns[index])


func _forest() -> void:
	_ground("ForestFloor", Vector3(0, -2.3, -26), Vector2(64, 45), Color("746746"), 1.0)
	for row in range(6):
		for column in range(-9, 10):
			var z := -8.4 - row * 5.45 + _rng.randf_range(-1.25, 1.2)
			var x := column * 3.30 + _rng.randf_range(-1.20, 1.20)
			if absf(x) < (2.55 if row < 3 else 1.65):
				continue
			var y := -2.5 + _rng.randf_range(0.0, 0.52)
			_tree(Vector3(x, y, z), _rng.randf_range(2.25, 6.2), 0.68 if row > 2 else 1.0)
	for ridge in range(3):
		_ridge("ForestHills", -52.0 - ridge * 17.0, -11.2, 45.0 + ridge * 12, 10.0 + ridge * 2.3, Color("7f8174").darkened(ridge * 0.09))


func _lake() -> void:
	_ground("LakesideBank", Vector3(0, -2.10, -8.5), Vector2(45, 9.8), Color("677950"), 0.65)
	_ground("Beach", Vector3(0, -2.40, -15.1), Vector2(65, 5.6), Color("99866a"), 0.25)
	var water_plane := PlaneMesh.new()
	water_plane.size = Vector2(185, 196)
	_water = ShaderMaterial.new()
	_water.shader = WATER
	var surface := MeshInstance3D.new()
	surface.mesh = water_plane
	surface.name = "LakeSurface"
	surface.material_override = _water
	surface.position = Vector3(0, -2.68, -113)
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surface)
	for index in range(3):
		_ridge("MountainRange", -74 - 32.0 * index, -2.89, 74 + 20.0 * index, 15 + 4.5 * index, Color("657e87").darkened(index * 0.13))
	for side: float in [-1.0, 1.0]:
		for index in range(14):
			var x := side * _rng.randf_range(5.1, 19.0)
			var z := _rng.randf_range(-14.0, -5.4)
			_tree(Vector3(x, -2.35, z), _rng.randf_range(1.6, 4.0), 0.76)
	for index in range(8):
		_tree(Vector3(-13.3 + index * 1.2, -2.72, -53.0 - _rng.randf_range(0, 4.6)), _rng.randf_range(2.0, 3.9), 0.83)
	_ground("SmallIsland", Vector3(-8.72, -2.56, -54.5), Vector2(14, 7.3), Color("50654e"), 0.25)


func _ground(label: String, point: Vector3, size: Vector2, color: Color, bump: float) -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var style := HavenGeometry.surface(color)
	style.vertex_color_use_as_albedo = true
	for row in range(11):
		for column in range(16):
			var x0 := float(column) / 16.0 - 0.5
			var x1 := float(column + 1) / 16.0 - 0.5
			var z0 := float(row) / 11.0 - 0.5
			var z1 := float(row + 1) / 11.0 - 0.5
			for p: Vector2 in [Vector2(x0, z0), Vector2(x1, z0), Vector2(x0, z1), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)]:
				var pale := 0.83 + 0.15 * sin(p.x * 42.0 + p.y * 36.0)
				mesh.set_color(Color(pale, pale, pale))
				mesh.add_vertex(Vector3(p.x * size.x, maxf(0.0, sin(p.x * 13.0 + p.y * 10.0)) * bump * 0.28, p.y * size.y))
	mesh.generate_normals()
	var ground := MeshInstance3D.new()
	ground.name = label
	ground.mesh = mesh.commit()
	if label == "ForestFloor":
		var woodland := ShaderMaterial.new()
		woodland.shader = preload("res://assets/materials/woodland_ground.gdshader")
		ground.material_override = woodland
	else:
		ground.material_override = style
	ground.position = point
	add_child(ground)


func _ridge(label: String, z: float, base: float, half_width: float, height: float, color: Color) -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var style := HavenGeometry.surface(color)
	style.vertex_color_use_as_albedo = true
	style.cull_mode = BaseMaterial3D.CULL_DISABLED
	var previous := Vector3(-half_width, base, z)
	for i in range(1, 39):
		var norm := float(i) / 38.0
		var x := lerpf(-half_width, half_width, norm)
		var crest := height * (0.24 + 0.47 * absf(sin(norm * 6.2 + z / 36.0)) + 0.19 * cos(norm * 19.2) + _rng.randf_range(-0.14, 0.14))
		var top := Vector3(x, base + maxf(0.0, crest), z - 3.0 * sin(norm * 17.0))
		var lower := Vector3(x, base, z + 4.2)
		var last_lower := Vector3(previous.x, base, z + 4.2)
		for point: Vector3 in [last_lower, previous, top, last_lower, top, lower]:
			var tone := lerpf(0.55, 1.0, clampf((point.y - base) / height * 1.26, 0.0, 1.0))
			mesh.set_color(Color(tone, tone, tone))
			mesh.add_vertex(point)
		previous = top
	mesh.generate_normals()
	var ridge := MeshInstance3D.new()
	ridge.name = label
	ridge.mesh = mesh.commit()
	ridge.material_override = style
	add_child(ridge)


func _tree(root: Vector3, height: float, span: float) -> void:
	var tilt := Basis(Vector3.FORWARD, _rng.randf_range(-0.085, 0.083))
	_trunks.append(Transform3D(tilt * Basis.from_scale(Vector3(span, height * 0.89, span)), root + Vector3.UP * height * 0.435))
	for index in range(5):
		var angle := index * 1.73 + _rng.randf_range(-0.32, 0.32)
		var size := height * _rng.randf_range(0.22, 0.45)
		var point := root + Vector3(cos(angle) * size * 0.85, height * (0.69 + index * 0.070), sin(angle) * size * 0.85)
		var shape := Basis(Vector3.UP, angle).scaled(Vector3(size * span, size * 0.84, size * span * 0.91))
		_crowns[_rng.randi_range(0, 3)].append(Transform3D(shape, point))
		if index < 4:
			var fork := root + Vector3.UP * height * (0.55 + index * 0.05)
			var direction := (point - fork).normalized()
			var branch := Basis(Quaternion(Vector3.UP, direction)) * Basis.from_scale(Vector3(span * 0.44, fork.distance_to(point), span * 0.44))
			_trunks.append(Transform3D(branch, (fork + point) / 2.0))


func _batch(label: String, mesh: PrimitiveMesh, surface: Material, poses: Array) -> void:
	mesh = mesh.duplicate() as PrimitiveMesh
	mesh.material = surface
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = poses.size()
	for index in range(poses.size()):
		batch.set_instance_transform(index, poses[index])
	var layer := MultiMeshInstance3D.new()
	layer.name = label
	layer.multimesh = batch
	add_child(layer)


func set_daylight(day: float) -> void:
	if _water != null:
		_water.set_shader_parameter("daylight", day)

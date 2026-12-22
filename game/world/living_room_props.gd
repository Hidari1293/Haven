class_name LivingRoomProps
extends Node3D

const SPEAKERS := [Vector3(-1.55, 0, 2.56), Vector3(1.55, 0, 2.56)]

var _wood := HavenGeometry.surface(Color("624434"), 0.65)
var _cream := HavenGeometry.surface(Color("ede6d3"), 0.56)


func _ready() -> void:
	_tree_corner()
	_cabinets()
	for index in range(SPEAKERS.size()):
		_speaker(SPEAKERS[index], index)
	_bass()
	_drums()


func _prop(label: String, point: Vector3, center: Vector3, bounds: Vector3) -> StaticBody3D:
	var root := StaticBody3D.new()
	root.name = label
	root.position = point
	HavenGeometry.add_collision(root, center, bounds)
	add_child(root)
	return root


func _round(parent: Node3D, label: String, point: Vector3, upper: float, lower: float, height: float, style: Material, tilt := 0.0) -> void:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = upper
	cylinder.bottom_radius = lower
	cylinder.height = height
	cylinder.radial_segments = 24
	var instance := MeshInstance3D.new()
	instance.mesh = cylinder
	instance.material_override = style
	instance.rotation.x = tilt
	HavenGeometry.mount(parent, label, point, instance, Vector3.ZERO)


func _tree_corner() -> void:
	var corner := Vector3(3.18, 0, 5.44)
	var rug := HavenGeometry.surface(Color("813c3d"), 0.98)
	var tree := _prop("ChristmasTree", corner, Vector3(0, 0.65, 0), Vector3(0.91, 1.30, 0.91))
	_round(tree, "HolidayRug", Vector3.UP * 0.011, 1.03, 1.03, 0.018, _cream)
	_round(tree, "HolidayRugPile", Vector3.UP * 0.018, 0.99, 0.99, 0.012, rug)
	_round(tree, "WickerBase", Vector3(0, 0.14, 0), 0.24, 0.20, 0.23, _wood)
	var rng := RandomNumberGenerator.new()
	rng.seed = 60112
	_round(tree, "Fir trunk", Vector3.UP * 1.22, 0.018, 0.06, 2.01, _wood)
	preload("res://world/indoor_foliage.gd").new(7129).evergreen(tree)
	var ornaments := [HavenGeometry.glow(Color("ffbe64"), 3.1), HavenGeometry.surface(Color("a32b22"), 0.21, 0.3), HavenGeometry.surface(Color("e9b666"), 0.26, 0.64)]
	for tier in range(7):
		var height := 0.56 + tier * 0.24
		var width := 0.65 - tier * 0.084
		for branch in range(8):
			var angle := branch * TAU / 8.0 + tier * 0.53
			var radial := Vector3(cos(angle), 0, sin(angle))
			var bauble := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			sphere.radius = 0.034 if branch % 2 == 0 else 0.047
			sphere.height = sphere.radius * 2.0
			sphere.radial_segments = 10
			sphere.rings = 6
			bauble.mesh = sphere
			bauble.material_override = ornaments[1 + (branch + tier) % 2]
			HavenGeometry.mount(tree, "Bauble", Vector3.UP * (height - rng.randf_range(0.06, 0.16)) + radial * (width + 0.028), bauble, Vector3.ZERO)
	var star := PackedVector2Array()
	for point in range(10):
		var angle := PI * 0.5 + point * TAU / 10.0
		star.append(Vector2(cos(angle), sin(angle)) * (0.16 if point % 2 == 0 else 0.066))
	_profile(tree, "Star", star, Vector3(0, 2.28, 0), 0.042, ornaments[0])
	var bulb := SphereMesh.new()
	bulb.radius = 0.010
	bulb.height = 0.020
	bulb.radial_segments = 8
	bulb.rings = 4
	bulb.material = ornaments[0]
	var chain := MultiMesh.new()
	chain.transform_format = MultiMesh.TRANSFORM_3D
	chain.mesh = bulb
	chain.instance_count = 143
	for i in range(chain.instance_count):
		var progress := i / 142.0
		var angle := progress * TAU * 7.0
		var radius := lerpf(0.729, 0.14, progress) + rng.randf_range(-0.03, 0.037)
		var y := 0.51 + progress * 1.63 + 0.057 * sin(angle * 2.0)
		chain.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(cos(angle) * radius, y, sin(angle) * radius)))
	var strand := MultiMeshInstance3D.new()
	strand.multimesh = chain
	strand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tree.add_child(strand)
	for i in range(5):
		var angle := 0.54 + i * 1.07
		var p := corner + Vector3(cos(angle) * 0.70, 0, sin(angle) * 0.72)
		var size := Vector3(0.26 + (i % 3) * 0.044, 0.17 + (i % 2) * 0.11, 0.25)
		var parcel := _prop("Gift%02d" % i, p, Vector3.UP * (size.y * 0.5), size)
		parcel.reparent(tree)
		parcel.rotation.y = angle * 0.37
		var wrap := HavenGeometry.surface([Color("9a3e41"), Color("347060"), Color("c39f70")][i % 3], 0.8)
		HavenGeometry.box(parcel, "Paper", Vector3.UP * (size.y * 0.5), size, wrap)
		HavenGeometry.box(parcel, "Ribbon", Vector3.UP * (size.y + 0.003), Vector3(0.037, 0.012, size.z), _cream)
		HavenGeometry.box(parcel, "RibbonCross", Vector3.UP * (size.y + 0.005), Vector3(size.x, 0.012, 0.037), _cream)


func _cabinets() -> void:
	var joinery := preload("res://world/display_joinery.gd").new()
	for i in range(4):
		var cabinet := _prop("DisplayCabinet%02d" % i, Vector3(-1.13 + i * 0.89, 0, PrototypeRoom.REAR_Z - 0.33), Vector3(0, 0.93, 0), Vector3(0.87, 1.86, 0.47))
		joinery.make_case(get_parent() as PrototypeRoom, cabinet, i)


func _speaker(point: Vector3, index: int) -> void:
	var tower := _prop("FloorSpeaker%d" % index, point, Vector3(0, 0.53, 0), Vector3(0.32, 1.06, 0.36))
	preload("res://world/speaker_design.gd").new().build(tower, "original", Vector3(0.32, 1.06, 0.36))


func _bass() -> void:
	var instrument := _prop("MarcusMillerStyleBass", Vector3(-13.04, 0, 2.27), Vector3(0, 0.49, 0), Vector3(0.43, 0.98, 0.30))
	instrument.set_meta("play_id","MarcusMillerStyleBass")
	instrument.rotation.y = -1.97
	preload("res://world/instrument_workshop.gd").new().bass(instrument)


func _drums() -> void:
	var kit := _prop("DrumKit", Vector3(-12.29, 0, 3.65), Vector3(0, 0.42, 0), Vector3(1.72, 0.84, 1.52))
	kit.rotation.y = -PI / 2.0
	(get_parent() as PrototypeRoom).register_seat(kit, Vector3(0, 1.17, 0.62), -0.33)
	preload("res://world/instrument_workshop.gd").new().drums(kit)


func _profile(parent: Node3D, label: String, outline: PackedVector2Array, point: Vector3, depth: float, material: Material) -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var triangles := Geometry2D.triangulate_polygon(outline)
	for side: float in [-1.0, 1.0]:
		for index in range(0, triangles.size(), 3):
			for corner in ([0, 1, 2] if side < 0.0 else [2, 1, 0]):
				var v := outline[triangles[index + corner]]
				mesh.add_vertex(Vector3(v.x, v.y, side * depth * 0.5))
	for i in range(outline.size()):
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		for v: Vector3 in [Vector3(a.x, a.y, -depth / 2), Vector3(a.x, a.y, depth / 2), Vector3(b.x, b.y, -depth / 2), Vector3(b.x, b.y, -depth / 2), Vector3(a.x, a.y, depth / 2), Vector3(b.x, b.y, depth / 2)]:
			mesh.add_vertex(v)
	mesh.generate_normals()
	var model := MeshInstance3D.new()
	model.mesh = mesh.commit()
	model.material_override = material
	HavenGeometry.mount(parent, label, point, model, Vector3.ZERO)

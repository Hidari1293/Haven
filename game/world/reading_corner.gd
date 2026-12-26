class_name ReadingCorner
extends Node3D

const FURNITURE := {"CornerCoffeeBar": "咖啡边柜", "CornerLibrary": "阅读区书柜", "CornerChair": "焦糖阅读椅", "CornerLamp": "黄铜阅读灯"}
const SPACE := {"CornerCoffeeBar": Vector2(1.62, 0.53), "CornerLibrary": Vector2(1.78, 0.37), "CornerChair": Vector2(0.95, 0.93), "CornerLamp": Vector2(0.30, 0.30)}
const COFFEE_LOWER_SHELF := 1.46
const COFFEE_UPPER_SHELF := 1.73
const COFFEE_SHELF_THICKNESS := 0.042
const COFFEE_BACK_TOP := 1.825

var machine: StaticBody3D
var _coffee: MeshInstance3D
var _pour: MeshInstance3D
var _ready_lens: MeshInstance3D
var brewing: bool:
	get: return machine.get_meta("brewing", false)
var _walnut: Material
var _edge: Material
var _brass: Material
var _ceramic: Material


func build(room: PrototypeRoom) -> void:
	_walnut = room._finish(Color("885233"), 1, 0.59, 0.83)
	_edge = room._finish(Color("b7814c"), 1, 0.61)
	_brass = HavenGeometry.surface(Color("b18a4d"), 0.34, 0.64)
	_ceramic = HavenGeometry.surface(Color("e9dfc8"), 0.27)
	_build_coffee()
	_build_library(room)
	_build_chair(room)
	_build_lamp(room)


func _body(id: String, point: Vector3, yaw: float, height: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = id
	body.position = point
	body.rotation.y = yaw
	var size: Vector2 = SPACE[id]
	HavenGeometry.add_collision(body, Vector3.UP * height * 0.5, Vector3(size.x, height, size.y))
	add_child(body)
	return body


func _build_coffee() -> void:
	var bar := _body("CornerCoffeeBar", Vector3(4.53, 0, 5.44), PI * 0.5, 0.87)
	_build_machine(bar)
	var height := COFFEE_BACK_TOP - 0.87
	HavenGeometry.add_collision(bar, Vector3(0, 0.87 + height * 0.5, 0.204), Vector3(1.548, height, 0.063))
	# The hand-edited cabinet is optional in source-only distributions.
	const MODEL := "res://assets/coffee_bar.glb"
	if ResourceLoader.exists(MODEL):
		var model := (load(MODEL) as PackedScene).instantiate() as Node3D
		# Blender preserves the geometry but drops the procedural wood shaders.
		var books := StandardMaterial3D.new()
		books.vertex_color_use_as_albedo = true
		books.vertex_color_is_srgb = true
		var finishes := {
			model.get_node("Cabinet body").mesh.surface_get_material(0): _walnut,
			model.get_node("Slatted back").mesh.surface_get_material(0): _edge,
			model.get_node("Bound volumes").mesh.surface_get_material(0): books,
		}
		for part: MeshInstance3D in model.get_children():
			part.owner = null
			part.material_override = finishes.get(part.mesh.surface_get_material(0))
			model.remove_child(part)
			bar.add_child(part)
		model.free()
		return
	_build_standard_bar(bar)


func _build_standard_bar(bar: Node3D) -> void:
	var counter := HavenGeometry.surface(Color("3c3932"), 0.52)
	HavenGeometry.box(bar, "Counter", Vector3(0, 0.846, 0), Vector3(1.62, 0.047, 0.53), counter)
	HavenGeometry.box(bar, "Cabinet body", Vector3(0, 0.47, 0.024), Vector3(1.55, 0.71, 0.45), _walnut)
	for x: float in [-0.67, 0.67]:
		for z: float in [-0.18, 0.18]:
			HavenGeometry.box(bar, "Short brass leg", Vector3(x, 0.067, z), Vector3(0.043, 0.134, 0.043), _brass)
	HavenGeometry.box(bar, "Tambour front", Vector3(-0.28, 0.474, -0.226), Vector3(0.93, 0.59, 0.026), _walnut)
	for index in range(22):
		HavenGeometry.box(bar, "Tambour reed", Vector3(-0.72 + 0.0417 * index, 0.474, -0.244), Vector3(0.022, 0.585, 0.014), _edge)
	for index in range(3):
		var height := 0.266 + 0.207 * index
		HavenGeometry.box(bar, "Drawer", Vector3(0.474, height, -0.233), Vector3(0.54, 0.190, 0.037), _walnut)
		HavenGeometry.box(bar, "Brass pull", Vector3(0.474, height + 0.033, -0.263), Vector3(0.24, 0.012, 0.025), _brass)
	for index in range(2):
		var x := 0.05 + 0.14 * index
		var height := 0.17 - 0.036 * index
		_cylinder(bar, "Coffee canister", Vector3(x, 0.870 + height * 0.5, 0.072), 0.055, height, _brass)
		_cylinder(bar, "Wood lid", Vector3(x, 0.876 + height, 0.072), 0.056, 0.018, _edge)
	HavenGeometry.box(bar, "Cup tray", Vector3(0.48, 0.884, 0.065), Vector3(0.32, 0.026, 0.25), _edge)
	for x: float in [0.40, 0.55]:
		_cup(bar, Vector3(x, 0.898, 0.065))
	_build_coffee_shelves(bar)


func _build_coffee_shelves(bar: Node3D) -> void:
	var shadow := HavenGeometry.surface(Color("42352b"), 0.95)
	const COUNTER_TOP := 0.87
	var height := COFFEE_BACK_TOP - COUNTER_TOP
	var middle := (COUNTER_TOP + COFFEE_BACK_TOP) * 0.5
	HavenGeometry.box(bar, "Coffee hutch back", Vector3(0, middle, 0.220), Vector3(1.548, height, 0.039), shadow)
	for index in range(26):
		var x := -0.726 + index * 0.0581
		HavenGeometry.box(bar, "Slatted back", Vector3(x, middle, 0.187), Vector3(0.024, height, 0.023), _edge)
	var shelf_size := Vector3(1.22, COFFEE_SHELF_THICKNESS, 0.261)
	HavenGeometry.box(bar, "Lower coffee shelf", Vector3(-0.075, COFFEE_LOWER_SHELF, 0.070), shelf_size, _walnut)
	HavenGeometry.box(bar, "Upper coffee shelf", Vector3(0.11, COFFEE_UPPER_SHELF, 0.070), shelf_size, _walnut)
	var lower_surface := COFFEE_LOWER_SHELF + COFFEE_SHELF_THICKNESS * 0.5
	var upper_surface := COFFEE_UPPER_SHELF + COFFEE_SHELF_THICKNESS * 0.5
	var amber := HavenGeometry.surface(Color("806042"), 0.46)
	preload("res://world/reading_books.gd").new().coffee(bar, lower_surface)
	_vessel(bar, Vector3(-0.131, lower_surface, 0.057), 0.074, 0.162)
	_vessel(bar, Vector3(0.04, lower_surface, 0.057), 0.054, 0.127)
	_cup(bar, Vector3(-0.25, upper_surface, 0.054))
	_cup(bar, Vector3(-0.06, upper_surface, 0.054))
	var pottery := _cylinder(bar, "Stoneware jar", Vector3(0.467, upper_surface + 0.043, 0.063), 0.060, 0.086, amber)
	(pottery.mesh as CylinderMesh).top_radius = 0.046
	_cylinder(bar, "Jar lid", Vector3(0.467, upper_surface + 0.09, 0.063), 0.051, 0.012, _walnut)


func _vessel(host: Node3D, bottom: Vector3, radius: float, height: float) -> void:
	FurnitureCatalog._round(host, "Stoneware foot", bottom + Vector3.UP * 0.009, radius * 0.77, radius * 0.69, 0.018, _ceramic)
	FurnitureCatalog._round(host, "Stoneware belly", bottom + Vector3.UP * (height * 0.34 + 0.01), radius, radius * 0.76, height * 0.69, _ceramic)
	FurnitureCatalog._round(host, "Stoneware shoulder", bottom + Vector3.UP * (height * 0.78 + 0.008), radius * 0.54, radius, height * 0.20, _ceramic)
	FurnitureCatalog._round(host, "Stoneware rim", bottom + Vector3.UP * height * 0.948, radius * 0.58, radius * 0.54, height * 0.15, _ceramic)
	_cylinder(host, "Vessel interior", bottom + Vector3.UP * height * 1.026, radius * 0.48, 0.002, _walnut)


func _build_machine(bar: Node3D) -> void:
	machine = StaticBody3D.new()
	machine.name = "EspressoMachine"
	machine.set_meta("espresso", true)
	machine.collision_layer = 2
	machine.position = Vector3(-0.42, 0.87, 0.015)
	bar.add_child(machine)
	HavenGeometry.add_collision(machine, Vector3.UP * 0.18, Vector3(0.42, 0.36, 0.33))
	var steel := HavenGeometry.surface(Color("a4a4a0"), 0.29, 0.69)
	var dark := HavenGeometry.surface(Color("2e3029"), 0.53)
	HavenGeometry.box(machine, "Cream casing", Vector3(0, 0.205, 0.081), Vector3(0.398, 0.37, 0.152), _ceramic)
	HavenGeometry.box(machine, "Cream control brow", Vector3(0, 0.329, -0.018), Vector3(0.398, 0.113, 0.292), _ceramic)
	HavenGeometry.box(machine, "Steel drip tray", Vector3(0, 0.035, -0.026), Vector3(0.399, 0.044, 0.30), steel)
	for x in range(11):
		HavenGeometry.box(machine, "Drip tray groove", Vector3(-0.14 + x * 0.027, 0.058, -0.056), Vector3(0.010, 0.002, 0.15), dark)
	_cylinder(machine, "Espresso group", Vector3(0.026, 0.256, -0.082), 0.058, 0.051, steel)
	_cylinder(machine, "Group gasket", Vector3(0.026, 0.236, -0.082), 0.059, 0.005, dark)
	_cylinder(machine, "Filter basket", Vector3(0.026, 0.225, -0.082), 0.049, 0.019, _brass)
	_cylinder(machine, "Pour spout", Vector3(0.026, 0.207, -0.082), 0.009, 0.021, steel)
	var handle := _cylinder(machine, "Portafilter handle", Vector3(-0.058, 0.229, -0.150), 0.015, 0.144, dark)
	handle.rotation = Vector3(0.0, -0.68, PI * 0.5)
	_cylinder(handle, "Handle cap", Vector3.UP * 0.073, 0.015, 0.008, _brass)
	_cylinder(machine, "Steam wand", Vector3(0.144, 0.204, -0.07), 0.006, 0.16, steel).rotation.z = 0.21
	_cylinder(machine, "Steam grip", Vector3(0.144, 0.204, -0.07), 0.011, 0.047, dark).rotation.z = 0.21
	_cylinder(machine, "Bean hopper", Vector3(0.101, 0.423, 0.061), 0.064, 0.068, dark)
	_cylinder(machine, "Hopper rim", Vector3(0.101, 0.459, 0.061), 0.069, 0.013, steel)
	for x: float in [-0.126, 0.0, 0.126]:
		var control := _cylinder(machine, "Dial", Vector3(x, 0.338, -0.166), 0.016 if x else 0.031, 0.010, _brass)
		control.rotation.x = PI * 0.5
		_cylinder(control, "Enamel dial", Vector3.DOWN * 0.006, 0.026 if x == 0.0 else 0.011, 0.003, _ceramic)
	var needle := HavenGeometry.box(machine, "Pressure needle", Vector3(-0.005, 0.344, -0.175), Vector3(0.002, 0.018, 0.002), dark)
	needle.rotation.z = 0.66
	for i in range(11):
		var theta := -1.84 + 0.368 * i
		var tick := HavenGeometry.box(machine, "Gauge division", Vector3(0.021 * sin(theta), 0.338 + 0.021 * cos(theta), -0.175), Vector3(0.0012, 0.004, 0.002), dark)
		tick.rotation.z = -theta
	_ready_lens = _cylinder(machine, "Status lamp", Vector3(0.160, 0.354, -0.172), 0.006, 0.005, HavenGeometry.glow(Color("9db891"), 0.45))
	_ready_lens.rotation.x = PI * 0.5
	_cup(machine, Vector3(0.026, 0.059, -0.082))
	_coffee = _cylinder(machine, "Espresso", Vector3(0.026, 0.121, -0.082), 0.030, 0.003, HavenGeometry.surface(Color("583220"), 0.29))
	var crema := TorusMesh.new()
	crema.inner_radius = 0.026
	crema.outer_radius = 0.030
	var edge := MeshInstance3D.new()
	edge.mesh = crema
	edge.material_override = HavenGeometry.surface(Color("bb7e48"), 0.36)
	HavenGeometry.mount(_coffee, "Crema", Vector3.UP * 0.001, edge, Vector3.ZERO)
	_coffee.hide()
	_pour = _cylinder(machine, "Extraction", Vector3(0.026, 0.16, -0.082), 0.002, 0.084, HavenGeometry.surface(Color("9f5428"), 0.18))
	_pour.hide()


func reset_machine(unit: StaticBody3D) -> void:
	unit.set_meta("brewing", false)
	unit.get_node("Extraction").hide()
	unit.get_node("Espresso").hide()
	unit.get_node("Status lamp").material_override = HavenGeometry.glow(Color("9db891"), 0.45)


func brew(unit: StaticBody3D = machine) -> void:
	if unit.get_meta("brewing", false):
		return
	unit.set_meta("brewing", true)
	unit.get_node("Espresso").hide()
	unit.get_node("Status lamp").material_override = HavenGeometry.glow(Color("ffb65f"), 1.2)
	unit.get_node("Extraction").show()
	await get_tree().create_timer(1.98, false).timeout
	if not is_instance_valid(unit):
		return
	unit.get_node("Extraction").hide()
	unit.get_node("Espresso").show()
	await get_tree().create_timer(0.32, false).timeout
	if is_instance_valid(unit):
		unit.get_node("Status lamp").material_override = HavenGeometry.glow(Color("9db891"), 0.45)
		unit.set_meta("brewing", false)


func _build_library(room: PrototypeRoom) -> void:
	var wall := StaticBody3D.new()
	wall.name = "WalnutWall"
	wall.position = Vector3(1.585, 0, 6.70)
	add_child(wall)
	preload("res://world/walnut_library.gd").new().build(room, wall)
	var shelf := _body("CornerLibrary", Vector3(3.49, 0, 6.72), 0, 2.28)
	var green := HavenGeometry.surface(Color("364c49"), 0.69)
	HavenGeometry.box(shelf, "Back", Vector3(0, 1.15, 0.166), Vector3(1.77, 2.23, 0.035), _walnut)
	for x: float in [-0.865, 0.0, 0.865]:
		HavenGeometry.box(shelf, "Walnut upright", Vector3(x, 1.14, 0), Vector3(0.044, 2.27, 0.36), _walnut)
	for level: float in [0.57, 1.07, 1.54, 2.01, 2.27]:
		HavenGeometry.box(shelf, "Shelf", Vector3(0, level, 0), Vector3(1.76, 0.038, 0.36), _walnut)
		HavenGeometry.box(shelf, "Shelf edge", Vector3(0, level, -0.184), Vector3(1.76, 0.026, 0.014), _edge)
	for x: float in [-0.43, 0.43]:
		HavenGeometry.box(shelf, "Lower cabinet", Vector3(x, 0.31, -0.038), Vector3(0.80, 0.46, 0.26), green)
		HavenGeometry.box(shelf, "Pull", Vector3(x - 0.23, 0.446, -0.184), Vector3(0.11, 0.012, 0.027), _brass)
	preload("res://world/reading_books.gd").new().library(shelf)
	_vessel(shelf, Vector3(-0.705, 1.09 + 0.17, -0.027), 0.056, 0.115)
	for x: float in [-0.43, 0.43]:
		for side: float in [-1.0, 1.0]:
			HavenGeometry.box(shelf, "Cabinet stile", Vector3(x + side * 0.38, 0.31, -0.171), Vector3(0.029, 0.45, 0.017), _walnut)
		for y: float in [0.096, 0.519]:
			HavenGeometry.box(shelf, "Cabinet rail", Vector3(x, y, -0.171), Vector3(0.738, 0.027, 0.018), _walnut)


func _build_chair(room: PrototypeRoom) -> void:
	var chair := _body("CornerChair", Vector3(2.80, 0, 3.67), 0.66, 0.89)
	preload("res://world/club_chair.gd").new().build(chair, room, _walnut, _brass)
	room.register_seat(chair, Vector3(0, 1.10, 0.03), -0.07)


func _build_lamp(room: PrototypeRoom) -> void:
	var lamp := _body("CornerLamp", Vector3(2.34, 0, 6.74), 0, 1.71)
	_cylinder(lamp, "Brass base", Vector3.UP * 0.027, 0.15, 0.045, _brass)
	_cylinder(lamp, "Inset walnut", Vector3.UP * 0.054, 0.13, 0.011, _walnut)
	_cylinder(lamp, "Foot collar", Vector3.UP * 0.11, 0.025, 0.12, _brass)
	_cylinder(lamp, "Brass stem", Vector3.UP * 0.79, 0.011, 1.51, _brass)
	# A small turned tray within the lamp's original footprint.
	_cylinder(lamp, "Tea shelf collar", Vector3.UP * 0.496, 0.035, 0.062, _brass)
	_cylinder(lamp, "Tea shelf", Vector3.UP * 0.535, 0.15, 0.022, _walnut)
	_cylinder(lamp, "Tea shelf inlay", Vector3.UP * 0.542, 0.151, 0.003, _brass)
	_cup(lamp, Vector3(0.076, 0.546, -0.027))
	_cylinder(lamp, "Tea surface", Vector3(0.076, 0.607, -0.027), 0.029, 0.002, HavenGeometry.surface(Color("6f3720"), 0.16))
	_cylinder(lamp, "Bakelite switch", Vector3.UP * 1.02, 0.019, 0.092, _walnut)
	_cylinder(lamp, "Pull cord", Vector3(0.073, 1.398, 0), 0.002, 0.218, _brass)
	_cylinder(lamp, "Pull bead", Vector3(0.073, 1.277, 0), 0.008, 0.027, _walnut)
	var shade := _cylinder(lamp, "Linen shade", Vector3(0, 1.59, 0), 0.158, 0.24, _ceramic)
	(shade.mesh as CylinderMesh).top_radius = 0.112
	for top in [false, true]:
		var radius := 0.114 if top else 0.160
		var rim := _cylinder(lamp, "Shade binding", Vector3.UP * (1.709 if top else 1.471), radius, 0.009, _brass)
		(rim.mesh as CylinderMesh).cap_top = false
		(rim.mesh as CylinderMesh).cap_bottom = false
	for part: MeshInstance3D in lamp.find_children("*", "MeshInstance3D", true, false):
		part.layers = 4
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 1.555, -0.03)
	glow.light_cull_mask = 1
	glow.light_size = 0.17
	glow.light_specular = 0.45
	glow.shadow_enabled = true
	glow.light_energy = 0.86
	glow.omni_range = 3.6
	lamp.add_child(glow)
	room.register_placed_light("CornerLamp", glow, shade, lamp, "黄铜阅读灯")
	room.placed_light_labels["CornerLamp"] = "黄铜阅读灯"


func _cylinder(parent: Node3D, label: String, position: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 24
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	return HavenGeometry.mount(parent, label, position, instance, Vector3.ZERO) as MeshInstance3D


func _cup(parent: Node3D, position: Vector3) -> void:
	_cylinder(parent, "Saucer", position + Vector3.UP * 0.006, 0.060, 0.012, _ceramic)
	var cup := MeshInstance3D.new()
	cup.mesh = _cup_mesh()
	cup.material_override = _ceramic
	HavenGeometry.mount(parent, "Espresso cup", position, cup, Vector3.ZERO)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.030
	rim.outer_radius = 0.035
	var lip := MeshInstance3D.new()
	lip.mesh = rim
	lip.material_override = _ceramic
	HavenGeometry.mount(parent, "Cup lip", position + Vector3.UP * 0.069, lip, Vector3.ZERO)
	var grip := TorusMesh.new()
	grip.inner_radius = 0.014
	grip.outer_radius = 0.021
	var handle := MeshInstance3D.new()
	handle.mesh = grip
	handle.rotation.x = PI * 0.5
	handle.material_override = _ceramic
	HavenGeometry.mount(parent, "Cup handle", position + Vector3(0.038, 0.041, 0), handle, Vector3.ZERO)


func _cup_mesh() -> ArrayMesh:
	const PROFILE := [Vector2(0.018, 0.012), Vector2(0.022, 0.014), Vector2(0.028, 0.022),
		Vector2(0.033, 0.041), Vector2(0.034, 0.069), Vector2(0.030, 0.069),
		Vector2(0.029, 0.041), Vector2(0.025, 0.028), Vector2(0.019, 0.020)]
	var verts := PackedVector3Array()
	var uv := PackedVector2Array()
	for section: Vector2 in PROFILE:
		for i in range(32):
			var axis := Vector2.from_angle(TAU * i / 32) * section.x
			verts.append(Vector3(axis.x, section.y, axis.y))
			uv.append(axis)
	return preload("res://world/bedding.gd")._grid(verts, uv, 32, true)

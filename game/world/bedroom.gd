class_name HavenBedroom
extends Node3D

const RIGHT := 12.95
const LOCAL_RIGHT := RIGHT - PrototypeRoom.BAY
const REAR := 3.77
const DOOR_NEAR := 0.73
const DOOR_FAR := 2.37

var bed: StaticBody3D
var ceiling: StaticBody3D
var glass: ShaderMaterial


func build(room: PrototypeRoom, oak: Material, plaster: Material, ceiling_finish: Material, frame: Material) -> void:
	var width := LOCAL_RIGHT - 4.95
	var depth := REAR - PrototypeRoom.FRONT_Z
	var center := Vector3((LOCAL_RIGHT + 4.95) * 0.5, 0, (PrototypeRoom.FRONT_Z + REAR) * 0.5)
	HavenGeometry.box(self, "Oak floor", center - Vector3.UP * 0.115, Vector3(width, 0.229, depth), oak, true)
	ceiling = HavenGeometry.box(self, "Bedroom ceiling", center + Vector3.UP * 3.36, Vector3(width, 0.22, depth), ceiling_finish, true) as StaticBody3D
	HavenGeometry.box(self, "East wall", Vector3(LOCAL_RIGHT, 1.65, center.z), Vector3(0.18, 3.4, depth), plaster, true)
	HavenGeometry.box(self, "Headboard wall", Vector3(center.x, 1.65, REAR), Vector3(width, 3.4, 0.18), plaster, true)
	var front := PrototypeRoom.FRONT_Z + 0.08
	HavenGeometry.box(self, "Window lower rail", Vector3(center.x, 0.10, front), Vector3(width, 0.19, 0.19), oak)
	HavenGeometry.box(self, "Window upper rail", Vector3(center.x, 3.22, front), Vector3(width, 0.13, 0.19), frame)
	var window := StaticBody3D.new()
	window.position = Vector3(center.x, 1.65, front)
	add_child(window)
	HavenGeometry.add_collision(window, Vector3.ZERO, Vector3(width, 3.4, 0.10))
	glass = ShaderMaterial.new()
	glass.shader = preload("res://assets/materials/window_glass.gdshader")
	for index in range(3):
		var pane := MeshInstance3D.new()
		var shape := QuadMesh.new()
		shape.size = Vector2(width / 3.0 - 0.045, 3.01)
		pane.mesh = shape
		pane.material_override = glass
		pane.layers = 2
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pane.set_instance_shader_parameter("pane_seed", 6.0 + 2.3 * index)
		HavenGeometry.mount(window, "Bedroom glass", Vector3((index - 1) * width / 3.0, 0.02, 0), pane, Vector3.ZERO)
	for offset: float in [-0.5, -0.167, 0.167, 0.5]:
		HavenGeometry.box(window, "Mullion", Vector3(width * offset, 0.02, 0), Vector3(0.065, 3.13, 0.13), frame)
	var curtain := room._finish(Color("c2af96"), 2, 0.98, 1.3)
	for side: float in [-1.0, 1.0]:
		for pleat in range(6):
			var x := center.x + side * (width * 0.5 - 0.095 - pleat * 0.052)
			HavenGeometry.box(self, "Linen curtain pleat", Vector3(x, 1.62, front + 0.12 + 0.035 * (pleat % 2)), Vector3(0.066, 2.97, 0.09), curtain)
	var rug := StaticBody3D.new()
	rug.name = "BedroomRug"
	rug.position = Vector3(8.73, 0.009, -0.91)
	add_child(rug)
	HavenGeometry.add_collision(rug, Vector3.ZERO, Vector3(2.76, 0.012, 3.0))
	rug.collision_layer = 2
	rug.collision_mask = 0
	var pile := MeshInstance3D.new()
	var carpet := PlaneMesh.new()
	carpet.size = Vector2(2.76, 3.0)
	pile.mesh = carpet
	var rug_finish := ShaderMaterial.new()
	rug_finish.shader = preload("res://assets/materials/bedroom_rug.gdshader")
	pile.material_override = rug_finish
	rug.add_child(pile)
	_bed(room, oak)
	_bedside(room, oak)
	_headboard_decor(oak)
	_fitted_furniture(room)
	var bench := StaticBody3D.new()
	bench.name = "BedroomBench"
	bench.position = Vector3(9.16, 0.22, 0.58)
	add_child(bench)
	HavenGeometry.add_collision(bench, Vector3.ZERO, Vector3(1.55, 0.44, 0.50))
	_soft(bench, "Bench cushion", Vector3(0, 0.12, 0), Vector3(1.49, 0.32, 0.47), Color("b09876"))
	HavenGeometry.box(bench, "Recessed walnut plinth", Vector3(0, -0.123, 0), Vector3(1.28, 0.124, 0.36), oak)
	var books := HavenGeometry.surface(Color("6c5140"), 0.86)
	HavenGeometry.box(bench, "Evening book", Vector3(-0.48, 0.296, 0), Vector3(0.22, 0.032, 0.16), books)


func _fitted_furniture(room: PrototypeRoom) -> void:
	var desk := _furnish(room, "BedroomDesk", "vanity", Vector3(5.58, 0, -1.83), PI * 0.5)
	var coffee := HavenGeometry.surface(Color("715746"), 0.8)
	var shade := HavenGeometry.surface(Color("d4c4ae"), 0.9)
	HavenGeometry.box(desk, "Closed notebook", Vector3(-0.25, 0.774, 0.014), Vector3(0.26, 0.034, 0.18), coffee)
	HavenGeometry.box(desk, "Paper edges", Vector3(-0.25, 0.774, 0.015), Vector3(0.246, 0.021, 0.184), shade)
	var mirror := FurnitureCatalog._round(desk, "Round bronze mirror frame", Vector3(0.03, 1.110, 0.231), 0.254, 0.254, 0.026, HavenGeometry.surface(Color("93714d"), 0.36, 0.64))
	mirror.rotation.x = PI * 0.5
	var glass_face := FurnitureCatalog._round(desk, "Smoked mirror face", Vector3(0.03, 1.110, 0.213), 0.232, 0.232, 0.011, HavenGeometry.surface(Color("a9b4ac"), 0.22, 0.29))
	glass_face.rotation.x = PI * 0.5
	HavenGeometry.box(desk, "Mirror foot", Vector3(0.03, 0.792, 0.202), Vector3(0.172, 0.039, 0.096), coffee)
	HavenGeometry.box(desk, "Mirror stem", Vector3(0.03, 0.86, 0.227), Vector3(0.020, 0.117, 0.023), coffee)
	var brass := HavenGeometry.surface(Color("94714b"), 0.40, 0.55)
	FurnitureCatalog._round(desk, "Jewelry tray", Vector3(0.43, 0.780, -0.003), 0.081, 0.078, 0.021, brass)
	FurnitureCatalog._round(desk, "Amber bottle", Vector3(0.47, 0.826, 0.019), 0.026, 0.034, 0.081, room._finish(Color("8d674c"), 3, 0.53))
	FurnitureCatalog._round(desk, "Perfume lid", Vector3(0.47, 0.88, 0.019), 0.018, 0.018, 0.028, brass)
	_furnish(room, "BedroomChair", "boucle_chair", Vector3(6.43, 0, -1.71), PI * 0.5)
	_furnish(room, "BedroomReadingLamp", "globe_lamp", Vector3(6.18, 0, -2.62))
	room.placed_light_labels["BedroomReadingLamp"] = "卧室阅读灯"
	var cabinet := _furnish(room, "BedroomBookcase", "woven_dresser", Vector3(5.70, 0, 3.24), PI)
	for i in range(4):
		var book := HavenGeometry.surface([Color("815c44"), Color("58665c"), Color("aa8764"), Color("7b5e52")][i])
		HavenGeometry.box(cabinet, "Reading collection", Vector3(-0.31 + i * 0.066, 0.55, -0.02), Vector3(0.052, 0.22 + 0.026 * (i % 2), 0.16), book)
	var chalk := room._finish(Color("cfc1ab"), 3, 0.56)
	FurnitureCatalog._round(cabinet, "Stoneware vase", Vector3(0.26, 1.065, 0.04), 0.067, 0.095, 0.19, chalk)
	for i in range(3):
		HavenGeometry.box(cabinet, "Folded linen", Vector3(-0.23, 0.986 + 0.027 * i, 0.01), Vector3(0.26, 0.029, 0.24), room._finish(Color("b0a48c").lightened(0.08 * i), 2, 0.98, 1.5))
	var wardrobe := _furnish(room, "BedroomWardrobe", "wardrobe", Vector3(9.49, 0, 3.27))
	for panel: MeshInstance3D in wardrobe.find_children("Wardrobe door*", "MeshInstance3D", true, false):
		var lacquer := room._finish(Color("cabfa8"), 3, 0.59)
		panel.material_override = lacquer
		panel.set_meta("finish_base", lacquer)
	var plant := _furnish(room, "BedroomPlant", "potted_tree", Vector3(10.04, 0, 1.46))
	plant.rotation.y = 0.38


func _furnish(room: PrototypeRoom, id: String, item: String, point: Vector3, yaw := 0.0) -> StaticBody3D:
	var piece := FurnitureCatalog.build(id, item, room)
	piece.reparent(self)
	piece.position = point
	piece.rotation.y = yaw
	return piece


func _headboard_decor(oak: Material) -> void:
	var light := OmniLight3D.new()
	light.position = Vector3(9.50, 2.37, 2.2)
	light.light_energy = 0.29
	light.light_color = Color("ffd3a5")
	light.omni_range = 4.0
	add_child(light)
	var paper := HavenGeometry.surface(Color("cfbda3"), 0.98)
	var olive := HavenGeometry.surface(Color("5d6c60"), 0.93)
	var ochre := HavenGeometry.surface(Color("c09162"), 0.92)
	for index in range(3):
		var picture := Node3D.new()
		add_child(picture)
		picture.add_to_group(&"bedroom_prints")
		picture.position = Vector3(LOCAL_RIGHT - 0.111, 1.92 + 0.05 * (index % 2), -1.15 + index * 0.55)
		picture.rotation.y = PI * 0.5
		HavenGeometry.box(picture, "Walnut wall frame", Vector3.ZERO, Vector3(0.37, 0.43, 0.034), oak)
		HavenGeometry.box(picture, "Print paper", Vector3(0, 0, -0.022), Vector3(0.323, 0.38, 0.012), paper)
		var hill := HavenGeometry.box(picture, "Print hillside", Vector3(-0.042, -0.079, -0.031), Vector3(0.193, 0.14, 0.007), olive)
		hill.rotation.z = 0.19 + 0.16 * index
		HavenGeometry.box(picture, "Print sun", Vector3(0.073, 0.071 - index * 0.022, -0.035), Vector3(0.062, 0.058, 0.007), ochre)


func _bed(room: PrototypeRoom, oak: Material) -> void:
	bed = StaticBody3D.new()
	bed.name = "Bed"
	bed.position = Vector3(9.13, 0, -1.10)
	bed.rotation.y = PI
	add_child(bed)
	HavenGeometry.add_collision(bed, Vector3(0, 0.35, 0.02), Vector3(1.83, 0.70, 2.18))
	HavenGeometry.add_collision(bed, Vector3(0, 0.65, 1.13), Vector3(1.94, 1.3, 0.14))
	HavenGeometry.box(bed, "Recessed platform", Vector3(0, 0.089, 0), Vector3(1.63, 0.166, 2.05), oak)
	HavenGeometry.box(bed, "Solid oak frame", Vector3(0, 0.189, 0), Vector3(1.87, 0.093, 2.19), oak)
	_soft(bed, "Upholstered platform", Vector3(0, 0.296, 0.008), Vector3(1.88, 0.209, 2.18), Color("c4ae91"))
	HavenGeometry.box(bed, "Headboard backing", Vector3(0, 0.74, 1.12), Vector3(1.94, 1.42, 0.063), oak)
	var batten := HavenGeometry.surface(Color("a4825d"), 0.69)
	for index in range(34):
		HavenGeometry.box(bed, "Fluted oak", Vector3(-0.929 + 0.0563 * index, 0.79, 1.078), Vector3(0.031, 1.30, 0.036), batten)
	HavenGeometry.box(bed, "Warm cove", Vector3(0, 1.425, 1.071), Vector3(1.85, 0.017, 0.017), HavenGeometry.glow(Color("e6bc80"), 0.43))
	for index in range(6):
		_soft(bed, "Padded headboard %d" % index, Vector3((index - 2.5) * 0.311, 0.80, 1.001), Vector3(0.303, 0.57, 0.144), Color("dccaab"))
	_soft(bed, "Mattress", Vector3(0, 0.47, 0), Vector3(1.80, 0.34, 2.13), Color("e5d8c3"))
	_soft(bed, "Duvet", Vector3.ZERO, Vector3(2.410, 0.10, 1.897), Color("e1d0b5"))
	_soft(bed, "Sage throw", Vector3.ZERO, Vector3(2.548, 0.024, 0.57), Color("776d58"))
	var fringe := MeshInstance3D.new()
	fringe.mesh = preload("res://world/bedding.gd").fringe()
	fringe.material_override = HavenGeometry.surface(Color("aa9a78"), 0.96)
	HavenGeometry.mount(bed, "Throw fringe", Vector3.ZERO, fringe, Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		var pillow := _soft(bed, "Pillow", Vector3(side * 0.414, 0.762, 0.747), Vector3(0.77, 0.242, 0.48), Color("efe4d1"))
		pillow.rotation = Vector3(-0.50 + 0.10 * side, -0.049 * side, 0.027)
		var cushion := _soft(bed, "Accent cushion", Vector3(side * 0.350, 0.837, 0.433), Vector3(0.53, 0.191, 0.359), Color("a56b45") if side > 0.0 else Color("cfac6c"))
		cushion.rotation = Vector3(-0.79 + 0.14 * side, 0.17 * side, 0.147 * side)
	var lumbar := _soft(bed, "Lumbar cushion", Vector3(-0.051, 0.829, 0.225), Vector3(0.552, 0.176, 0.258), Color("ded0b2"))
	lumbar.rotation = Vector3(-0.534, 0.201, -0.051)
	room.register_seat(bed, Vector3(0.36, 0.99, 0.73), 0.55)


func _bedside(room: PrototypeRoom, oak: Material) -> void:
	var table := StaticBody3D.new()
	table.name = "BedroomNightstand"
	table.position = Vector3(7.64, 0.28, -2.10)
	add_child(table)
	HavenGeometry.add_collision(table, Vector3.ZERO, Vector3(0.53, 0.56, 0.50))
	var pearl := room._finish(Color("d5c0a2"), 3, 0.56)
	var brass := HavenGeometry.surface(Color("7a5c3f"), 0.42, 0.56)
	FurnitureCatalog._round(table, "Stone pedestal", Vector3(0, -0.04, 0), 0.15, 0.20, 0.445, pearl)
	FurnitureCatalog._round(table, "Round stone top", Vector3(0, 0.244, 0), 0.251, 0.251, 0.054, pearl)
	FurnitureCatalog._round(table, "Brass pendant canopy", Vector3(0, 2.95, 0.06), 0.069, 0.069, 0.035, brass)
	FurnitureCatalog._round(table, "Pendant cable", Vector3(0, 1.99, 0.06), 0.006, 0.006, 1.88, brass)
	var light := OmniLight3D.new()
	light.position = Vector3(0, 1.02, 0.06)
	light.light_energy = 0.70
	light.omni_range = 4.1
	table.add_child(light)
	var shade := FurnitureCatalog._round(table, "Opal pendant", Vector3(0, 0.995, 0.06), 0.145, 0.125, 0.17, pearl)
	for band in range(3):
		var rim := TorusMesh.new()
		rim.inner_radius = 0.123
		rim.outer_radius = 0.143
		var collar := MeshInstance3D.new()
		collar.mesh = rim
		collar.material_override = HavenGeometry.glow(Color("e7ca99"), 0.18)
		HavenGeometry.mount(table, "Pendant rib", Vector3(0, 0.946 + 0.053 * band, 0.06), collar, Vector3.ZERO)
	FurnitureCatalog._round(table, "Bedside ceramic", Vector3(0.075, 0.354, 0.034), 0.051, 0.063, 0.158, room._finish(Color("90775d"), 3, 0.69))
	room.register_placed_light("bedside", light, shade, table, "床头灯")
	room.placed_light_labels["bedside"] = "床头灯"


func _soft(parent: Node3D, label: String, center: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	const Bedding := preload("res://world/bedding.gd")
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/materials/bedding.gdshader")
	material.set_shader_parameter("cloth", color)
	material.set_shader_parameter("box_size", size)
	material.set_shader_parameter("check_pattern", 0.084 if label in ["Duvet", "Pillow"] else 0.0)
	var cushion := MeshInstance3D.new()
	if label in ["Duvet", "Sage throw"]:
		cushion.mesh = Bedding.blanket(label == "Sage throw")
		material.set_shader_parameter("weave", 2 if label == "Sage throw" else 1)
		cushion.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	elif label in ["Pillow", "Accent cushion", "Lumbar cushion"]:
		cushion.mesh = Bedding.pillow(size, center.x * 5.0 + center.z)
		material.set_shader_parameter("weave", 3 if label == "Accent cushion" and center.x > 0 else 1)
	else:
		var padded := BoxMesh.new()
		padded.size = size
		cushion.mesh = padded
	cushion.material_override = material
	if label in ["Duvet", "Sage throw", "Bench cushion"]:
		cushion.set_meta("finish_base", material)
	HavenGeometry.mount(parent, label, center, cushion, Vector3.ZERO)
	return cushion

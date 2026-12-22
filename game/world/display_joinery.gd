extends RefCounted

const Collection := preload("res://world/collected_objects.gd")
const Foliage := preload("res://world/indoor_foliage.gd")
const LEVELS := [0.584, 1.084, 1.484]
var _brass := HavenGeometry.surface(Color("b48a5b"), 0.34, 0.61)
var _ebony := HavenGeometry.surface(Color("302d29"), 0.47)
var _paper := HavenGeometry.surface(Color("dfcdab"), 0.92)


func make_case(room: PrototypeRoom, cab: StaticBody3D, index: int) -> void:
	var veneer := room._finish(Color("82553b"), 1, 0.46)
	var trim := room._finish(Color("a6754b"), 1, 0.48)
	var lining := room._finish(Color("614933"), 1, 0.68)
	var front := room._finish(Color("3d4b43"), 3, 0.45)
	HavenGeometry.box(cab, "Recessed plinth", Vector3(0, 0.053, 0.015), Vector3(0.773, 0.106, 0.351), _ebony)
	HavenGeometry.box(cab, "Bookmatched panel", Vector3(0, 0.96, 0.207), Vector3(0.864, 1.8, 0.036), lining)
	for side: float in [-1.0, 1.0]:
		HavenGeometry.box(cab, "Upright", Vector3(side * 0.406, 0.96, 0), Vector3(0.052, 1.80, 0.46), veneer)
		HavenGeometry.box(cab, "Front stile", Vector3(side * 0.406, 0.96, -0.23), Vector3(0.034, 1.77, 0.012), trim)
		var door := HavenGeometry.box(cab, "Lacquered door", Vector3(side * 0.19, 0.34, -0.20), Vector3(0.375, 0.389, 0.043), front)
		door.set_meta("finish_base", front)
		HavenGeometry.box(cab, "Raised panel", Vector3(side * 0.19, 0.34, -0.223), Vector3(0.31, 0.32, 0.009), front).set_meta("finish_base", front)
		for h: float in [0.39, 0.47]:
			HavenGeometry.box(cab, "Handle foot", Vector3(side * 0.065, h, -0.243), Vector3(0.012, 0.013, 0.035), _brass)
		FurnitureCatalog._round(cab, "Brushed pull", Vector3(side * 0.065, 0.43, -0.261), 0.006, 0.006, 0.114, _brass)
	for y: float in [0.12, 0.56, 1.06, 1.46, 1.84]:
		HavenGeometry.box(cab, "Shelf", Vector3(0, y, 0), Vector3(0.774, 0.047, 0.45), veneer)
		HavenGeometry.box(cab, "Lipped edge", Vector3(0, y, -0.224), Vector3(0.77, 0.027, 0.014), trim)
		if y > 1.0:
			HavenGeometry.box(cab, "Recessed track", Vector3(0, y - 0.026, -0.202), Vector3(0.741, 0.006, 0.029), _ebony)
	HavenGeometry.box(cab, "Crown", Vector3(0, 1.874, 0), Vector3(0.876, 0.022, 0.47), trim)
	if index in [0, 3]:
		Foliage.new(304 + index).vine(cab, Vector3(-0.25 if index == 0 else 0.24, 1.886, -0.094), 0.20, 0.53, 0.0)
	if index == 2:
		_print(cab, Vector3(0.005, 1.886, 0.067), 0.37, 1)
		_vase(cab, Vector3(0.26, 1.886, 0.04), 1.0, Color("7b846c"))
	for row in range(3):
		var holder := Node3D.new()
		holder.name = "Collection%d" % row
		holder.position.y = LEVELS[row]
		cab.add_child(holder)
		_fill(holder, row * 4 + index)
	# The room registers each strip independently, including duplicated cabinets.
	var switch := StaticBody3D.new()
	switch.name = "Cabinet dimmer"
	switch.position = Vector3(0.401, 1.465, -0.251)
	switch.collision_layer = 2
	switch.collision_mask = 0
	cab.add_child(switch)
	HavenGeometry.add_collision(switch, Vector3.ZERO, Vector3(0.10, 0.14, 0.072))
	FurnitureCatalog._round(switch, "Push switch", Vector3.ZERO, 0.014, 0.014, 0.024, _brass).rotation.x = PI * 0.5
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 1.36, -0.285)
	glow.omni_range = 1.07
	glow.light_energy = 0.178
	glow.light_specular = 0.34
	cab.add_child(glow)
	var strip := HavenGeometry.box(cab, "Gallery strip", Vector3(0, 1.427, -0.215), Vector3(0.738, 0.009, 0.016), _brass) as MeshInstance3D
	for offset: float in [-0.40, 0.38]:
		var repeat := HavenGeometry.box(strip, "Linked strip", Vector3(0, offset, 0), Vector3(0.738, 0.009, 0.016), _brass)
		repeat.set_meta("linked_diffuser", true)
	var key := "case_%d" % index
	var label := "收藏柜 %d" % (index + 1)
	room.register_placed_light(key, glow, strip, switch, label)
	room.placed_light_labels[key] = label


func _fill(parent: Node3D, index: int) -> void:
	var set := Collection.new(index)
	match index:
		0, 2, 5, 8, 11:
			var left := -0.36 if index % 2 == 0 else -0.068
			set.volumes(left, 0.38, -0.159, 0.285, true)
			set.stack(Vector3(0.20 if left < -0.10 else -0.226, 0, 0.003), 3 + index % 3)
		1, 10:
			_print(parent, Vector3(0.12, 0, 0.083), 0.277, index % 3)
			_vase(parent, Vector3(-0.19, 0, -0.037), 1.02, Color("718477"))
			_vase(parent, Vector3(-0.041, 0, -0.103), 0.64, Color("d2b08c"))
			return
		3:
			# The existing movable camera occupies the centre of this shelf.
			set.volumes(-0.353, 0.20, -0.11, 0.225)
		4:
			set.miniature_train()
		6:
			set.stack(Vector3(-0.172, 0, -0.03), 5)
			_vase(parent, Vector3(0.213, 0, 0.012), 1.1, Color("cbbba0"))
		7, 9:
			_print(parent, Vector3(-0.162, 0, 0.038), 0.25, index % 3)
			set.volumes(0.072, 0.279, -0.145, 0.271)
	set.mount(parent, "Handbound volumes" if index != 4 else "Local train")


func _print(parent: Node3D, point: Vector3, h: float, variant: int) -> void:
	var holder := Node3D.new()
	parent.add_child(holder)
	holder.position = point
	holder.rotation.x = 0.10
	HavenGeometry.box(holder, "Easel frame", Vector3.UP * h * 0.5, Vector3(h * 1.10, h, 0.031), _ebony)
	HavenGeometry.box(holder, "Paper", Vector3(0, h * 0.5, -0.016), Vector3(h * 1.02, h * 0.917, 0.004), _paper)
	var art := MeshInstance3D.new()
	var paper := QuadMesh.new()
	paper.size = Vector2(h * 0.874, h * 0.741)
	art.mesh = paper
	art.rotation.y = PI
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://assets/materials/woodcut.gdshader")
	ink.set_shader_parameter("plate", variant)
	art.material_override = ink
	HavenGeometry.mount(holder, "Ink wash", Vector3(0, h * 0.512, -0.019), art, Vector3.ZERO)


func _vase(parent: Node3D, base: Vector3, scale: float, tint: Color) -> void:
	var glaze := HavenGeometry.surface(tint, 0.31)
	var shape := [Vector2(0.048, 0), Vector2(0.067, 0.025), Vector2(0.08, 0.089), Vector2(0.077, 0.13), Vector2(0.061, 0.16), Vector2(0.028, 0.185), Vector2(0.025, 0.232), Vector2(0.031, 0.237)]
	for i in range(1, shape.size()):
		var a: Vector2 = shape[i - 1] * scale
		var b: Vector2 = shape[i] * scale
		var piece := FurnitureCatalog._round(parent, "Stoneware", base + Vector3.UP * (a.y + b.y) * 0.5, b.x, a.x, b.y-a.y, glaze)
		(piece.mesh as CylinderMesh).cap_top = false
		(piece.mesh as CylinderMesh).cap_bottom = false
	FurnitureCatalog._round(parent, "Glazed mouth", base + Vector3.UP * 0.228 * scale, 0.024 * scale, 0.022 * scale, 0.003, _ebony)


func enrich_library(bookcase: StaticBody3D) -> void:
	var rack := Node3D.new()
	bookcase.add_child(rack)
	rack.rotation.y = -PI / 2.0
	# Dimensions are measured in the original Blender shelf's local frame.
	var rows := Collection.new(100)
	rows.volumes(0.429, 0.38, -0.15, 0.255)
	rows.mount(rack, "Travel journals", Vector3.UP * 0.6875)
	_print(rack, Vector3(0.305, 1.678, 0.02), 0.281, 1)
	_vase(rack, Vector3(0.16, 2.138, -0.022), 0.86, Color("557770"))
	for x: float in [-0.89, 0.89]:
		HavenGeometry.box(rack, "Upright inlay", Vector3(x, 1.315, -0.195), Vector3(0.011, 2.27, 0.009), _brass)
	HavenGeometry.box(rack, "Walnut toe kick", Vector3(0, 0.078, 0.018), Vector3(1.723, 0.154, 0.364), _ebony)
	for y: float in [0.637, 1.13, 2.088, 2.419]:
		var trim := HavenGeometry.box(rack, "Bookcase light channel", Vector3(0, y, -0.204), Vector3(1.73, 0.013, 0.026), _brass)
		trim.reparent(bookcase.get_node("ShelfWarmLine"))
		trim.set_meta("linked_diffuser", true)

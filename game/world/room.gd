class_name PrototypeRoom
extends Node3D

signal speaker_added(body: StaticBody3D)
signal speaker_removed(body: StaticBody3D)

const SEAT_EYE := Vector3(-1.007, 1.08, 0.88)
const CLOUD_RUNS := [Rect2(-1.763,-0.746,4.663,1.42), Rect2(-1.972,-1.712,1.798,1.20)]
const SPAWN := Vector3(1.45, 0.02, 5.65)
const SPAWN_YAW := 0.21
const BAY := 2.4
const WIDTH := 12.4 + BAY
const FRONT_Z := -3.1
const REAR_Z := 7.1
const DEPTH := REAR_Z - FRONT_Z
const CENTER_Z := (REAR_Z + FRONT_Z) * 0.5
const INTERIOR := preload("res://assets/materials/interior.gdshader")

var seat: StaticBody3D
var seats: Dictionary[String, Marker3D] = {}
var desk: StaticBody3D
var record_cabinet: StaticBody3D
var bookcase: StaticBody3D
var lamp_handle: StaticBody3D
var window_handle: StaticBody3D
var curtain_handle: StaticBody3D
var record_handle: StaticBody3D
var lamp: OmniLight3D
var chime: AudioStreamPlayer3D
var sofa_imported := false
var furnishings_imported := false
var props: LivingRoomProps
var music_room := preload("res://world/music_studio.gd").new()
var bedroom: HavenBedroom
var reading_corner: ReadingCorner
var window_open := false
var curtains_closed := false
var lights: Dictionary = {}
var placed_light_labels: Dictionary[String, String] = {}
var schedules: Dictionary = {}
var saved_lighting: Dictionary = {}
var _lamp_lens: MeshInstance3D
var _sliding_pane: Node3D
var _window_motion: Tween
var _curtains: Array[Node3D] = []
var _curtain_motion: Tween
var _record: Node3D
var _record_playing := false
var _fixtures: Dictionary = {}
var _schedule_edges: Dictionary = {}
var _daylight_fill: OmniLight3D
var _upholstery_fill: OmniLight3D
var _glass: ShaderMaterial


func _ready() -> void:
	var oak := _finish(Color("af7b52"), 1, 0.60)
	var frame := HavenGeometry.surface(Color("272e33"), 0.49, 0.28)
	var plaster := _finish(Color("b4a18a"), 3, 0.87)
	var ceiling := _finish(Color("988979"), 3, 0.9)
	var floor_finish := _finish(Color("986c50"), 0, 0.365)
	HavenGeometry.box(self, "WideOakPlanks", Vector3(0, -0.115, CENTER_Z), Vector3(WIDTH, 0.229, DEPTH), floor_finish, true)
	HavenGeometry.box(self, "Ceiling", Vector3(0, 3.36, CENTER_Z), Vector3(WIDTH, 0.22, DEPTH), ceiling, true)
	music_room.position.x = -2.4
	add_child(music_room)
	music_room.build(self, floor_finish, plaster, oak)
	for segment: Vector2 in [Vector2(FRONT_Z, HavenBedroom.DOOR_NEAR), Vector2(HavenBedroom.DOOR_FAR, REAR_Z)]:
		var middle := (segment.x + segment.y) * 0.5
		HavenGeometry.box(self, "Bedroom partition", Vector3(7.35, 1.65, middle), Vector3(0.2, 3.4, segment.y - segment.x), plaster, true)
		HavenGeometry.box(self, "East skirting", Vector3(7.22, 0.063, middle), Vector3(0.035, 0.12, segment.y - segment.x), oak)
	var doorway := (HavenBedroom.DOOR_NEAR + HavenBedroom.DOOR_FAR) * 0.5
	HavenGeometry.box(self, "Bedroom lintel", Vector3(7.35, 2.81, doorway), Vector3(0.2, 1.09, 1.64), plaster, true)
	for end: float in [HavenBedroom.DOOR_NEAR, HavenBedroom.DOOR_FAR]:
		HavenGeometry.box(self, "Door jamb", Vector3(7.35, 1.14, end), Vector3(0.30, 2.28, 0.075), oak)
	HavenGeometry.box(self, "Door casing", Vector3(7.35, 2.28, doorway), Vector3(0.30, 0.085, 1.71), oak)
	HavenGeometry.box(self, "Oak threshold", Vector3(7.35, -0.04, doorway), Vector3(0.35, 0.08, 1.64), oak, true)
	HavenGeometry.box(self, "EntryWall", Vector3(0, 1.65, REAR_Z), Vector3(WIDTH, 3.4, 0.18), plaster, true)
	HavenGeometry.box(self, "EntrySkirting", Vector3(0, 0.063, REAR_Z - 0.122), Vector3(WIDTH, 0.12, 0.035), oak)
	HavenGeometry.box(self, "EntryDoor", Vector3(-2.98, 1.12, REAR_Z - 0.112), Vector3(1.02, 2.24, 0.035), _finish(Color("755841"), 1, 0.74))
	HavenGeometry.box(self, "EntryPull", Vector3(-2.65, 1.02, REAR_Z - 0.151), Vector3(0.13, 0.030, 0.052), frame)
	_window(frame, oak)
	var rug := HavenGeometry.box(self, "LivingRoomRug", Vector3(-0.53, 0.003, 0.19), Vector3(6.12, 0.009, 4.12), _finish(Color("81765f"), 2, 0.95, 1.4), true) as StaticBody3D
	rug.collision_layer = 2
	rug.collision_mask = 0
	HavenGeometry.box(rug, "WovenRug", Vector3(0, 0.005, 0), Vector3(6.01, 0.013, 4.01), _finish(Color("9c8d74"), 4, 0.98, 2.1))
	_add_sofa()
	_add_furnishings()
	_add_lighting(frame)
	preload("res://world/display_joinery.gd").new().enrich_library(bookcase)
	set_light("shelf", true, 1.0, 2800)
	bedroom = HavenBedroom.new()
	bedroom.name = "Bedroom"
	add_child(bedroom)
	bedroom.build(self, floor_finish, plaster, ceiling, frame)
	for child in bedroom.get_children():
		if child is Node3D:
			child.position.x += BAY
	bookcase.position.x -= 2.4
	record_cabinet.position.x -= 2.4
	props = LivingRoomProps.new()
	add_child(props)
	reading_corner = ReadingCorner.new()
	reading_corner.name = "ReadingCorner"
	add_child(reading_corner)
	reading_corner.build(self)
	preload("res://world/room_details.gd").new().furnish(self)
	preload("res://world/arc_joinery.gd").new().build(self)
	_add_rear_fill(Vector3(2.92, 2.75, 5.35), Color("ffce9f"), 0.28, 4.1)
	var studio := SpotLight3D.new()
	studio.name = "Instrument wall wash"
	studio.position = Vector3(-10.02, 2.78, 3.65)
	studio.light_energy = 1.36
	studio.spot_range = 5.1
	studio.spot_angle = 48.0
	studio.spot_angle_attenuation = 0.78
	studio.light_specular = 0.26
	studio.light_size = 0.24
	studio.shadow_enabled = true
	studio.shadow_blur = 1.4
	studio.light_color = Color("ffcb91")
	add_child(studio)
	studio.look_at(Vector3(-12.84, 0.91, 3.65))
	_fixtures["gallery"]["wash"] = studio
	var lounge := SpotLight3D.new()
	lounge.name = "Lounge track • soft key"
	lounge.position = Vector3(3.74,2.96,-0.44)
	lounge.spot_range = 7.6
	lounge.spot_angle = 34.0
	lounge.spot_angle_attenuation = 0.94
	lounge.light_size = 0.335
	lounge.light_specular = 0.36
	lounge.shadow_enabled = true
	lounge.shadow_blur = 1.8
	lounge.shadow_bias = 0.039
	add_child(lounge)
	lounge.look_at(Vector3(-0.44,0.28,0.58))
	_fixtures["gallery"]["lounge"] = lounge
	# The bedroom furniture in saved layouts is migrated in HavenHome.
	desk.position = Vector3(6.73,0,4.82)
	desk.rotation.y = PI/2
	var desk_chair := get_node("DeskChair") as Node3D
	desk_chair.position = Vector3(5.73,0,4.82)
	desk_chair.rotation.y = PI/2
	if ResourceLoader.exists("res://assets/window_cafe.glb"):
		preload("res://world/window_cafe.gd").new().build(self)
	set_light("gallery",true,0.78,2800)
	_add_rear_fill(Vector3(0.3, 2.73, 5.59), Color("ffc591"), 0.48, 4.1)


func _add_rear_fill(point: Vector3, tint: Color, energy: float, reach: float) -> void:
	var light := SpotLight3D.new()
	light.name = "RearFill"
	light.position = point
	light.rotation_degrees.x = -90.0
	light.light_color = tint
	light.light_energy = energy
	light.spot_range = reach
	light.spot_angle = 76.0
	add_child(light)


var _hall_mirror: MeshInstance3D
var _hall_mirror_view: SubViewport
var _hall_mirror_eye: Camera3D
var _hall_mirror_delay := 0.0


func init_mirror(face: MeshInstance3D) -> void:
	_hall_mirror = face
	_hall_mirror_view = SubViewport.new()
	_hall_mirror_view.size = Vector2i(294,444)
	_hall_mirror_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_hall_mirror_view)
	_hall_mirror_eye = Camera3D.new()
	_hall_mirror_view.add_child(_hall_mirror_eye)
	face.material_override.set_shader_parameter("view_map",_hall_mirror_view.get_texture())


func _update_mirror(delta: float) -> void:
	_hall_mirror_delay -= delta
	if _hall_mirror==null or _hall_mirror_delay>0 or not _hall_mirror.is_visible_in_tree():
		return
	var eye := get_viewport().get_camera_3d()
	if not eye or not eye.is_position_in_frustum(_hall_mirror.global_position):
		return
	var p := _hall_mirror.to_local(eye.global_position)
	if p.z<0.06 or p.length()>8.5:
		return
	_hall_mirror_eye.global_transform = _hall_mirror.global_transform*Transform3D(Basis(Vector3.UP,PI),Vector3(p.x,p.y,-p.z))
	_hall_mirror_eye.set_frustum(1.48,Vector2(p.x,-p.y),p.z+0.013,128)
	_hall_mirror_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_hall_mirror_delay = 0.066


func _process(delta: float) -> void:
	_update_mirror(delta)
	if _record_playing and _record != null:
		_record.rotate_y(delta * TAU * 0.56)


func _finish(color: Color, pattern: int, roughness: float, grain := 1.0) -> ShaderMaterial:
	var skin := ShaderMaterial.new()
	skin.shader = INTERIOR
	skin.set_shader_parameter("color", color)
	skin.set_shader_parameter("pattern", pattern)
	skin.set_shader_parameter("roughness", roughness)
	skin.set_shader_parameter("grain", grain)
	return skin


func _window(frame: StandardMaterial3D, oak: ShaderMaterial) -> void:
	var window := StaticBody3D.new()
	window.name = "WindowBoundary"
	window.position = Vector3(0,0,-3.08)
	HavenGeometry.add_collision(window, Vector3(0, 1.66, 0), Vector3(14.6, 3.34, 0.10))
	add_child(window)
	for x in [-7.22, -4.82, -2.42, 0.0, 2.42, 4.82, 7.22]:
		HavenGeometry.box(self, "Mullion", Vector3(x, 1.68, -3.005), Vector3(0.055, 3.08, 0.117), frame)
	for height in [0.185, 3.23]:
		HavenGeometry.box(self, "WindowRail", Vector3(0, height, -3.02), Vector3(14.65, 0.10, 0.13), frame)
	HavenGeometry.box(self, "OakSill", Vector3(0, 0.12, -2.98), Vector3(14.62, 0.13, 0.30), oak)
	_glass = ShaderMaterial.new()
	_glass.shader = preload("res://assets/materials/window_glass.gdshader")
	for x: float in [-6.02, -3.62, -1.21, 1.21, 3.62, 6.02]:
		var pane := _quad("Glazing", Vector3(x, 1.704, -3.015), Vector2(2.36, 2.98), _glass)
		pane.layers = 2
		pane.set_instance_shader_parameter("pane_seed", x)
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if x > 1.0 and x < 2.0:
			_sliding_pane = pane
			pane.position.z += 0.022
			for edge: float in [-1.0, 1.0]:
				HavenGeometry.box(pane, "Sliding stile", Vector3(edge * 1.187, 0, 0.016), Vector3(0.036, 3.02, 0.045), frame)
	window_handle = _interaction("WindowHandle", Vector3(0.149, 1.24, -2.90), Vector3(0.45, 0.52, 0.16))
	window_handle.reparent(_sliding_pane)
	HavenGeometry.box(window_handle, "PullMount", Vector3(-0.07, 0, -0.034), Vector3(0.145, 0.053, 0.053), frame)
	HavenGeometry.box(window_handle, "Pull", Vector3.ZERO, Vector3(0.039, 0.23, 0.055), frame)
	curtain_handle = _interaction("CurtainControl", Vector3(-2.40, 1.33, -2.91), Vector3(0.37, 0.56, 0.16))
	HavenGeometry.box(curtain_handle, "Cord", Vector3.ZERO, Vector3(0.016, 0.54, 0.015), oak)
	HavenGeometry.box(curtain_handle, "WoodPull", Vector3(0, -0.28, 0.009), Vector3(0.033, 0.088, 0.023), oak)
	var drape := HavenGeometry.surface(Color("746451"), 0.98)
	drape.cull_mode = BaseMaterial3D.CULL_DISABLED
	for side in [-1.0, 1.0]:
		var pleats := SurfaceTool.new()
		pleats.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(110):
			var x0 := float(i) / 110.0
			var x1 := float(i + 1) / 110.0
			var a := _pleat_point(x0, 0.0, side)
			var b := _pleat_point(x0, 1.0, side)
			var c := _pleat_point(x1, 0.0, side)
			var d := _pleat_point(x1, 1.0, side)
			for point in ([a, b, c, c, b, d] if side > 0.0 else [a, c, b, c, d, b]):
				pleats.add_vertex(point)
		pleats.generate_normals()
		var curtain := MeshInstance3D.new()
		curtain.mesh = pleats.commit()
		curtain.material_override = drape
		curtain.position = Vector3(side * 7.26, 0.15, -2.81)
		curtain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		add_child(curtain)
		_curtains.append(curtain)
	set_curtains(false, false)


func _pleat_point(u: float, height: float, side: float) -> Vector3:
	return Vector3(-side * 7.32 * u, height * 3.09, cos(u * TAU * 19.0 + 0.21 * height) * (0.054 + 0.021 * height))


func _quad(label: String, center: Vector3, size: Vector2, surface: Material) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = mesh
	instance.material_override = surface
	instance.position = center
	add_child(instance)
	return instance


func _interaction(label: String, point: Vector3, size: Vector3) -> StaticBody3D:
	var target := StaticBody3D.new()
	target.name = label
	target.position = point
	target.collision_layer = 2
	target.collision_mask = 0
	HavenGeometry.add_collision(target, Vector3.ZERO, size)
	add_child(target)
	return target


# Sample the actual folded cloth once. The imported upholstery AO predates
# the longer chaise, so its old blanket silhouette cannot be reused.
func _throw_contact(cloth: MeshInstance3D) -> ImageTexture3D:
	const SIZE := Vector3i(80,32,80)
	const ORIGIN := Vector3(-1.36,-0.08,-1.52)
	var occupied := {}
	var vertices: PackedVector3Array = cloth.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for point in vertices:
		occupied[Vector3i((point-ORIGIN)*50.0)] = true
	var pixels := PackedByteArray()
	pixels.resize(SIZE.x*SIZE.y*SIZE.z)
	var kernel := {}
	for z in range(-4,5):
		for y in range(-4,5):
			for x in range(-4,5):
				var step := Vector3i(x,y,z)
				if step.length_squared() <= 16:
					kernel[step] = roundi(255*exp(-step.length_squared()/4.0))
	for center: Vector3i in occupied:
		for step: Vector3i in kernel:
			var p := center+step
			if p.x<0 or p.y<0 or p.z<0 or p.x>=SIZE.x or p.y>=SIZE.y or p.z>=SIZE.z:
				continue
			var i := (p.z*SIZE.y+p.y)*SIZE.x+p.x
			pixels[i] = maxi(pixels[i],kernel[step])
	var slices: Array[Image] = []
	var stride := SIZE.x*SIZE.y
	for z in SIZE.z:
		slices.append(Image.create_from_data(SIZE.x,SIZE.y,false,Image.FORMAT_R8,pixels.slice(z*stride,(z+1)*stride)))
	var volume := ImageTexture3D.new()
	volume.create(Image.FORMAT_R8,SIZE.x,SIZE.y,SIZE.z,false,slices)
	return volume


func _add_sofa() -> void:
	seat = StaticBody3D.new()
	seat.name = "Sofa"
	seat.position = Vector3(-1.007, 0, 0.94)
	HavenGeometry.add_collision(seat, Vector3(0.557, 0.22, 0.01), Vector3(4.501, 0.44, 1.12))
	HavenGeometry.add_collision(seat, Vector3(1.659,0.218,-0.542), Vector3(1.485,0.436,0.226))
	HavenGeometry.add_collision(seat, Vector3(0.557, 0.57, 0.405), Vector3(4.095, 0.38, 0.38))
	add_child(seat)
	register_seat(seat, SEAT_EYE - seat.position)
	var cloud := preload("res://assets/cloud_sofa.glb").instantiate()
	cloud.scale.x = 1.16
	seat.add_child(cloud)
	for part: MeshInstance3D in cloud.find_children("*", "MeshInstance3D", true, false):
		var dye := part.mesh.surface_get_material(0) as StandardMaterial3D
		var boucle := dye.resource_name == "Boucle"
		part.layers = 8
		if part.name == &"Chaise":
			var curved := CollisionShape3D.new()
			curved.shape = part.mesh.create_convex_shape(true,true)
			curved.transform = seat.global_transform.affine_inverse() * part.global_transform
			seat.add_child(curved)
		part.material_override = _finish(dye.albedo_color, 5 if boucle else 6, 0.94, 1.55)
		if part.name in [&"Chestnut_detail",&"Tassel_detail"]:
			part.material_override.set_shader_parameter("chaise_fabric",true)
		if part.name == &"Chaise":
			var cloth := cloud.find_child("Chestnut_detail",true,false) as MeshInstance3D
			if cloth:
				part.material_override.set_shader_parameter("throw_contact",_throw_contact(cloth))
				part.material_override.set_shader_parameter("chaise",true)
		if boucle:
			part.set_meta("finish_base", part.material_override)
	sofa_imported = cloud.find_child("Chaise", true, false) != null
	var contact := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(5.742, 3.11)
	contact.mesh = plane
	var occlusion := ShaderMaterial.new()
	occlusion.shader = preload("res://assets/materials/sofa_contact.gdshader")
	contact.material_override = occlusion
	contact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	HavenGeometry.mount(seat,"Contact shade",Vector3(0.441,0.018,-0.515),contact,Vector3.ZERO)

	var classic := StaticBody3D.new()
	classic.name = "ClassicSofa"
	classic.position = seat.position
	HavenGeometry.add_collision(classic, Vector3(0, 0.34, 0.0), Vector3(2.72, 0.68, 1.06))
	HavenGeometry.add_collision(classic, Vector3(0, 0.78, 0.44), Vector3(2.65, 0.34, 0.25))
	add_child(classic)
	register_seat(classic, SEAT_EYE - seat.position)
	const SOFA := "res://assets/haven_sofa.glb"
	if ResourceLoader.exists(SOFA, "PackedScene"):
		var model := (load(SOFA) as PackedScene).instantiate()
		classic.add_child(model)
		for item in model.find_children("*", "MeshInstance3D", true, false):
			var surface := (item as MeshInstance3D).mesh.surface_get_material(0) as StandardMaterial3D
			if surface != null:
				var wood := "walnut" in surface.resource_name
				(item as MeshInstance3D).material_override = _finish(surface.albedo_color, 1 if wood else 2, 0.62 if wood else 0.91, 1.25)


func _add_furnishings() -> void:
	var coffee := _furniture("CoffeeTable", Vector3(0, 0, -0.75), Vector3(1.81, 0.44, 0.76))
	record_cabinet = _furniture("RecordCabinet", Vector3(-4.135, 0, -1.81), Vector3(1.18, 0.86, 0.67))
	bookcase = _furniture("OriginalBookcase", Vector3(-4.51, 0, 0.84), Vector3(0.49, 2.46, 1.87))
	desk = _furniture("ComputerDesk", Vector3(4.02, 0, -1.25), Vector3(1.43, 0.79, 0.69))
	var chair := _furniture("DeskChair", Vector3(4.03, 0, -0.235), Vector3(0.54, 1.03, 0.50))
	register_seat(chair, Vector3(0, 1.19, -0.02), -0.21)
	const FURNISHINGS := "res://assets/evening_room_furnishings.glb"
	if ResourceLoader.exists(FURNISHINGS, "PackedScene"):
		var furnishings := (load(FURNISHINGS) as PackedScene).instantiate()
		add_child(furnishings)
		var record_disc := furnishings.find_child("record_disc", true, false) as Node3D
		if record_disc != null:
			_record = Node3D.new()
			_record.name = "RecordRotation"
			record_cabinet.add_child(_record)
			_record.global_position = record_disc.global_position
			for item in furnishings.find_children("record_*", "MeshInstance3D", true, false):
				if item.name in [&"record_disc", &"record_label"]:
					item.reparent(_record)
			HavenGeometry.box(_record, "LabelPrint", Vector3(0.028, 0.008, 0), Vector3(0.024, 0.0017, 0.007), HavenGeometry.surface(Color("bb9863")))
		furnishings_imported = true
		for item: MeshInstance3D in furnishings.find_children("*", "MeshInstance3D", true, false):
			var label := String(item.name)
			var point := item.global_position
			if label.begins_with("botanical_foliage") or label.begins_with("plant_stem") or label.begins_with("ceramic_planter") or label.begins_with("planter_"):
				# Foliage vertices in the existing GLB are baked at room coordinates.
				# Use the visible bounds so all parts of a planter share their furniture parent.
				var center := to_local(item.to_global(item.get_aabb().get_center()))
				if center.x > 2.0:
					item.reparent(desk)
				elif center.y > 2.35 and center.z > -0.16:
					item.reparent(bookcase)
			elif label.begins_with("print_") or label.begins_with("abstract_"):
				item.position.x -= 2.4
			elif label.begins_with("chair_"):
				item.reparent(chair)
			elif point.x > 2.0:
				item.reparent(desk)
			elif absf(point.x) < 2.0:
				item.reparent(coffee)
			elif point.z > -0.16:
				item.reparent(bookcase)
			elif point.z > -2.40 and not label.begins_with("print_") and not label.begins_with("abstract_"):
				item.reparent(record_cabinet)
			var surface := (item as MeshInstance3D).mesh.surface_get_material(0) as StandardMaterial3D
			if surface == null:
				continue
			if surface.resource_name in ["oiled_oak", "walnut"]:
				(item as MeshInstance3D).material_override = _finish(surface.albedo_color, 1, surface.roughness)
			elif surface.resource_name.begins_with("olive_woven") or surface.resource_name.begins_with("cloth_spine"):
				(item as MeshInstance3D).material_override = _finish(surface.albedo_color, 2, 0.92)
	record_handle = _interaction("TurntableControls", Vector3(-4.16, 1.01, -1.71), Vector3(0.73, 0.39, 0.55))
	record_handle.reparent(record_cabinet)
	var screen := ShaderMaterial.new()
	screen.shader = preload("res://assets/materials/monitor.gdshader")
	_quad("MonitorPicture", Vector3(4.08, 1.162, -1.478), Vector2(0.784, 0.411), screen).reparent(desk)


func _furniture(id: String, point: Vector3, bounds: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = id
	body.position = point
	HavenGeometry.add_collision(body, Vector3.UP * bounds.y * 0.5, bounds)
	add_child(body)
	return body


func register_seat(body: StaticBody3D, eye: Vector3, pitch := -0.04) -> void:
	var marker := Marker3D.new()
	marker.name = "SeatEye"
	marker.position = eye
	marker.rotation.x = pitch
	body.add_child(marker)
	var id := String(body.name)
	body.set_meta("seat_id", id)
	seats[id] = marker


func _add_lighting(frame: StandardMaterial3D) -> void:
	lamp_handle = StaticBody3D.new()
	lamp_handle.name = "FloorLamp"
	lamp_handle.position = Vector3(2.36, 0.96, -0.70)
	HavenGeometry.add_collision(lamp_handle, Vector3.ZERO, Vector3(0.29, 1.90, 0.31))
	add_child(lamp_handle)
	var brass := HavenGeometry.surface(Color("bc915f"), 0.34, 0.69)
	FurnitureCatalog._round(lamp_handle, "Stem", Vector3(0, -0.17, 0), 0.012, 0.015, 1.56, frame)
	FurnitureCatalog._round(lamp_handle, "Base", Vector3(0, -0.94, 0), 0.13, 0.15, 0.041, frame)
	FurnitureCatalog._round(lamp_handle, "Brass ferrule", Vector3(0, -0.87, 0), 0.024, 0.036, 0.104, brass)
	FurnitureCatalog._round(lamp_handle, "Socket", Vector3(0, 0.49, 0), 0.028, 0.022, 0.122, brass)
	var shade := CylinderMesh.new()
	shade.height = 0.29
	shade.top_radius = 0.13
	shade.bottom_radius = 0.20
	_lamp_lens = MeshInstance3D.new()
	_lamp_lens.mesh = shade
	HavenGeometry.mount(lamp_handle, "LinenShade", Vector3(0, 0.665, 0), _lamp_lens, Vector3.ZERO)
	for rim: float in [-1.0, 1.0]:
		var radius := 0.131 if rim > 0.0 else 0.201
		var band := FurnitureCatalog._round(lamp_handle, "Rolled edge", Vector3(0, 0.665 + rim * 0.145, 0), radius, radius, 0.009, brass)
		band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(band.mesh as CylinderMesh).cap_bottom = false
		(band.mesh as CylinderMesh).cap_top = false
	lamp = _light(Vector3(2.36, 1.61, -0.70), Color("ffd0a1"), 0.94, 4.85)
	for part: MeshInstance3D in lamp_handle.find_children("*", "MeshInstance3D", true, false):
		part.layers = 4
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp.light_cull_mask = 1 | 8
	lamp.light_specular = 0.24
	lamp.reparent(lamp_handle)
	lamp.shadow_enabled = true
	lamp.light_size = 0.23
	_register_light("floor", lamp, _lamp_lens, lamp_handle)
	var record_lamp := _light(Vector3(-3.77, 1.19, -1.54), Color("ffbd82"), 0.58, 3.45)
	var shelf_lamp := _light(Vector3(-4.08, 1.49, 0.74), Color("ffd49f"), 0.25, 2.3)
	var desk_lamp := _light(Vector3(3.56, 1.08, -1.39), Color("ffca91"), 0.40, 2.54)
	for key in [record_lamp, desk_lamp]:
		key.shadow_enabled = true
		key.light_size = 0.15
		key.light_specular = 0.44
	record_lamp.reparent(record_cabinet)
	shelf_lamp.reparent(bookcase)
	desk_lamp.reparent(desk)
	var accent_light := HavenGeometry.glow(Color("dfb489"), 0.45)
	var shelf_lens := HavenGeometry.box(self, "ShelfWarmLine", Vector3(-4.29, 1.625, 0.79), Vector3(0.031, 0.011, 1.66), accent_light) as MeshInstance3D
	shelf_lens.reparent(bookcase)
	var shelf_switch := _interaction("ShelfSwitch", Vector3(-4.12, 1.57, 0.78), Vector3(0.19, 0.26, 0.40))
	shelf_switch.reparent(bookcase)
	_register_light("shelf", shelf_lamp, shelf_lens, shelf_switch)
	var record_lens := _small_lamp(record_cabinet, Vector3(-3.71, 0.84, -1.61), 0.109, frame, accent_light)
	var record_switch := _interaction("RecordLampSwitch", Vector3(-3.70, 1.07, -1.57), Vector3(0.16, 0.18, 0.14))
	record_switch.reparent(record_cabinet)
	_register_light("record", record_lamp, record_lens, record_switch)
	var desk_lens := _small_lamp(desk, Vector3(3.50, 0.78, -1.42), 0.105, frame, accent_light)
	var desk_switch := _interaction("DeskLampSwitch", Vector3(3.50, 1.04, -1.41), Vector3(0.27, 0.33, 0.26))
	desk_switch.reparent(desk)
	_register_light("desk", desk_lamp, desk_lens, desk_switch)
	_daylight_fill = _light(Vector3(0.34, 2.33, -2.86), Color("a4c1ff"), 0.84, 6.6)
	_daylight_fill.light_cull_mask &= ~8
	_upholstery_fill = _light(_daylight_fill.position,Color("edc8a8"),0.29,6.6)
	_upholstery_fill.light_cull_mask = 8
	_light(Vector3(0.42, 2.15, 2.53), Color("ffd1ad"), 0.22, 4.3)
	chime = AudioStreamPlayer3D.new()
	chime.name = "LampChime"
	chime.max_distance = 7.0
	chime.unit_size = 1.2
	if ResourceLoader.exists("res://assets/lamp_chime.wav"):
		chime.stream = load("res://assets/lamp_chime.wav") as AudioStream
	lamp_handle.add_child(chime)


func _small_lamp(parent: Node3D, point: Vector3, radius: float, base: StandardMaterial3D, shade: StandardMaterial3D) -> MeshInstance3D:
	point = parent.to_local(to_global(point))
	FurnitureCatalog._round(parent, "TableLampBase", point + Vector3.UP * 0.018, 0.080, 0.09, 0.036, base)
	FurnitureCatalog._round(parent, "TableLampStem", point + Vector3.UP * 0.093, 0.027, 0.016, 0.13, HavenGeometry.surface(Color("ba8756"), 0.32, 0.63))
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 1.78
	var shade_mesh := MeshInstance3D.new()
	shade_mesh.mesh = sphere
	shade_mesh.material_override = shade
	HavenGeometry.mount(parent, "OpalGlobe", point + Vector3.UP * 0.235, shade_mesh, Vector3.ZERO)
	return shade_mesh


func _light(point: Vector3, tint: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = point
	light.light_color = tint
	light.light_energy = energy
	light.omni_range = reach
	add_child(light)
	return light


func set_lamp(enabled: bool, play_sound := false) -> void:
	var state: Dictionary = lights["floor"]
	set_light("floor", enabled, state["level"], state["kelvin"], play_sound)


func _register_light(id: String, light: OmniLight3D, lens: MeshInstance3D, target: StaticBody3D) -> void:
	# Stock duplicates resolve their controls via paths relative to the furniture.
	# Godot renames implicit @... nodes during duplication.
	light.name = "FixtureBulb"
	if String(lens.name).begins_with("@"):
		lens.name = "FixtureDiffuser"
	if String(target.name).begins_with("@"):
		target.name = "FixtureSwitch"
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var diffuser := ShaderMaterial.new()
	diffuser.shader = preload("res://assets/materials/diffuser.gdshader")
	diffuser.set_shader_parameter("pleated", "shade" in String(lens.name).to_lower())
	_fixtures[id] = {"light": light, "lens": lens, "target": target, "energy": light.light_energy, "lit": diffuser}
	target.set_meta("light_id", id)
	set_light(id, true, 1.0, 2800)


func register_placed_light(id: String, light: OmniLight3D, lens: MeshInstance3D, target: StaticBody3D, label: String) -> void:
	_register_light(id, light, lens, target)
	placed_light_labels[id] = label + " " + id.trim_prefix("placed_")


func unregister_placed_light(id: String) -> void:
	_fixtures.erase(id)
	lights.erase(id)
	placed_light_labels.erase(id)
	schedules.erase(id)
	saved_lighting.erase(id)
	_schedule_edges.erase(id)


func set_light(id: String, enabled: bool, level: float, kelvin: int, play_sound := false) -> void:
	if not _fixtures.has(id):
		return
	var fixture: Dictionary = _fixtures[id]
	level = clampf(level, 0.0, 1.0)
	kelvin = clampi(kelvin, 2200, 6500)
	lights[id] = {"enabled": enabled, "level": level, "kelvin": kelvin}
	var hue := Color("ff9f59").lerp(Color("fff0db"), clampf((kelvin - 2200) / 2300.0, 0.0, 1.0))
	if kelvin > 4500:
		hue = hue.lerp(Color("cadfff"), (kelvin - 4500) / 2000.0)
	var is_on := enabled and level > 0.0
	var source: OmniLight3D = fixture["light"]
	source.visible = is_on
	source.light_color = hue
	source.light_energy = level * fixture["energy"]
	for fill in source.get_children():
		if fill is Light3D and fill.has_meta("linked_fill"):
			fill.light_color = hue
			fill.light_energy = level * float(fill.get_meta("linked_fill"))
	var lens: MeshInstance3D = fixture["lens"]
	var lit: ShaderMaterial = fixture["lit"]
	lit.set_shader_parameter("tint", hue)
	lit.set_shader_parameter("power", level if is_on else 0.0)
	lens.material_override = lit
	for child in lens.get_children():
		if child.has_meta("linked_diffuser"):
			child.material_override = lit
			child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if fixture.has("wash"):
		var wash: SpotLight3D = fixture["wash"]
		wash.visible = is_on
		wash.light_energy = 2.22 * level
		wash.light_color = hue.lerp(Color("ffd29f"), 0.27)
		var lounge: SpotLight3D = fixture["lounge"]
		lounge.visible = is_on
		lounge.light_energy = 4.35 * level
		lounge.light_color = hue.lerp(Color("ffbe86"),0.26)
	if play_sound and chime.stream != null:
		chime.play()


func toggle_light(id: String) -> void:
	var state: Dictionary = lights[id]
	set_light(id, not state["enabled"], state["level"], state["kelvin"], true)


func apply_lights(states: Dictionary) -> void:
	for key: String in lights.keys():
		var state: Variant = states.get(key)
		if state is Dictionary and state.get("enabled") is bool and typeof(state.get("level")) in [TYPE_FLOAT, TYPE_INT] and typeof(state.get("kelvin")) in [TYPE_FLOAT, TYPE_INT]:
			set_light(key, state["enabled"], float(state["level"]), int(state["kelvin"]))


func preset_lighting(preset: String) -> void:
	for id: String in lights.keys():
		if preset == "read":
			set_light(id, true, 0.85 if id == "desk" or id == "floor" else 0.48, 4000)
		elif preset == "night":
			set_light(id, id == "record" or id == "shelf", 0.44, 2600)
		else:
			set_light(id, true, 0.78, 2800)


func schedule_light(id: String, enabled: bool, start_hour: float, end_hour: float) -> void:
	if lights.has(id):
		schedules[id] = {"enabled": enabled, "on": clampf(start_hour, 0.0, 23.99), "off": clampf(end_hour, 0.0, 23.99)}
		_schedule_edges.erase(id)


func evaluate_light_schedule(minute: float) -> void:
	for id: String in schedules:
		var rule: Dictionary = schedules[id]
		if not rule["enabled"]:
			continue
		var hour := minute / 60.0
		var start: float = rule["on"]
		var stop: float = rule["off"]
		var on := hour >= start and hour < stop if start <= stop else hour >= start or hour < stop
		if _schedule_edges.get(id) != on:
			_schedule_edges[id] = on
			var state: Dictionary = lights[id]
			set_light(id, on, state["level"], state["kelvin"])


func restore_lighting(state: Dictionary) -> void:
	var current: Variant = state.get("lights")
	if current is Dictionary:
		apply_lights(current)
	var custom: Variant = state.get("saved_lighting")
	saved_lighting = custom if custom is Dictionary else {}
	var rules: Variant = state.get("schedules")
	schedules.clear()
	_schedule_edges.clear()
	if rules is Dictionary:
		for id in rules:
			var rule: Variant = rules[id]
			if id is String and rule is Dictionary and rule.get("enabled") is bool and typeof(rule.get("on")) in [TYPE_FLOAT, TYPE_INT] and typeof(rule.get("off")) in [TYPE_FLOAT, TYPE_INT]:
				schedule_light(id, rule["enabled"], float(rule["on"]), float(rule["off"]))


func set_daylight(direct: float) -> void:
	_glass.set_shader_parameter("daylight", direct)
	bedroom.glass.set_shader_parameter("daylight", direct)
	_daylight_fill.light_energy = lerpf(1.06, 2.35, direct)
	_daylight_fill.light_color = Color("7aa6ff").lerp(Color("d9e7ff"), direct)
	# At dusk the fabric picks up more reflected lamplight than window fill.
	var sky_weight := smoothstep(0.0,0.36,direct)
	_upholstery_fill.light_energy = lerpf(0.31,_daylight_fill.light_energy,sky_weight)
	_upholstery_fill.light_color = Color("dfb294").lerp(_daylight_fill.light_color,sky_weight)


func set_weather(weather: String, intensity: float) -> void:
	_glass.set_shader_parameter("wetness", intensity if weather == "rain" else 0.0)
	bedroom.glass.set_shader_parameter("wetness", intensity if weather == "rain" else 0.0)


func set_window(enabled: bool, animate := false) -> void:
	window_open = enabled
	if _window_motion != null:
		_window_motion.kill()
		_window_motion = null
	if _sliding_pane != null:
		var destination := 2.37 if enabled else 1.21
		if animate:
			_window_motion = create_tween().set_trans(Tween.TRANS_SINE)
			_window_motion.tween_property(_sliding_pane, "position:x", destination, 0.56)
		else:
			_sliding_pane.position.x = destination


func set_curtains(closed: bool, animate := true, seconds := 0.82) -> Tween:
	curtains_closed = closed
	if _curtain_motion != null:
		_curtain_motion.kill()
	_curtain_motion = null
	var width := 1.0 if closed else 0.102
	if animate:
		_curtain_motion = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for curtain in _curtains:
		if animate:
			_curtain_motion.tween_property(curtain, "scale:x", width, seconds)
		else:
			curtain.scale.x = width
	return _curtain_motion


func set_record_playing(playing: bool) -> void:
	_record_playing = playing

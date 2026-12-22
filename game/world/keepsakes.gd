class_name HavenKeepsakes
extends RefCounted

const MAX_PLACED := 48
const FLOOR := "@floor"
const TYPES := {"relief": "图片摆件", "ceramic": "陶瓷", "model": "模型", "book": "书籍", "video": "影片", "music": "唱片"}
const SURFACES := {
	"CoffeeTable": Vector2(1.77, 0.72), "ComputerDesk": Vector2(1.39, 0.65),
	"RecordCabinet": Vector2(1.15, 0.63), "BedroomDesk": Vector2(1.40, 0.55),
	"BedroomBookcase": Vector2(0.84, 0.31), "BedroomNightstand": Vector2(0.47, 0.38),
}

var layout: FurnitureLayout
var library := PersonalCollection.new()
var items: Dictionary = {}
var selection := ""
var pending: Dictionary = {}
var nodes: Dictionary[String, Area3D] = {}
var _models: Dictionary[String, Node3D] = {}


func clear_cache() -> void:
	for model in _models.values():
		model.free()
	_models.clear()


func restore(saved: Dictionary) -> void:
	items.clear()
	for id in saved:
		var item: Variant = saved[id]
		if items.size() >= MAX_PLACED:
			break
		if id is String and id.length() <= 80 and item is Dictionary and _valid(item):
			items[id] = item.duplicate()


func _valid(item: Dictionary) -> bool:
	if not item.get("kind") is String or not TYPES.has(item["kind"]) or not item.get("asset") is String:
		return false
	if not item.get("host") is String or not item.get("slot") is String:
		return false
	for key in ["x", "z", "angle", "size"]:
		var number: Variant = item.get(key)
		if not (number is float or number is int) or not is_finite(float(number)):
			return false
	if absf(item.x) > 20 or absf(item.z) > 20 or item.size < 0.40 or item.size > 2.0:
		return false
	if item.kind == "relief" and not layout.photos.contains(item.asset):
		return false
	if item.kind not in ["relief", "ceramic"] and library.kind(item.asset) != item.kind:
		return false
	return item.host == FLOOR or layout._bodies.has(item.host) and item.slot.is_valid_int() and int(item.slot) in range(layout._surface_slots(item.host).size())


func begin(kind: String, asset := "") -> void:
	if items.size() >= MAX_PLACED:
		layout._refresh("已达到 48 件摆件。")
		return
	layout.cancel_placement()
	selection = ""
	pending = {"kind": kind, "asset": asset, "angle": 0.0, "size": 1.0}
	layout._refresh("左键选择地面、桌面或层板。")


func start_move() -> void:
	if items.has(selection):
		pending = items[selection].duplicate()
		layout._refresh("左键选择新位置。")


func point_at(screen: Vector2) -> Dictionary:
	var camera := layout.get_viewport().get_camera_3d()
	var origin := camera.project_ray_origin(screen)
	var direction := camera.project_ray_normal(screen)
	var exclude: Array[RID] = [layout._player.get_rid()]
	if camera == layout._camera:
		exclude.append_array([layout._ceiling.get_rid(), layout._room.bedroom.ceiling.get_rid()])
	var ray := PhysicsRayQueryParameters3D.create(origin, origin + direction * 35.0, 1, exclude)
	var hit := layout._room.get_world_3d().direct_space_state.intersect_ray(ray)
	var obstruction := 35.0 if hit.is_empty() else origin.distance_to(hit.position) + 0.055
	var nearest := 35.0
	var front: Dictionary = {}
	for id: String in layout._layout:
		var host: StaticBody3D = layout._bodies[id]
		var slots := layout._surface_slots(id)
		for index in range(slots.size()):
			var plane := Plane(Vector3.UP, host.to_global(slots[index]).y)
			var world: Variant = plane.intersects_ray(origin, direction)
			if world == null or origin.distance_to(world) >= nearest or (hit.get("collider") != host and origin.distance_to(world) >= obstruction):
				continue
			var local := host.to_local(world)
			var position := _snap(Vector2(local.x, local.z))
			var region := _surface_region(id, index)
			if not region.has_point(position):
				continue
			nearest = origin.distance_to(world)
			front = {"host": id, "slot": str(index), "x": position.x, "z": position.y}
	if not front.is_empty():
		return front
	var floor: Variant = Plane(Vector3.UP, 0.0).intersects_ray(origin, direction)
	if floor != null and origin.distance_to(floor) < obstruction:
		var position := _snap(Vector2(floor.x, floor.z))
		return {"host": FLOOR, "slot": "0", "x": position.x, "z": position.y}
	return {}


func _snap(point: Vector2) -> Vector2:
	return point.snapped(Vector2.ONE * layout._grid) if layout._grid > 0 else point


func _surface_region(id: String, index: int) -> Rect2:
	var stock := layout.stock_source(id, layout._layout)
	if not stock.is_empty():
		id = stock
	var center := Vector2.ZERO
	var dimensions: Vector2 = SURFACES.get(id, Vector2.ZERO)
	if id.begins_with("DisplayCabinet"):
		dimensions = Vector2(0.76, 0.41)
	elif not SURFACES.has(id):
		var entry: Array = layout._layout.get(id, [])
		if entry.size() == 4:
			var size: Vector3 = FurnitureCatalog.ITEMS[entry[3]]["size"]
			dimensions = Vector2(size.x - 0.04, size.z - 0.04)
		else:
			var slot := layout._surface_slots(id)[index]
			center = Vector2(slot.x, slot.z)
			dimensions = Vector2(0.30, 0.23)
	return Rect2(center - dimensions * 0.5, dimensions)


func placement_ok(item: Dictionary, moving_legacy: Area3D = null) -> bool:
	var horizontal := Vector2(item.x, item.z)
	var padding: float = (0.07 if item.kind == "ceramic" else 0.112) * float(item.size)
	if item.host == FLOOR:
		var living := Rect2(-7.2, PrototypeRoom.FRONT_Z + 0.2, 12.0, PrototypeRoom.DEPTH - 0.4)
		var bed := Rect2(5.15, PrototypeRoom.FRONT_Z + 0.2, HavenBedroom.RIGHT - 5.35, HavenBedroom.REAR - PrototypeRoom.FRONT_Z - 0.4)
		if not living.grow(-padding).has_point(horizontal) and not bed.grow(-padding).has_point(horizontal):
			if not layout._room.music_room.FLOOR.grow(-padding).has_point(horizontal):
				return false
			for obstacle in layout._obstacles:
				if obstacle.grow(padding).has_point(horizontal):
					return false
		for id in layout._layout:
			if not layout.is_rug(id, layout._layout):
				for region in layout._regions(id,layout._layout[id]):
					if region.grow(padding).has_point(horizontal):
						return false
	elif item.host == "CoffeeTable" and (horizontal / (Vector2(0.91, 0.39) - Vector2.ONE * padding)).length_squared() >= 1.0:
		return false
	elif not _surface_region(item.host, int(item.slot)).grow(-minf(padding, 0.08)).has_point(horizontal):
		return false
	elif item.host == "BedroomNightstand" and horizontal.length() < 0.12 + padding:
		return false
	for id in items:
		var other: Dictionary = items[id]
		if id != selection and _valid(other) and other.host == item.host and is_equal_approx(_height(other), _height(item)):
			if Vector2(other.x, other.z).distance_to(horizontal) < padding + 0.07 * other.size:
				return false
	var support: Node3D = layout._room if item.host == FLOOR else layout._bodies[item.host]
	for prop: Area3D in layout._decor_nodes + layout._original_props.values():
		if is_instance_valid(prop) and prop != moving_legacy and prop.get_parent() == support and absf(prop.position.y - _height(item)) < 0.025:
			var box := (prop.get_child(0) as CollisionShape3D).shape as BoxShape3D
			var local := Vector3(horizontal.x - prop.position.x, 0, horizontal.y - prop.position.z).rotated(Vector3.UP, -prop.rotation.y)
			if Rect2(-Vector2(box.size.x, box.size.z) * 0.5, Vector2(box.size.x, box.size.z)).grow(padding * 0.75).has_point(Vector2(local.x, local.z)):
				return false
	return true


func _height(item: Dictionary) -> float:
	return 0.003 if item.host == FLOOR else layout._surface_slots(item.host)[int(item.slot)].y


func place(item: Dictionary) -> bool:
	if not _valid(item) or not placement_ok(item):
		return false
	if items.get(selection) == item:
		pending.clear()
		layout._refresh()
		return true
	layout._past.append(layout._revision())
	layout._future.clear()
	if selection.is_empty():
		selection = "%d-%d" % [Time.get_ticks_usec(), randi()]
	items[selection] = item.duplicate()
	pending.clear()
	rebuild()
	layout._refresh("摆件位置已更新。")
	return true


func rebuild() -> void:
	for holder in nodes.values():
		if is_instance_valid(holder):
			holder.free()
	nodes.clear()
	for id: String in items:
		var item: Dictionary = items[id]
		if not _valid(item):
			continue
		var model := _visual(item.kind, item.asset)
		if model == null:
			continue
		var holder := Area3D.new()
		holder.collision_layer = 4
		holder.collision_mask = 0
		holder.monitoring = false
		holder.monitorable = false
		holder.set_meta("keepsake", id)
		holder.set_meta("kind", item.kind)
		holder.set_meta("asset", item.asset)
		holder.position = Vector3(item.x, _height(item), item.z)
		holder.rotation.y = item.angle
		holder.scale = Vector3.ONE * float(item.size)
		var host: Node3D = layout._room if item.host == FLOOR else layout._bodies[item.host]
		host.add_child(holder)
		holder.add_child(model)
		var hit := CollisionShape3D.new()
		var bounds := AABB(Vector3(-0.10, 0, -0.10), Vector3(0.20, 0.22, 0.20))
		if model is MeshInstance3D:
			bounds = model.get_aabb()
		var box := BoxShape3D.new()
		box.size = bounds.size.max(Vector3.ONE * 0.022)
		hit.shape = box
		hit.position = bounds.get_center() + model.position
		holder.add_child(hit)
		nodes[id] = holder
	layout.sync_cabinet_displays()


func _visual(kind: String, asset: String) -> Node3D:
	if kind in ["relief", "model"]:
		var key := kind + asset
		if not _models.has(key):
			var model: Node3D
			if kind == "relief":
				var texture := layout.photos.texture(asset)
				if texture != null:
					model = ImageRelief.build(texture.get_image())
			else:
				model = library.model(asset)
			if model == null:
				return null
			_models[key] = model
		return _models[key].duplicate() as Node3D
	var root := Node3D.new()
	match kind:
		"book":
			HavenGeometry.box(root, "Book cover", Vector3(0, 0.027, 0), Vector3(0.15, 0.055, 0.20), HavenGeometry.surface(Color("62745f")))
			HavenGeometry.box(root, "Pages", Vector3(0.005, 0.027, 0.008), Vector3(0.145, 0.039, 0.19), HavenGeometry.surface(Color("dfceb2")))
		"video", "music":
			HavenGeometry.box(root, "Media case", Vector3(0, 0.095, 0), Vector3(0.145, 0.19, 0.018), HavenGeometry.surface(Color("754a49") if kind == "video" else Color("3e5366")))
			HavenGeometry.box(root, "Cover inset", Vector3(0, 0.105, 0.011), Vector3(0.12, 0.115, 0.005), HavenGeometry.surface(Color("c9a775")))
		"ceramic":
			var vase := SphereMesh.new()
			vase.radius = 0.063
			vase.height = 0.14
			var mesh := MeshInstance3D.new()
			mesh.mesh = vase
			mesh.position.y = 0.07
			mesh.material_override = HavenGeometry.surface(Color("73a294"), 0.29)
			root.add_child(mesh)
	return root

class_name FurnitureCatalog
extends RefCounted

const ITEMS := {
	"chair": {"label": "原木餐椅", "size": Vector3(0.56, 0.94, 0.57)},
	"table": {"label": "圆形边桌", "size": Vector3(0.72, 0.59, 0.72)},
	"armchair": {"label": "布艺单人椅", "size": Vector3(0.90, 0.92, 0.86)},
	"shelf": {"label": "开放书架", "size": Vector3(0.94, 1.85, 0.36)},
	"sideboard": {"label": "矮储物柜", "size": Vector3(1.18, 0.75, 0.43)},
	"floor_lamp": {"label": "布罩落地灯", "size": Vector3(0.42, 1.53, 0.42), "light": true},
	"lantern": {"label": "矮地灯", "size": Vector3(0.37, 0.54, 0.37), "light": true},
	"writing_desk": {"label": "窄款原木书桌", "size": Vector3(1.48, 0.77, 0.58), "surfaces": [Vector3(0.36, 0.77, 0.02)]},
	"console": {"label": "窄边几", "size": Vector3(1.12, 0.72, 0.37), "surfaces": [Vector3(0, 0.72, 0.04)]},
	"nightstand": {"label": "双抽床头柜", "size": Vector3(0.52, 0.61, 0.43), "surfaces": [Vector3(0, 0.61, 0.04)]},
	"low_bookcase": {"label": "矮书柜", "size": Vector3(0.86, 0.97, 0.39), "surfaces": [Vector3(0, 0.14, 0.02), Vector3(0, 0.45, 0.02), Vector3(0, 0.97, 0)]},
	"wardrobe": {"label": "双门原木衣柜", "size": Vector3(1.36, 2.14, 0.57)},
	"bench": {"label": "布垫长凳", "size": Vector3(1.24, 0.45, 0.47)},
	"globe_lamp": {"label": "乳白玻璃球落地灯", "size": Vector3(0.40, 1.48, 0.40), "light": true},
	"tripod_lamp": {"label": "三脚架阅读灯", "size": Vector3(0.58, 1.62, 0.57), "light": true},
	"potted_tree": {"label": "陶盆绿植", "size": Vector3(0.57, 1.39, 0.57)},
	"vanity": {"label": "奶油弧面梳妆台", "size": Vector3(1.48, 0.77, 0.58), "surfaces": [Vector3(0.36, 0.77, 0.02)]},
	"boucle_chair": {"label": "奶油羊羔绒坐椅", "size": Vector3(0.56, 0.92, 0.57)},
	"woven_dresser": {"label": "藤编布草矮柜", "size": Vector3(0.86, 0.97, 0.39), "surfaces": [Vector3(0, 0.14, 0.02), Vector3(0, 0.45, 0.02), Vector3(0, 0.97, 0)]},
	"speaker_studio": {"label": "织网近场音响", "size": Vector3(0.29, 0.51, 0.30), "speaker": true},
	"speaker_walnut": {"label": "胡桃木双单元音响", "size": Vector3(0.39, 0.92, 0.36), "speaker": true},
	"speaker_column": {"label": "香槟金窄塔音响", "size": Vector3(0.26, 1.22, 0.31), "speaker": true},
}


static func build(id: String, type: String, room: PrototypeRoom, preview := false) -> StaticBody3D:
	var item: Dictionary = ITEMS[type]
	var size: Vector3 = item["size"]
	var body := StaticBody3D.new()
	body.name = id
	room.add_child(body)
	HavenGeometry.add_collision(body, Vector3.UP * size.y * 0.5, size)
	var wood := room._finish(Color("81634d"), 1, 0.53, 1.2)
	var linen := room._finish(Color("869184"), 2, 0.92, 1.5)
	var metal := HavenGeometry.surface(Color("5b4c3f"), 0.43, 0.3)
	match type:
		"chair":
			_legs(body, size, 0.42, wood, 0.034)
			HavenGeometry.box(body, "Seat", Vector3(0, 0.43, 0), Vector3(0.51, 0.062, 0.516), wood)
			for i in range(-3, 4):
				var slat := _round(body, "Steam bent spindle", Vector3(i * 0.069, 0.66, 0.203), 0.009, 0.013, 0.485, wood)
				slat.rotation.x = 0.14
			HavenGeometry.box(body, "Crest rail", Vector3(0, 0.888, 0.236), Vector3(0.543, 0.095, 0.054), wood).rotation.x = 0.14
		"armchair":
			preload("res://world/club_chair.gd").new().build(body, room, wood, metal, true)
		"table":
			_round(body, "OakTop", Vector3.UP * 0.568, 0.36, 0.35, 0.045, wood)
			_round(body, "Pedestal", Vector3.UP * 0.29, 0.055, 0.069, 0.51, metal)
			_round(body, "Base", Vector3.UP * 0.031, 0.25, 0.27, 0.06, wood)
			_round(body, "Apron", Vector3.UP * 0.528, 0.311, 0.285, 0.037, wood)
			_round(body, "Pedestal shoe", Vector3.UP * 0.085, 0.072, 0.114, 0.049, metal)
			for i in range(14):
				var angle := TAU * i / 14.0
				_round(body, "Fluted oak", Vector3(cos(angle) * 0.064, 0.311, sin(angle) * 0.064), 0.012, 0.014, 0.409, wood)
		"shelf", "sideboard":
			for side: float in [-1.0, 1.0]:
				HavenGeometry.box(body, "Side", Vector3(side * (size.x * 0.5 - 0.022), size.y * 0.5, 0), Vector3(0.044, size.y, size.z), wood)
			HavenGeometry.box(body, "Back", Vector3(0, size.y * 0.5, size.z * 0.47), Vector3(size.x, size.y, 0.022), wood)
			for fraction: float in ([0.08, 0.29, 0.51, 0.73, 0.99] if type == "shelf" else [0.14, 0.97]):
				HavenGeometry.box(body, "Shelf", Vector3.UP * size.y * fraction, Vector3(size.x, 0.034, size.z), wood)
				HavenGeometry.box(body, "Brass shelf reveal", Vector3(0, size.y * fraction - 0.007, -size.z * 0.50), Vector3(size.x - 0.09, 0.004, 0.006), metal)
			if type == "shelf":
				var books := preload("res://world/collected_objects.gd").new(216)
				books.volumes(-0.406, 0.461, -0.146, 0.275, true)
				books.stack(Vector3(0.24, 0, 0.012), 4)
				books.mount(body, "Clothbound collection", Vector3.UP * 0.165)
			if type == "sideboard":
				for side: float in [-1.0, 1.0]:
					HavenGeometry.box(body, "Door", Vector3(side * 0.28, 0.38, -0.203), Vector3(0.53, 0.54, 0.03), wood)
					for slat in range(14):
						HavenGeometry.box(body, "Reeded door", Vector3(side * (0.033 + slat * 0.035), 0.375, -0.219), Vector3(0.023, 0.491, 0.010), wood)
					HavenGeometry.box(body, "Pull", Vector3(side * 0.088, 0.49, -0.222), Vector3(0.075, 0.026, 0.023), metal)
		"floor_lamp", "lantern":
			var tall := type == "floor_lamp"
			_round(body, "Base", Vector3.UP * 0.034, 0.173, 0.18, 0.068, metal)
			_round(body, "Stem", Vector3.UP * (0.64 if tall else 0.16), 0.018, 0.025, 1.20 if tall else 0.26, wood)
			var center := 1.36 if tall else 0.37
			var shade := _round(body, "Shade", Vector3.UP * center, 0.13 if tall else 0.16, 0.21 if tall else 0.18, 0.32, linen)
			var light := OmniLight3D.new()
			light.position = Vector3.UP * (center - 0.13)
			light.omni_range = 4.2 if tall else 2.65
			light.light_energy = 0.75 if tall else 0.46
			body.add_child(light)
			if not preview:
				room.register_placed_light(id, light, shade, body, item["label"])
		"writing_desk", "console", "bench":
			var bench := type == "bench"
			var thickness := 0.10 if bench else 0.052
			_legs(body, size, size.y - thickness, wood, 0.046)
			HavenGeometry.box(body, "Top", Vector3.UP * (size.y - thickness * 0.5), Vector3(size.x, thickness, size.z), linen if bench else wood)
			HavenGeometry.box(body, "Apron", Vector3(0, size.y - thickness - 0.039, size.z * 0.33), Vector3(size.x * 0.89, 0.080, 0.037), wood)
			if type == "writing_desk":
				HavenGeometry.box(body, "Drawer pull", Vector3(0, size.y - 0.12, size.z * 0.37), Vector3(0.14, 0.019, 0.027), metal)
		"nightstand", "low_bookcase", "wardrobe":
			_storage(body, size, type, wood, metal)
		"globe_lamp", "tripod_lamp":
			_designer_light(body, size, type, room, item["label"], wood, linen, metal, preview)
		"potted_tree":
			_plant(body)
		"vanity", "boucle_chair", "woven_dresser":
			_bedroom_piece(body, type, room, wood, metal)
		"speaker_studio", "speaker_walnut", "speaker_column":
			preload("res://world/speaker_design.gd").new().build(body, type, size)
			if not preview:
				room.speaker_added.emit(body)
	for model: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		if model.material_override == wood or model.material_override == linen:
			if not item.get("light", false):
				model.set_meta("finish_base", model.material_override)
	HavenGeometry.refine_furniture(body)
	return body


static func _storage(body: StaticBody3D, size: Vector3, type: String, wood: Material, metal: Material) -> void:
	for side: float in [-1.0, 1.0]:
		HavenGeometry.box(body, "Solid side", Vector3(side * (size.x * 0.5 - 0.021), size.y * 0.50, 0), Vector3(0.042, size.y, size.z), wood)
	HavenGeometry.box(body, "Back panel", Vector3(0, size.y * 0.50, size.z * 0.46), Vector3(size.x, size.y, 0.028), wood)
	for y: float in [0.125, 0.435, size.y - 0.017]:
		if y < size.y:
			HavenGeometry.box(body, "Shelf", Vector3.UP * y, Vector3(size.x, 0.034, size.z), wood)
	if type == "nightstand":
		for height: float in [0.24, 0.46]:
			HavenGeometry.box(body, "Drawer", Vector3(0, height, -size.z * 0.45), Vector3(size.x - 0.066, 0.19, 0.033), wood)
			HavenGeometry.box(body, "Pull", Vector3(0, height + 0.033, -size.z * 0.52), Vector3(0.12, 0.017, 0.022), metal)
	elif type == "wardrobe":
		for side: float in [-1.0, 1.0]:
			var x := side * size.x * 0.24
			HavenGeometry.box(body, "Wardrobe door", Vector3(x, size.y * 0.51, -size.z * 0.46), Vector3(size.x * 0.469, size.y - 0.19, 0.034), wood)
			for edge: float in [-1.0, 1.0]:
				HavenGeometry.box(body, "Wardrobe stile", Vector3(x + edge * 0.30, 1.09, -0.28), Vector3(0.031, 1.95, 0.018), wood)
				HavenGeometry.box(body, "Wardrobe rail", Vector3(x, 1.09 + edge * 0.958, -0.28), Vector3(0.57, 0.032, 0.018), wood)
				HavenGeometry.box(body, "Grip foot", Vector3(side * 0.067, 1.07 + edge * 0.062, -0.29), Vector3(0.016, 0.014, 0.039), metal)
			HavenGeometry.box(body, "Brass grip", Vector3(side * 0.067, size.y * 0.50, -size.z * 0.51), Vector3(0.021, 0.15, 0.027), metal)


static func _designer_light(body: StaticBody3D, size: Vector3, type: String, room: PrototypeRoom, label: String, wood: Material, linen: Material, metal: Material, preview: bool) -> void:
	var lens: MeshInstance3D
	if type == "globe_lamp":
		_round(body, "Dark bronze base", Vector3.UP * 0.032, 0.17, 0.195, 0.064, metal)
		_round(body, "Bronze post", Vector3.UP * 0.67, 0.018, 0.020, 1.24, metal)
		var globe := SphereMesh.new()
		globe.radius = 0.164
		globe.height = 0.328
		lens = MeshInstance3D.new()
		lens.mesh = globe
		HavenGeometry.mount(body, "Opal globe", Vector3.UP * 1.31, lens, Vector3.ZERO)
	else:
		for index in range(3):
			var angle := TAU * index / 3.0
			var foot := Vector3(cos(angle) * 0.25, 0.025, sin(angle) * 0.25)
			var top := Vector3(0, 1.24, 0)
			var slat := HavenGeometry.box(body, "Walnut tripod", foot.lerp(top, 0.50), Vector3(0.04, 0.037, foot.distance_to(top)), wood)
			slat.look_at(body.to_global(top), Vector3.UP)
		lens = _round(body, "Linen shade", Vector3.UP * 1.46, 0.15, 0.25, 0.31, linen)
	var light := OmniLight3D.new()
	light.position.y = size.y - 0.22
	light.light_energy = 0.8
	light.omni_range = 4.5
	body.add_child(light)
	if not preview:
		room.register_placed_light(String(body.name), light, lens, body, label)


static func _bedroom_piece(body: StaticBody3D, type: String, room: PrototypeRoom, wood: Material, metal: Material) -> void:
	var ivory := room._finish(Color("d2bf9e"), 3, 0.60)
	var boucle := room._finish(Color("c9b89b"), 2, 0.98, 2.5)
	match type:
		"vanity":
			HavenGeometry.box(body, "Ivory writing surface", Vector3.UP * 0.734, Vector3(1.48, 0.071, 0.58), ivory)
			for index in range(2):
				var x := -0.348 + index * 0.696
				HavenGeometry.box(body, "Floating ivory drawer", Vector3(x, 0.618, 0.026), Vector3(0.676, 0.152, 0.502), ivory)
				HavenGeometry.box(body, "Warm metal drawer pull", Vector3(x, 0.647, -0.242), Vector3(0.141, 0.012, 0.033), metal)
			for x: float in [-0.62, 0.62]:
				_round(body, "Tapered oak support", Vector3(x, 0.275, 0.13), 0.051, 0.036, 0.55, wood)
			HavenGeometry.box(body, "Rear brace", Vector3(0, 0.492, 0.21), Vector3(1.31, 0.072, 0.06), wood)
		"boucle_chair":
			for x: float in [-0.191, 0.191]:
				for z: float in [-0.176, 0.18]:
					var high := 0.73 if z > 0.0 else 0.38
					_round(body, "Tapered frame", Vector3(x, high * 0.5, z), 0.035, 0.023, high, wood)
			HavenGeometry.box(body, "Boucle upholstered cushion", Vector3(0, 0.427, -0.022), Vector3(0.524, 0.161, 0.508), boucle)
			var back := HavenGeometry.box(body, "Wraparound padded backrest", Vector3(0, 0.746, 0.17), Vector3(0.558, 0.317, 0.179), boucle)
			back.rotation.x = -0.17
		"woven_dresser":
			for side: float in [-1.0, 1.0]:
				HavenGeometry.box(body, "Ivory side", Vector3(side * 0.404, 0.478, 0), Vector3(0.043, 0.918, 0.39), ivory)
			for y: float in [0.12, 0.429, 0.95]:
				HavenGeometry.box(body, "Oak shelf", Vector3.UP * y, Vector3(0.85, 0.04, 0.389), wood)
			HavenGeometry.box(body, "Back panel", Vector3(0, 0.46, 0.176), Vector3(0.86, 0.92, 0.028), ivory)
			HavenGeometry.box(body, "Woven drawer", Vector3(0.216, 0.279, -0.17), Vector3(0.381, 0.229, 0.043), boucle)
			for index in range(12):
				HavenGeometry.box(body, "Cane reed", Vector3(0.052 + 0.029 * index, 0.279, -0.195), Vector3(0.012, 0.19, 0.007), wood)
			HavenGeometry.box(body, "Brass tab", Vector3(0.216, 0.341, -0.206), Vector3(0.089, 0.014, 0.032), metal)


static func _plant(body: StaticBody3D) -> void:
	_round(body, "Sand ceramic", Vector3.UP * 0.16, 0.20, 0.16, 0.32, HavenGeometry.surface(Color("ae9276"), 0.74))
	_round(body, "Soil", Vector3.UP * 0.313, 0.18, 0.17, 0.015, HavenGeometry.surface(Color("473b31")))
	_round(body, "Terracotta lip", Vector3.UP * 0.295, 0.204, 0.201, 0.022, HavenGeometry.surface(Color("ceb998"), 0.66))
	_round(body, "Saucer", Vector3.UP * 0.014, 0.181, 0.176, 0.028, HavenGeometry.surface(Color("885b43"), 0.65))
	preload("res://world/indoor_foliage.gd").new(574).ficus(body)


static func _legs(body: Node3D, size: Vector3, height: float, material: Material, thickness: float) -> void:
	for x: float in [-0.37, 0.37]:
		for z: float in [-0.35, 0.35]:
			HavenGeometry.box(body, "Leg", Vector3(size.x * x, height / 2.0, size.z * z), Vector3(thickness, height, thickness), material)


static func _round(body: Node3D, label: String, point: Vector3, upper: float, lower: float, size: float, material: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = upper
	mesh.bottom_radius = lower
	mesh.height = size
	mesh.radial_segments = 32
	var model := MeshInstance3D.new()
	model.mesh = mesh
	model.material_override = material
	HavenGeometry.mount(body, label, point, model, Vector3.ZERO)
	return model

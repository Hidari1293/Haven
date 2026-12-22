class_name TokyoPrototype
extends Node3D

const Tower := preload("res://environment/tokyo_tower.gd")
const TERRAIN_HEIGHT := -8.6
const TRIM_COLORS := {
	"concrete": Color("585966"), "balcony": Color("343b4b"), "glass": Color("253447"),
	"metal": Color("444b58"), "roof": Color("444756"), "shop": Color("ffd29a"),
	"sign": Color("ed895b"), "road": Color("998e83"), "tree": Color("304139"),
	"awning": Color("783d32"), "rail": Color("697585"), "beacon": Color("f42b2d"),
	"letter": Color("a3d8f8"), "entrance": Color("a67856"), "slate": Color("2d333d"),
}

var _traffic: Array[MultiMeshInstance3D] = []
var _paint := ShaderMaterial.new()
var _headlamps := ShaderMaterial.new()
var _street_pools: Array[Transform3D] = []
var _foliage: Array[Transform3D] = []
var _lit_materials: Array[StandardMaterial3D] = []
var _detail_boxes: Dictionary[String, Array] = {}
var _facade := ShaderMaterial.new()
var _halo := ShaderMaterial.new()
var _road := ShaderMaterial.new()
var _glints: Array[Transform3D] = []
var _tints: Array[Color] = []
var _tower := Tower.new()


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 320608
	_facade.shader = preload("res://assets/materials/tokyo_facade.gdshader")
	_halo.shader = preload("res://assets/materials/tokyo_glint.gdshader")
	_halo.render_priority = -5
	_road.shader = preload("res://assets/materials/tokyo_road.gdshader")
	_paint.shader = preload("res://assets/materials/tokyo_traffic.gdshader")
	_headlamps.shader = preload("res://assets/materials/tokyo_headlamps.gdshader")
	_headlamps.render_priority = -5
	HavenGeometry.box(self, "ContinuousCityGround", Vector3(0, TERRAIN_HEIGHT - 0.12, -92), Vector3(300, 0.24, 179), _road)
	_block_base(-18.0, 3.85)
	_block_base(-26.5, 3.1)
	_block_base(-41.0, 4.3)
	_block_base(-54.5, 4.3)
	_block_base(-64.6, 3.9)
	_block_base(-76.0, 6.0)
	_block_base(-99.0, 6.0)
	_block_base(-138.0, 5.0)
	_layer(rng, "Horizon", 33, -138.0, 6.1, Color("43495d"), -1.8, 6.7)
	_layer(rng, "FarSkyline", 28, -99.0, 6.4, Color("3e495b"), -0.8, 10.5)
	_layer(rng, "FarSkyline", 27, -76.0, 5.6, Color("424955"), -3.0, 8.3)
	_layer(rng, "CityBlocks", 25, -54.5, 4.5, Color("3c4953"), -3.5, 4.1)
	_layer(rng, "CityBlocks", 23, -41.0, 4.7, Color("434951"), -3.8, 4.4)
	_layer(rng, "SideStreets", 20, -26.5, 3.75, Color("50505a"), -5.7, -0.3)
	_layer(rng, "NearBuildings", 15, -18.0, 4.05, Color("565357"), -5.6, -0.3)
	for side: float in [-1.0, 1.0]:
		var center := side * 55.0
		HavenGeometry.box(self, "SideBlockWalkway", Vector3(center, TERRAIN_HEIGHT + 0.05, -8.7), Vector3(53, 0.10, 7.0), HavenGeometry.glow(Color("59555b"), 0.18))
		_layer(rng, "WindowWing", 13, -8.7, 3.9, Color("56525a"), -5.3, -0.2, center)
		_layer(rng, "WingSkyline", 9, -19.2, 5.1, Color("484853"), -1.3, 5.3, side * 54.0)
	_layer(rng, "Midtown", 33, -64.6, 5.35, Color("414957"), -1.2, 8.6)
	_streets()
	_tower.name = "TokyoTower"
	_tower.position = Vector3(4.38, TERRAIN_HEIGHT, -34)
	add_child(_tower)
	for y in [2.5, 5.2, 7.1, 9.1, 11.9, 13.4]:
		_glint(_tower.position + Vector3(0, y, 0.07), Vector2(4.7, 5.8), Color(1.0, 0.19, 0.029, 0.16))
	_glint(_tower.position + Vector3(0, 15.67, 0.06), Vector2.ONE * 0.92, Color(1, 0.033, 0.01, 0.92))
	_flush_details()
	var halo_mesh := QuadMesh.new()
	halo_mesh.material = _halo
	_add_batch(halo_mesh, _glints, "CityGlints", _tints)
	_glints.clear()
	_tints.clear()
	_traffic_lane(-12.29, false)
	_traffic_lane(-10.59, true)


func _block_base(z: float, half_depth: float) -> void:
	var paving := HavenGeometry.glow(Color("3a3c45"), 0.058)
	HavenGeometry.box(self, "ContinuousBlock", Vector3(0, TERRAIN_HEIGHT + 0.06, z), Vector3(176, 0.12, half_depth * 2.0 + 0.65), paving)
	if z in [-18.0, -41.0, -54.5]:
		var curb := HavenGeometry.glow(Color("52525e"), 0.10)
		HavenGeometry.box(self, "Curb", Vector3(0, TERRAIN_HEIGHT + 0.13, z + half_depth + 0.14), Vector3(85, 0.13, 0.36), curb)
		var mesh := BoxMesh.new()
		mesh.size = Vector3(1.48, 0.011, 0.065)
		mesh.material = HavenGeometry.glow(Color("a49a82"), 0.25)
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = mesh
		batch.instance_count = 25
		for index in range(batch.instance_count):
			batch.set_instance_transform(index, Transform3D(Basis.IDENTITY, Vector3((index - 12) * 3.8, TERRAIN_HEIGHT + 0.012, z + half_depth + 2.55)))
		var lanes := MultiMeshInstance3D.new()
		lanes.name = "LaneMarkings"
		lanes.multimesh = batch
		lanes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(lanes)


func set_wetness(value: float) -> void:
	_road.set_shader_parameter("wetness", value)
	_headlamps.set_shader_parameter("wetness", value)


func set_daylight(day: float) -> void:
	_road.set_shader_parameter("daylight", day)
	_paint.set_shader_parameter("daylight", day)
	_headlamps.set_shader_parameter("daylight", day)
	_facade.set_shader_parameter("daylight", day)
	_halo.set_shader_parameter("strength", 1.0 - day)
	_tower.set_daylight(day)
	for material in _lit_materials:
		material.emission_energy_multiplier = lerpf(1.35, 0.035, day)
	var lighting := get_node_or_null("StreetLightPools") as MultiMeshInstance3D
	if lighting != null:
		(lighting.multimesh.mesh.material as ShaderMaterial).set_shader_parameter("strength", 1.0 - day)


func _process(delta: float) -> void:
	for car in _traffic:
		var speed := -1.92 if car.position.z > -11.0 else 2.37
		car.position.x = wrapf(car.position.x + delta * speed, -28.0, 28.0)


func _traffic_lane(z: float, reverse: bool) -> void:
	var spacing := [-26.0, -21.2, -17.4, -10.7, -8.6, -4.4, 2.4, 6.2, 12.8, 15.1, 22.7]
	var styles := [Color("798694"), Color("383943"), Color("a69384"), Color("d6d8d9")]
	var body := BoxMesh.new()
	body.size = Vector3.ONE
	body.material = _paint
	var projected := PlaneMesh.new()
	projected.size = Vector2(3.55, 1.42)
	projected.material = _headlamps
	for i in range(spacing.size()):
		var enamel: Color = styles[i % styles.size()].srgb_to_linear()
		enamel.a = 0
		var points: Array[Transform3D] = []
		var tints: Array[Color] = []
		var cabin := 0.61 if i % 3 == 0 else 0.43
		var parts := [
			[Vector3(0, 0.118, 0), Vector3(0.86, 0.136, 0.37), enamel],
			[Vector3(-0.034, 0.223, 0), Vector3(cabin, 0.090, 0.318), Color(0.017, 0.03, 0.044, 0)],
			[Vector3(-0.05, 0.27, 0), Vector3(cabin - 0.09, 0.027, 0.325), enamel],
			[Vector3(-0.06, 0.219, 0), Vector3(0.027, 0.089, 0.322), enamel],
		]
		for side: float in [-1.0, 1.0]:
			parts.append([Vector3(side * 0.27, 0.055, 0), Vector3(0.11, 0.109, 0.382), Color(0.009, 0.009, 0.012, 0)])
			parts.append([Vector3(0.421, 0.165, side * 0.132), Vector3(0.052, 0.040, 0.087), Color(1, 0.78, 0.49, 3.8)])
			parts.append([Vector3(-0.421, 0.161, side * 0.132), Vector3(0.049, 0.043, 0.087), Color(1, 0.018, 0.008, 2.7)])
		if i % 4 == 1:
			parts.append([Vector3(0, 0.313, 0), Vector3(0.062, 0.058, 0.134), Color(1, 0.56, 0.14, 1.05)])
		for part in parts:
			points.append(Transform3D(Basis.IDENTITY.scaled(part[1]), part[0]))
			tints.append(part[2])
		var car := _add_batch(body, points, "Traffic", tints)
		car.rotation.y = PI if reverse else 0.0
		car.position = Vector3(-spacing[i] if reverse else spacing[i], TERRAIN_HEIGHT + 0.002, z)
		var pool := MeshInstance3D.new()
		pool.mesh = projected
		pool.position = Vector3(0.40, 0.031, 0)
		pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		car.add_child(pool)
		_traffic.append(car)


func _layer(rng: RandomNumberGenerator, layer_name: String, count: int, depth: float, spacing: float, hue: Color, low: float, high: float, offset := 0.0) -> void:
	var block := Node3D.new()
	block.name = layer_name
	add_child(block)
	for index in range(count):
		var x := offset + (float(index) - (count - 1) * 0.5) * spacing + rng.randf_range(-0.24, 0.24)
		var z := depth + rng.randf_range(-1.08, 1.08)
		if layer_name in ["CityBlocks", "SideStreets"] and absf(x - 4.5) < 3.6:
			continue
		if layer_name == "NearBuildings" and index in [3, 9]:
			continue
		var form := rng.randi_range(0, 3)
		var top := rng.randf_range(low, high)
		# Frame the landmark with taller business districts. Keep the sky behind
		# the antenna clear from both sides of the lounge.
		var sightline := x / -depth
		if layer_name == "Midtown":
			var district := {1: 8.0, 2: 13.8, 3: 9.1, 6: 12.6, 8: 8.7, 11: 11.0,
				12: 15.5, 13: 9.2, 15: 7.8, 16: 5.6, 17: 1.8, 18: 3.7, 19: 7.1,
				21: 12.5, 23: 10.8, 26: 17.3, 27: 13.3, 29: 8.2, 31: 11.5}
			top = district.get(index, top)
		elif depth <= -41.0 and absf(sightline - 0.13) < 0.15:
			top = minf(top, 0.026 * absf(depth) + rng.randf_range(-1.7, 0.65))
		elif depth == -41.0 and index in [7, 17]:
			top = 9.8 if index == 7 else 8.15
			form = 1 if index == 7 else 3
		elif depth == -54.5 and index in [2, 5, 8, 20, 22]:
			top = rng.randf_range(6.1, 10.8)
		elif depth <= -76.0 and absf(sightline) > 0.25 and rng.randf() < 0.25:
			top += rng.randf_range(2.0, 7.5)
		elif layer_name == "NearBuildings":
			if absf(x - 2.2) < 5.2:
				top -= 0.72
			elif absf(x) > 7.0:
				top += rng.randf_range(0.70, 4.7)
		var width := spacing * rng.randf_range(0.55, 0.82)
		var thickness := minf(4.5, spacing * rng.randf_range(0.58, 0.82))
		var height := top - TERRAIN_HEIGHT - 0.10
		var size := Vector3(width, height, thickness)
		var palette := [Color("897f7c"), Color("475a71"), Color("72737d"), Color("817d7b")]
		var tone := hue.lerp(palette[form], rng.randf_range(0.23, 0.87)).srgb_to_linear()
		var pitch := rng.randf_range(0.34, 0.41) if depth < -35.0 else rng.randf_range(0.40, 0.55)
		var structure := HavenGeometry.box(block, "Building", Vector3(x, top - height * 0.5, z), size, _facade) as MeshInstance3D
		structure.set_meta("city_footprint", size)
		structure.set_instance_shader_parameter("envelope", Vector4(width, height, thickness, pitch))
		structure.set_instance_shader_parameter("finish", Vector4(tone.r, tone.g, tone.b, form))
		_building_details(Vector3(x, top, z), size, form, pitch, rng)


func _building_details(top: Vector3, size: Vector3, form: int, pitch: float, rng: RandomNumberGenerator) -> void:
	var front := top.z + size.z * 0.5
	var street := top.y - size.y
	var detailed := top.z > -57.0
	var crown_height := rng.randf_range(0.24, 0.85) if form != 2 else 0.0
	var crown_width := size.x * rng.randf_range(0.48, 0.91)
	var crown := top + Vector3(0, crown_height, 0)
	if crown_height > 0:
		_detail("glass", top.lerp(crown, 0.5), Vector3(crown_width, crown_height, size.z * 0.77))
		_detail("metal", crown, Vector3(crown_width + 0.045, 0.048, size.z * 0.78))
	if top.y > 1.8:
		if rng.randf() < 0.33:
			var mast := crown + Vector3(crown_width * 0.24, 0, 0)
			_detail("metal", mast + Vector3.UP * 0.43, Vector3(0.039, 0.86, 0.039))
			_detail("beacon", mast + Vector3.UP * 0.86, Vector3.ONE * 0.060)
		for side: float in [-1.0, 1.0]:
			var lamp := crown + Vector3(side * crown_width * 0.455, 0.086, size.z * 0.36)
			_detail("beacon", lamp, Vector3.ONE * clampf(-top.z * 0.0017, 0.059, 0.13))
			_glint(lamp + Vector3(0, 0, 0.08), Vector2.ONE * (0.33 - top.z * 0.011), Color(1, 0.014, 0.008, 0.29))
		if crown_height > 0.36 and rng.randf() < 0.24:
			var row := Vector3(top.x, top.y + crown_height * 0.55, top.z + size.z * 0.388)
			_light_sign(row, crown_width * 0.63, minf(crown_height * 0.68, 0.31), "letter")
		elif top.y > 7.0 and form == 1:
			var parapet := crown + Vector3(0, 0.25, -size.z * 0.07)
			_detail("metal", parapet, Vector3(crown_width * 0.73, 0.48, size.z * 0.49))
			for i in range(-5, 6):
				var strip := parapet + Vector3(i * crown_width * 0.062, 0.03, size.z * 0.249)
				_detail("shop" if i % 4 else "glass", strip, Vector3(0.051, 0.22, 0.031))
	if not detailed:
		return
	for side: float in [-1.0, 1.0]:
		_detail("roof", top + Vector3(0, 0.071, side * (size.z * 0.5 - 0.048)), Vector3(size.x, 0.14, 0.096))
		_detail("roof", top + Vector3(side * (size.x * 0.5 - 0.045), 0.071, 0), Vector3(0.09, 0.14, size.z))
		_detail("metal", Vector3(top.x + side * (size.x * 0.5 - 0.043), top.y - size.y * 0.5, front + 0.02), Vector3(0.088, size.y, 0.080))
	if form == 1:
		for i in range(-2, 3):
			_detail("rail", Vector3(top.x + size.x * i * 0.171, top.y - size.y * 0.5, front + 0.009), Vector3(0.033, size.y, 0.026))
	elif form == 0 or form == 2:
		var projection := 0.21 if form == 2 else 0.105
		for row in range(1, int(size.y / pitch) - 1, 1 if form == 2 else 2):
			var sill := Vector3(top.x, top.y - row * pitch, front + projection * 0.44)
			_detail("balcony", sill, Vector3(size.x * 0.97, 0.038, projection))
			if form == 2:
				_detail("rail", sill + Vector3(0, 0.104, projection * 0.47), Vector3(size.x * 0.97, 0.019, 0.017))
				for post in range(-2, 3):
					_detail("metal", sill + Vector3(post * size.x * 0.233, 0.05, projection * 0.47), Vector3(0.018, 0.10, 0.018))
	var roof_center := crown + Vector3(-crown_width * 0.21, 0.12, -size.z * 0.14)
	var equipment := Vector3(crown_width * 0.35, 0.24, size.z * 0.32)
	_detail("metal", roof_center, equipment)
	for fan in range(3):
		_detail("glass", roof_center + Vector3(0, 0.13, equipment.z * (fan - 1) * 0.29), Vector3(equipment.x * 0.69, 0.021, equipment.z * 0.15))
	if top.z > -31.0:
		var shop := Vector3(top.x + rng.randf_range(-0.13, 0.13) * size.x, street, front + 0.041)
		var width := rng.randf_range(0.41, 0.67) * size.x
		var lamp := "shop" if rng.randf() > 0.36 else "letter"
		var lobby := form == 1 or form == 2
		var closed := lobby and sin(top.x) > 0.52
		_detail("slate", shop + Vector3.UP * 0.31, Vector3(width, 0.61, 0.081))
		for pane in range(6):
			var kind := lamp if rng.randf() > 0.47 else "entrance"
			if lobby:
				kind = "glass" if closed or pane in [0, 1, 4, 5] else "entrance"
			_detail(kind, shop + Vector3(width * (pane - 2.5) / 6.0, 0.25, 0.05), Vector3(width * 0.14, 0.33, 0.021))
		if lobby:
			_detail("metal", shop + Vector3(0, 0.52, 0.17), Vector3(width, 0.062, 0.36))
			_detail("entrance" if closed else lamp, shop + Vector3(0, 0.48, 0.33), Vector3(width * 0.82, 0.032, 0.026))
			if closed:
				return
		else:
			_detail("awning" if lamp == "shop" else "balcony", shop + Vector3(0, 0.58, 0.17), Vector3(width * 1.09, 0.19, 0.36))
			_light_sign(shop + Vector3(0, 0.58, 0.36), width * 0.66, 0.145, lamp)
			if form == 3:
				var blade := shop + Vector3(width * 0.57, 1.09, 0.22)
				_detail("slate", blade, Vector3(0.18, 0.88, 0.39))
				for stripe in range(4):
					_detail("sign", blade + Vector3(0, stripe * 0.19 - 0.28, 0.203), Vector3(0.135, 0.154, 0.018))
		_glint(shop + Vector3(0, 0.36, 0.38), Vector2(3.4, 2.4), Color(1.0, 0.53, 0.21, 0.24))
		_street_pools.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.9, 1, 0.67)), shop + Vector3(0, 0.037, 0.71)))


func _light_sign(origin: Vector3, width: float, height: float, kind: String) -> void:
	# Hand-drawn kana assembled as short luminous strokes on the awnings.
	const GLYPHS := {
		"コ": [Vector4(0, 1, 6, 1), Vector4(6, 1, 6, 6), Vector4(6, 6, 0, 6)],
		"ー": [Vector4(0, 3, 6, 3)],
		"ヒ": [Vector4(0, 0, 0, 5), Vector4(0, 3, 6, 1), Vector4(0, 5, 1, 6), Vector4(1, 6, 6, 6)],
		"ラ": [Vector4(1, 0, 5, 0), Vector4(0, 2, 6, 2), Vector4(6, 2, 5, 5), Vector4(5, 5, 2, 6)],
		"メ": [Vector4(5, 0, 3, 4), Vector4(3, 4, 0, 6), Vector4(1, 1, 6, 5)],
		"ン": [Vector4(0, 0, 2, 2), Vector4(0, 6, 4, 4), Vector4(4, 4, 6, 1)],
		"ソ": [Vector4(0, 0, 1, 3), Vector4(6, 0, 5, 4), Vector4(5, 4, 2, 6)],
		"ミ": [Vector4(0, 0, 6, 1), Vector4(1, 2.5, 5, 3.5), Vector4(0, 5, 6, 6)],
		"イ": [Vector4(6, 0, 0, 4), Vector4(3, 2, 3, 6)],
	}
	var names := ["ソラ", "ミライ"] if origin.y > -2.0 else ["コーヒー", "ラーメン", "ソラ"]
	var word: String = names[absi(roundi(origin.x * 31.7)) % names.size()]
	var unit := minf(width / (word.length() * 9.0), height / 7.0)
	for i in range(word.length()):
		var center := origin + Vector3.RIGHT * (i - (word.length() - 1) * 0.5) * unit * 9
		for stroke: Vector4 in GLYPHS[word[i]]:
			var a := center + Vector3(stroke.x - 3, 3 - stroke.y, 0) * unit
			var b := center + Vector3(stroke.z - 3, 3 - stroke.w, 0) * unit
			var line := Basis(Vector3.BACK, Vector2(b.x - a.x, b.y - a.y).angle())
			_detail(kind, a.lerp(b, 0.5), Vector3(a.distance_to(b) + unit * 0.45, unit, 0.016), line)


func _glint(origin: Vector3, size: Vector2, tint: Color) -> void:
	_glints.append(Transform3D(Basis.IDENTITY.scaled(Vector3(size.x, size.y, 1)), origin))
	_tints.append(tint)


func _street_tree(base: Vector3, size: float) -> void:
	_detail("metal", base + Vector3.UP * size * 0.38, Vector3(0.053, size * 0.76, 0.053))
	for j in range(7):
		var angle := (j + base.x) * 2.39
		var offset := Vector3(cos(angle) * 0.22, 0.71 + j * 0.051, sin(angle) * 0.22)
		var radius := (0.19 + 0.026 * sin(angle * 4.1)) * size
		_foliage.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1.32, 1.49, 1.07) * radius), base + offset * size))


func _approach() -> void:
	# The opening in the second row of blocks leads to a tree-lined plaza.
	var y := TERRAIN_HEIGHT + 0.136
	_detail("slate", Vector3(4.47, y, -26.61), Vector3(3.27, 0.024, 9.18))
	for i in range(7):
		var z := -22.7 - i * 1.27
		_detail("road", Vector3(4.47, y + 0.017, z), Vector3(0.038, 0.008, 0.52))
		for side: float in [-1.0, 1.0]:
			var verge := Vector3(4.47 + side * 1.55, y, z)
			_detail("concrete", verge, Vector3(0.14, 0.092, 1.27))
			if i % 2 == 0:
				_street_tree(verge + Vector3.RIGHT * side * 0.46, 1.24 + 0.34 * absf(sin(i * 3.67 + side)))
			else:
				var lamp := verge + Vector3.UP * 0.88
				_detail("metal", verge + Vector3.UP * 0.44, Vector3(0.036, 0.88, 0.036))
				_detail("shop", lamp, Vector3(0.108, 0.145, 0.108))
				_glint(lamp + Vector3(0, 0, 0.08), Vector2.ONE * 1.73, Color(1.0, 0.48, 0.17, 0.71))
				_street_pools.append(Transform3D(Basis.IDENTITY, verge + Vector3(-side * 0.37, 0.04, 0)))


func _streets() -> void:
	var y := TERRAIN_HEIGHT
	_approach()
	for z: float in [-13.0, -35.35, -48.8]:
		for column in range(-12, 13):
			var x := column * 3.64
			if absf(x - 4.5) < 2.0:
				continue
			_detail("metal", Vector3(x, y + 0.40, z - 0.42), Vector3(0.034, 0.80, 0.034))
			_detail("shop", Vector3(x, y + 0.81, z - 0.32), Vector3(0.12, 0.050, 0.28))
			_glint(Vector3(x, y + 0.86, z - 0.22), Vector2.ONE * 0.85, Color(1.0, 0.57, 0.22, 0.39))
			_street_pools.append(Transform3D(Basis.IDENTITY, Vector3(x, y + 0.018, z + 0.12)))
			if column % 2 == 0:
				_detail("concrete", Vector3(x + 1.35, y + 0.14, z - 0.72), Vector3(0.66, 0.08, 0.40))
				_street_tree(Vector3(x + 1.35, y + 0.18, z - 0.72), 0.9 + 0.14 * sin(x))
	for crossing: float in [-12.3, 12.3]:
		for stripe in range(8):
			_detail("road", Vector3(crossing + stripe * 0.23, y + 0.016, -11.82), Vector3(0.12, 0.01, 2.07))
	for x: float in [-19.0, -13.7, -8.5, 11.1, 16.7, 22.9]:
		var floors := 2.5 + 0.8 * absf(sin(x))
		var z := -6.6 + 0.46 * sin(x * 0.9)
		var top := Vector3(x, y + floors, z)
		_detail("balcony", top - Vector3(0, floors * 0.50, 0), Vector3(3.7, floors, 3.0))
		_detail("roof", top, Vector3(3.84, 0.13, 3.13))
		_detail("metal", top + Vector3(-0.63, 0.17, -0.37), Vector3(0.85, 0.25, 0.57))
		_detail("shop", top + Vector3(0.8, -0.61, -1.51), Vector3(0.69, 0.21, 0.04))
		for side: float in [-1.0, 1.0]:
			_detail("concrete", top + Vector3(side * 1.82, 0.12, 0), Vector3(0.075, 0.17, 3.0))
			_detail("concrete", top + Vector3(0, 0.12, side * 1.46), Vector3(3.68, 0.17, 0.075))
		for strip in range(4):
			_detail("glass", top + Vector3(-0.91 + strip * 0.18, 0.31, -0.37), Vector3(0.093, 0.035, 0.48))
	var crown := SphereMesh.new()
	crown.radius = 1.0
	crown.height = 2.0
	crown.radial_segments = 8
	crown.rings = 4
	crown.material = HavenGeometry.glow(TRIM_COLORS.tree, 0.18)
	_add_batch(crown, _foliage, "StreetTrees")
	_foliage.clear()
	var pool := PlaneMesh.new()
	pool.size = Vector2(3.0, 3.1)
	var light_material := ShaderMaterial.new()
	light_material.shader = preload("res://assets/materials/street_light_pool.gdshader")
	light_material.render_priority = -5
	pool.material = light_material
	_add_batch(pool, _street_pools, "StreetLightPools")
	_street_pools.clear()


func _detail(kind: String, origin: Vector3, size: Vector3, basis := Basis.IDENTITY) -> void:
	if not _detail_boxes.has(kind):
		_detail_boxes[kind] = []
	_detail_boxes[kind].append(Transform3D(basis.scaled_local(size), origin))


func _flush_details() -> void:
	for kind in _detail_boxes:
		var lit := kind in ["shop", "letter", "beacon", "sign"]
		var material := HavenGeometry.glow(TRIM_COLORS[kind], 1.0 if lit else 0.065)
		if lit:
			_lit_materials.append(material)
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE
		mesh.material = material
		_add_batch(mesh, _detail_boxes[kind], "CityDetail_" + kind)
	_detail_boxes.clear()


func _add_batch(mesh: Mesh, points: Array, label: String, tints: Array[Color] = []) -> MultiMeshInstance3D:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = not tints.is_empty()
	batch.mesh = mesh
	batch.instance_count = points.size()
	for index in range(points.size()):
		batch.set_instance_transform(index, points[index])
		if not tints.is_empty():
			batch.set_instance_custom_data(index, tints[index])
	var visible_batch := MultiMeshInstance3D.new()
	visible_batch.name = label
	visible_batch.multimesh = batch
	visible_batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visible_batch)
	return visible_batch

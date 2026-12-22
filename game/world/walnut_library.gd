extends RefCounted

const Joinery := preload("res://world/display_joinery.gd")
const Foliage := preload("res://world/indoor_foliage.gd")
const LEVELS := [0.69, 1.23, 1.68]
const RUNS := [Rect2(-3.15,-0.185,6.30,0.37), Rect2(2.78,-1.915,0.37,1.73)]
const SLOTS := [Vector3(1.49,0.69,0),Vector3(1.51,1.23,0),Vector3(1.40,1.68,0),
	Vector3(-1.61,0.69,0),Vector3(-0.38,1.23,0),Vector3(0.40,1.68,0)]
var _walnut: Material
var _honey: Material
var _lining: Material
var _metal := HavenGeometry.surface(Color("a37a47"), 0.34, 0.66)
var _shadow := HavenGeometry.surface(Color("322421"), 0.52)
var _body: Node3D
var _lens: MeshInstance3D


func build(room: PrototypeRoom, host: StaticBody3D) -> void:
	_body = host
	_walnut = room._finish(Color("845234"), 1, 0.49)
	_honey = room._finish(Color("af784c"), 1, 0.51)
	_lining = room._finish(Color("69452e"), 1, 0.66)
	for run: Rect2 in RUNS:
		var center := run.get_center()
		HavenGeometry.add_collision(host,Vector3(center.x,1.11,center.y), Vector3(run.size.x,2.22,run.size.y))
	_illuminate(room, host)
	_console()
	_bridge()
	_corner()
	_vitrine()
	preload("res://world/reading_books.gd").new().walnut_wall(host, false)
	var objects := Joinery.new()
	objects._print(host,Vector3(-0.15,1.68,0.041),0.486,1)
	objects._print(host,Vector3(2.187,1.23,0.021),0.281,0)
	objects._vase(host,Vector3(2.59,1.68,0.04),1.27,Color("b49773"))
	objects._vase(host,Vector3(-1.328,1.68,0.011),0.78,Color("bbb499"))
	objects._vase(host,Vector3(2.21,0.69,0.018),1.24,Color("46534b"))
	objects._vase(host,Vector3(2.393,0.69,-0.052),0.74,Color("bea380"))
	Foliage.new(783).vine(host,Vector3(-2.58,2.23,-0.021),0.216,0.622,0)
	Foliage.new(867).vine(host,Vector3(1.344,2.23,-0.017),0.226,0.786,0)
	_compact_camera(Vector3(-0.93,1.23,0))
	_turntable(Vector3(-0.79,0.69,-0.019))
	_opal(Vector3(-1.951,0.69,0.0))
	_headphones(Vector3(-2.442,0.69,0.01))
	_return(host)
	room.set_light("wall",true,0.78,2800)


func _foot(x: float) -> void:
	for z: float in [-0.117,0.116]:
		_round("Bronze foot",Vector3(x,0.059,z),0.019,0.012,0.118,_shadow)
		_round("Ferrule",Vector3(x,0.017,z),0.014,0.013,0.028,_metal)


func _shelf(a: float, b: float, h: float, lit := true) -> void:
	var mid := (a+b)*0.5
	_box("Walnut ledge",Vector3(mid,h-0.018,-0.002),Vector3(b-a,0.036,0.356),_walnut)
	_box("Veneer reveal",Vector3(mid,h-0.017,-0.181),Vector3(b-a-0.006,0.018,0.004),_honey)
	if lit:
		_link(_box("Recessed LED",Vector3(mid,h-0.04,-0.121),Vector3(b-a-0.108,0.008,0.016),_metal))


func _partition(x: float, lower: float, upper: float) -> void:
	var height := upper-lower-0.036
	_box("Housing joint",Vector3(x,lower+height*0.5,0.001),Vector3(0.028,height,0.329),_walnut)


func _console() -> void:
	var olive := HavenGeometry.surface(Color("74734c"),0.57)
	var ivory := HavenGeometry.surface(Color("e5ccab"),0.51)
	_band("Radiused sideboard",Vector2(-1.06,0.4025),Vector2(4.18,0.575),0.106,0.04,-0.185,0.185,_walnut)
	_band("Walnut lining",Vector2(-1.06,0.4025),Vector2(4.12,0.512),0.076,2.06,0.144,0.167,_lining)
	for x: float in [-2.979,-1.827,-0.658,0.865]:
		_foot(x)
	for i in range(8):
		var x := -2.848 + i*0.511
		if i == 3:
			continue
		var finish := _walnut if i < 3 else (ivory if i == 7 else olive)
		var panel := _band("Flush front",Vector2(x,0.402),Vector2(0.505,0.482),0.064 if i in [0,7] else 0.008,0.2525,-0.18,-0.15,finish)
		if i >= 4:
			panel.set_meta("finish_base",finish)
		_box("Edge grip",Vector3(x,0.632,-0.185),Vector3(0.076,0.005,0.012),_metal)
	for x: float in [-1.56,-1.068]:
		_partition(x,0.155,0.69)
	# Individually sleeved LPs with a few leaning against the divider.
	for i in range(26):
		var x := -1.524+i*0.014
		var angle := 0.0 if i < 20 else -0.17
		var sleeve := _box("Pressed sleeve",Vector3(x-angle*0.172,0.343,-0.003+0.013*sin(i*3.1)),
			Vector3(0.012,0.374,0.318),[_shadow,ivory,_lining,olive,_honey][(7*i+floori(i/4.0))%5])
		sleeve.rotation.z = angle


func _bridge() -> void:
	# Float the centre shelves in front of the plaster with staggered uprights.
	_shelf(-2.696,1.032,1.23)
	_shelf(-1.464,1.032,1.68)
	for x: float in [-1.376, -0.536,0.578]:
		_box("Bronze standard",Vector3(x,1.167,0.148),Vector3(0.017,0.954,0.024),_metal)
	_partition(-0.716,1.23,1.68)
	_partition(0.624,1.23,1.68)
	_band("Floating niche",Vector2(-2.296,1.86),Vector2(1.708,0.74),0.146,0.042,-0.182,0.184,_walnut)
	_band("Niche back",Vector2(-2.296,1.86),Vector2(1.65,0.684),0.119,0.825,0.147,0.178,_lining)
	_partition(-2.221,1.532,2.225)
	_link(_box("Niche lighting",Vector3(-2.30,2.184,-0.117),Vector3(1.32,0.011,0.022),_metal))


func _corner() -> void:
	# Shelves meet the return without a double post at the inside corner.
	_box("Corner backing",Vector3(2.088,1.172,0.165),Vector3(2.124,2.114,0.04),_lining)
	_box("Return backing",Vector3(3.13,1.172,-0.029),Vector3(0.04,2.114,0.36),_lining)
	_box("Tall gable",Vector3(1.039,1.16,0.01),Vector3(0.039,2.04,0.345),_walnut)
	_shelf(1.019,3.15,0.155,false)
	_shelf(1.019,3.15,2.23)
	for y: float in LEVELS:
		_shelf(1.028,3.15,y,y>0.7)
	for y: float in [0.155,0.69,1.23,1.68,2.23]:
		_inside_radius(y)
	for joint: Vector3 in [Vector3(1.93,0.155,0.69),Vector3(1.804,0.69,1.23),
			Vector3(1.774,1.23,1.68),Vector3(2.107,1.68,2.23)]:
		_partition(joint.x,joint.y,joint.z)
	_foot(1.182)
	_foot(2.963)
	var moss := HavenGeometry.surface(Color("5b654d"),0.58)
	for x: float in [1.279,1.688]:
		_box("Linen drawer",Vector3(x,0.405,-0.01),Vector3(0.397,0.443,0.281),moss)
		_box("Leather pull",Vector3(x,0.571,-0.157),Vector3(0.08,0.021,0.024),_metal)


func _inside_radius(y: float) -> void:
	# A concave shelf fillet spans the corner without a square cut or post.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Vector3(2.785,y,-0.176)
	var down := Vector3.DOWN*0.036
	var p := c + Vector3.LEFT*0.18
	for i in range(1,25):
		var a := i*PI/48.0
		var q := c + Vector3(sin(a)-1.0,0,cos(a)-1.0)*0.18
		tool.set_normal(Vector3.UP)
		for v in [c,p,q]:
			tool.add_vertex(v)
		tool.set_normal(Vector3.DOWN)
		for v in [c+down,q+down,p+down]:
			tool.add_vertex(v)
		tool.set_normal(Vector3(-sin(a),0,-cos(a)))
		for v in [p,p+down,q,q,p+down,q+down]:
			tool.add_vertex(v)
		p = q
	var curve := MeshInstance3D.new()
	curve.mesh = tool.commit()
	curve.material_override = _walnut
	HavenGeometry.mount(_body,"Concave corner",Vector3.ZERO,curve,Vector3.ZERO)


func _return(host: StaticBody3D) -> void:
	_body = Node3D.new()
	_body.name = "Open return"
	host.add_child(_body)
	_body.position = Vector3(2.965,0,-0.865)
	_body.rotation.y = PI/2
	_band("Steamed end",Vector2(0.185,1.1725),Vector2(1.73,2.115),0.157,0.040,-0.185,0.185,_walnut,true)
	_band("Laminated edge",Vector2(0.185,1.1725),Vector2(1.708,2.093),0.146,0.006,-0.186,-0.181,_honey,true)
	_band("Return back",Vector2(0.178,1.1725),Vector2(1.686,2.055),0.127,0.843,0.15,0.182,_lining)
	_box("Corner fillet",Vector3(-0.655,1.173,0.164),Vector3(0.05,2.10,0.036),_lining)
	for y: float in LEVELS:
		_shelf(-0.684,1.013,y,y>0.7)
	_partition(0.38,0.155,0.69)
	_partition(-0.16,0.69,1.23)
	_partition(0.36,1.23,1.68)
	_partition(-0.10,1.68,2.23)
	_foot(0.859)
	_link(_box("Upper LED",Vector3(0.116,2.186,-0.118),Vector3(1.426,0.01,0.023),_metal))
	var objects := Joinery.new()
	objects._vase(_body,Vector3(0.69,0.155,0),1.24,Color("68746a"))
	objects._print(_body,Vector3(-0.431,0.69,0.027),0.316,1)
	objects._vase(_body,Vector3(-0.064,1.23,0),0.94,Color("c6ad86"))
	objects._vase(_body,Vector3(-0.448,1.68,0),1.28,Color("b18154"))
	objects._print(_body,Vector3(-0.317,2.23,0.057),0.312,0)
	preload("res://world/reading_books.gd").new().walnut_wall(_body,true)
	Foliage.new(771).vine(_body,Vector3(0.633,2.23,-0.017),0.252,0.733,0)


func _turntable(base: Vector3) -> void:
	_box("Turntable",base+Vector3.UP*0.042,Vector3(0.478,0.079,0.304),_shadow)
	_box("Deck",base+Vector3.UP*0.081,Vector3(0.467,0.013,0.299),_honey)
	var pivot := base+Vector3(0.042,0.103,0)
	_round("Platter",pivot,0.145,0.145,0.034,_metal)
	_round("Vinyl",pivot+Vector3.UP*0.019,0.143,0.143,0.006,_shadow)
	_round("Label",pivot+Vector3.UP*0.023,0.049,0.049,0.002,_honey)
	_round("Spindle",pivot+Vector3.UP*0.031,0.004,0.004,0.019,_metal)
	_round("Tonearm pivot",base+Vector3(-0.184,0.125,0.079),0.024,0.024,0.072,_metal)
	_box("Pick-up arm",base+Vector3(-0.174,0.163,-0.022),Vector3(0.008,0.009,0.207),_metal).rotation.y = -0.102
	_box("Cartridge",base+Vector3(-0.161,0.156,-0.114),Vector3(0.022,0.019,0.039),_shadow)


func _headphones(base: Vector3) -> void:
	_round("Stand",base+Vector3.UP*0.013,0.101,0.105,0.026,_shadow)
	_round("Stand stem",base+Vector3.UP*0.182,0.009,0.009,0.353,_metal)
	_box("Headband rest",base+Vector3.UP*0.355,Vector3(0.072,0.014,0.058),_walnut)
	for i in range(20):
		var angle := (i+0.5)*PI/20.0
		var p := base+Vector3(0.123*cos(angle),0.246+0.123*sin(angle),0)
		_box("Leather arch",p,Vector3(0.021,0.016,0.054),_shadow).rotation.z = angle-PI/2
	for side: float in [-1.0,1.0]:
		var at := base+Vector3(side*0.106,0.195,0)
		_round("Headphone pad",at,0.075,0.075,0.052,_shadow).rotation.z = PI/2
		_round("Walnut ear cup",at+Vector3.RIGHT*side*0.031,0.062,0.062,0.022,_honey).rotation.z = PI/2


func _opal(base: Vector3) -> void:
	_round("Lamp base",base+Vector3.UP*0.009,0.083,0.086,0.018,_metal)
	_round("Tapered stem",base+Vector3.UP*0.084,0.039,0.066,0.151,_walnut)
	_round("Socket",base+Vector3.UP*0.168,0.030,0.033,0.052,_metal)
	var cap := MeshInstance3D.new()
	var globe := SphereMesh.new()
	globe.radius = 0.139
	globe.height = 0.204
	globe.is_hemisphere = true
	cap.mesh = globe
	HavenGeometry.mount(_body,"Opal dome",base+Vector3.UP*0.184,cap,Vector3.ZERO)
	_link(cap)
	_link(_round("Milk glass",base+Vector3.UP*0.177,0.139,0.134,0.017,_honey))


func _compact_camera(base: Vector3) -> void:
	_box("Leather camera", base+Vector3.UP*0.052, Vector3(0.163, 0.098, 0.072), _shadow)
	_box("Top plate", base+Vector3.UP*0.093, Vector3(0.166, 0.021, 0.073), _metal)
	_round("Shutter dial", base+Vector3(0.056,0.109,0), 0.015,0.015,0.012,_metal)
	for i in range(4):
		var r := 0.038 - i * 0.003
		var piece := _round("Lens ring", base+Vector3(-0.017,0.052,-0.042-i*0.014), r,r,0.015,_shadow if i%2 == 1 else _metal)
		piece.rotation.x = PI / 2


func _vitrine() -> void:
	_band("Showcase",Vector2(-2.918,1.097),Vector2(0.463,0.824),0.055,0.029,-0.183,0.182,_walnut)
	_box("Case back",Vector3(-2.917,1.092,0.158),Vector3(0.421,0.77,0.038),_lining)
	_band("Glazing bead",Vector2(-2.918,1.097),Vector2(0.403,0.762),0.035,0.016,-0.18,-0.155,_honey)
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://assets/materials/reeded_glass.gdshader")
	_box("Fluted glass",Vector3(-2.918,1.097,-0.159),Vector3(0.383,0.746,0.009),glass)
	_round("Bronze handle",Vector3(-2.724,1.079,-0.188),0.008,0.008,0.16,_metal)
	var objects := Joinery.new()
	for i in range(2):
		var y := 0.724+0.376*i
		_box("Glass shelf",Vector3(-2.918,y,0),Vector3(0.4,0.019,0.287),_walnut)
		_link(_box("Case diffuser",Vector3(-2.918,y+0.352,-0.092),Vector3(0.338,0.009,0.024),_metal))
		objects._vase(_body,Vector3(-2.926,y+0.01,0.008),0.96+0.16*i,Color("dfbd8f") if i == 0 else Color("a5ad8c"))


func _illuminate(room: PrototypeRoom, host: StaticBody3D) -> void:
	_lens = _box("Shelf diffuser",Vector3(1.038,1.384,-0.174),Vector3(0.014,0.008,0.012),_metal)
	var knob := StaticBody3D.new()
	knob.name = "Rotary dimmer"
	knob.position = Vector3(1.038,1.43,-0.178)
	knob.collision_layer = 2
	knob.collision_mask = 0
	host.add_child(knob)
	HavenGeometry.add_collision(knob,Vector3.ZERO,Vector3(0.16,0.14,0.16))
	FurnitureCatalog._round(knob,"Knurled brass",Vector3.ZERO,0.021,0.021,0.035,_metal).rotation.x = PI/2
	var light := OmniLight3D.new()
	light.position = Vector3(-1.953,0.978,-0.179)
	light.light_energy = 0.56
	light.light_specular = 0.28
	light.omni_range = 1.42
	host.add_child(light)
	for position: Vector3 in [Vector3(-2.867,1.389,-0.074),Vector3(-0.51,1.52,-0.16),
			Vector3(1.87,1.488,-0.257),Vector3(2.584,1.46,-1.108)]:
		var fill := OmniLight3D.new()
		fill.position = position - light.position
		fill.omni_range = 1.35
		fill.light_specular = 0.19
		fill.set_meta("linked_fill",0.37)
		light.add_child(fill)
	room.register_placed_light("wall",light,_lens,knob,"胡桃木书墙")
	room.placed_light_labels["wall"] = "胡桃木书墙"


func _link(piece: MeshInstance3D) -> void:
	piece.reparent(_lens)
	piece.set_meta("linked_diffuser",true)


func _round(label: String, p: Vector3, r: float, r2: float, h: float, mat: Material) -> MeshInstance3D:
	return FurnitureCatalog._round(_body,label,p,r,r2,h,mat)


func _box(label: String, p: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	return HavenGeometry.box(_body,label,p,size,mat) as MeshInstance3D


func _band(label: String, center: Vector2, size: Vector2, radius: float, width: float, front: float, back: float, mat: Material, open_end := false) -> MeshInstance3D:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	var bevel := minf(0.004, minf(width,back-front)*0.35)
	var solid := width >= size.x*0.5
	var section := [Vector4(0,back,1,0),Vector4(0,front+bevel,1,0),Vector4(bevel*0.29,front+bevel*0.29,0.707,-0.707),
		Vector4(bevel,front,0,-1),Vector4(width-bevel,front,0,-1),Vector4(width-bevel*0.29,front+bevel*0.29,-0.707,-0.707),
		Vector4(width,front+bevel,-1,0),Vector4(width,back,-1,0),Vector4(width,back,0,1),Vector4(0,back,0,1)]
	if solid:
		section = [Vector4(0,back,1,0),Vector4(0,front,1,0),Vector4(0,front,0,-1),Vector4(-1,front,0,-1),
			Vector4(-1,back,0,1),Vector4(0,back,0,1)]
	var steps := 17
	var count := 4*steps
	for layer in range(section.size()):
		var s: Vector4 = section[layer]
		for i in range(count):
			var quadrant := floori(float(i)/steps)
			var outer := Vector2(1 if quadrant in [0,3] else -1,1 if quadrant < 2 else -1)
			var n := Vector2.from_angle((quadrant+float(i%steps)/(steps-1))*PI*0.5)
			var p := center + (size*0.5-Vector2.ONE*radius)*outer + n*(radius-s.x)
			if open_end and i in [steps,steps*3-1]:
				p.x = center.x-size.x*0.5
			if s.x < 0:
				p = center
			vertices.append(Vector3(p.x,p.y,s.y))
			normals.append(Vector3(n.x*s.z,n.y*s.z,s.w))
			uv.append(p)
			if open_end and i >= steps and i < steps*3-1:
				continue
			if layer == 0 or (solid and layer == 4):
				continue
			var a := (layer-1)*count+i
			var b := (layer-1)*count+(i+1)%count
			indices.append_array(PackedInt32Array([a,b,b+count,a,b+count,a+count]))
	var part := MeshInstance3D.new()
	part.mesh = HavenGeometry._indexed_mesh(vertices,normals,uv,indices)
	part.material_override = mat
	HavenGeometry.mount(_body,label,Vector3.ZERO,part,Vector3.ZERO)
	return part

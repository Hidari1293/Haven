extends Node3D

# World space, X points back through the portal, Z toward the mix desk.
const FLOOR := Rect2(-13.58, 0.57, 6.07, 6.16)
const SEATS := ["StudioBench", "StudioLounge", "MixChair"]
const G := preload("res://world/geometry.gd")
const C := preload("res://world/furniture_catalog.gd")
var ceiling: StaticBody3D
var walnut: Material
var honey: Material
var felt: Material
var ink := G.surface(Color("242326"), 0.48, 0.24)
var brass := G.surface(Color("b98852"), 0.29, 0.68)
var ivory := G.surface(Color("e7dcca"), 0.37)
var keybeds := {"piano":[], "synth":[]}
var monitors: Array[Node3D] = []

func contains(p: Vector2) -> bool:
	return FLOOR.grow(-0.23).has_point(p) or Rect2(-7.78,3.12,0.83,1.06).has_point(p)

func build(room: PrototypeRoom, floor_mat: Material, plaster: Material, oak: Material) -> void:
	name = "MusicStudio"
	walnut = room._finish(Color("71442b"),1,0.45)
	honey = room._finish(Color("b37a4c"),1,0.4)
	felt = room._finish(Color("49433f"),2,0.92,2.0)
	var dark := room._finish(Color("514038"),3,0.86)
	for edge: Vector2 in [Vector2(-3.1,2.76),Vector2(4.54,7.1)]:
		var z := (edge.x + edge.y)*0.5
		G.box(self,"West wall",Vector3(-4.95,1.65,z),Vector3(0.2,3.4,edge.y-edge.x),plaster,true)
		G.box(self,"Skirting",Vector3(-4.82,0.063,z),Vector3(0.035,0.12,edge.y-edge.x),oak)
	G.box(self,"Lintel",Vector3(-4.95,2.91,3.65),Vector3(0.2,1.02,1.78),plaster,true)
	G.box(self,"Portal",Vector3(-4.94,2.41,3.65),Vector3(0.37,0.12,1.96),walnut)
	for z: float in [2.76,4.54]:
		G.box(self,"Rebated jamb",Vector3(-4.94,1.2,z),Vector3(0.37,2.4,0.12),walnut,true)
		G.box(self,"Inlay",Vector3(-4.75,1.2,z),Vector3(0.009,2.39,0.012),brass)
	G.box(self,"Flush saddle",Vector3(-5,-0.046,3.65),Vector3(0.37,0.095,1.72),honey,true)
	G.box(self,"Studio oak",Vector3(-8.15,-0.11,3.65),Vector3(6.2,0.219,6.3),floor_mat,true)
	ceiling = G.box(self,"Studio ceiling",Vector3(-8.15,3.12,3.65),Vector3(6.2,0.2,6.3),dark,true)
	G.box(self,"Live end",Vector3(-11.34,1.55,3.65),Vector3(0.18,3.1,6.6),dark,true)
	for z: float in [0.41,6.89]:
		G.box(self,"Lining",Vector3(-8.15,1.55,z),Vector3(6.2,3.1,0.18),dark,true)
		G.box(self,"Baseboard",Vector3(-8.15,0.08,z+signf(3-z)*0.11),Vector3(6.2,0.16,0.05),walnut)
	for side: int in [-1,1]:
		for i in 18:
			G.box(self,"Fluting",Vector3(-11.18,1.5,3.65+side*(1.38+i*0.1)),Vector3(0.11,3,0.058),honey if i%4 else walnut)
		G.box(self,"Broadband panel",Vector3(-11.17,1.55,3.65+side*1.04),Vector3(0.14,2.69,0.51),felt)
		G.box(ceiling,"Cloud",Vector3(0,-0.23,1.03*side),Vector3(4.15,0.12,0.86),felt)
		G.box(ceiling,"Rail",Vector3(0,-0.135,2.13*side),Vector3(5.2,0.063,0.048),ink)
		for x: float in [-2.12,0,2.12]:
			C._round(ceiling,"Spot",Vector3(x,-0.247,2.13*side),0.063,0.063,0.19,ink)
			C._round(ceiling,"Bezel",Vector3(x,-0.345,2.13*side),0.062,0.062,0.012,brass)
	G.box(self,"Diffuser frame",Vector3(-11.18,1.98,3.65),Vector3(0.15,1.16,1.57),walnut)
	for i in 13:
		for j in 9:
			var depth := 0.03+0.014*((i*i+j*j)%13)
			G.box(self,"End grain",Vector3(-11.11+depth*0.5,1.52+j*0.115,2.96+i*0.115),Vector3(depth,0.109,0.109),honey if (i+j)%3 else walnut)
	_desk(room)
	_piano(room)
	_lounge(room)
	_details()
	_accents(room)
	_warmth(room)
	_lighting(room)
	var probe := ReflectionProbe.new()
	probe.name = "StudioReflections"
	probe.position = Vector3(-8.15,1.48,3.65)
	probe.size = Vector3(6.26,3.1,6.36)
	probe.interior = true
	probe.cull_mask = 1 | 4 | 8
	probe.box_projection = true
	probe.intensity = 0.56
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	add_child(probe)
	G.refine_furniture(self)

func _seat(room: PrototypeRoom, id: String, p: Vector3, yaw: float, width: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = p
	body.name = id
	body.rotation.y = yaw
	add_child(body)
	G.add_collision(body,Vector3(0,0.32,0),Vector3(width,0.64,width*0.84))
	room.register_seat(body,Vector3(0,1.16,0),-0.19)
	return body

func _desk(room: PrototypeRoom) -> void:
	var desk := G.box(self,"Mix console",Vector3(-8.05,0.76,6.34),Vector3(2.42,0.079,0.84),honey,true)
	desk.set_meta("play_id","MixChair")
	for side: int in [-1,1]:
		var x := 0.94*side
		G.box(desk,"Rack",Vector3(x,-0.40,0),Vector3(0.45,0.72,0.68),walnut,true)
		for i in 5:
			G.box(desk,"Module",Vector3(x,-0.14-i*0.112,-0.35),Vector3(0.41,0.103,0.03),ink)
			for k in 4:
				C._round(desk,"Gain",Vector3(x-0.135+k*0.09,-0.14-i*0.112,-0.38),0.02,0.02,0.027,brass).rotation.x = PI/2
		var speaker := Node3D.new()
		desk.add_child(speaker)
		speaker.position = Vector3(side*0.68,0.426,0.07)
		speaker.rotation.y = side*PI/6
		monitors.append(speaker)
		G.box(speaker,"Isolation plinth",Vector3(0,-0.306,0),Vector3(0.24,0.16,0.23),ink)
		G.box(speaker,"Monitor shell",Vector3.ZERO,Vector3(0.277,0.46,0.28),ink)
		for y: float in [-0.072,0.122]:
			var radius := 0.105 if y < 0 else 0.046
			for i in 3:
				C._round(speaker,"Driver",Vector3(0,y,-0.144-i*0.009),radius,radius,0.012,brass if i==1 else ink).rotation.x = PI/2
				radius *= 0.79 if i==0 else 0.39
			for bolt in 4:
				var angle := TAU*(bolt+0.5)/4
				var span := 0.113 if y<0 else 0.054
				C._round(speaker,"Baffle screw",Vector3(span*cos(angle),y+span*sin(angle),-0.145),0.005,0.005,0.008,brass).rotation.x = PI/2
			var dome := SphereMesh.new()
			dome.radius = 0.038 if y<0 else 0.019
			dome.height = dome.radius*1.2
			var cap := MeshInstance3D.new()
			cap.mesh = dome
			cap.material_override = G.surface(Color("454040"),0.33)
			cap.rotation.x = PI/2
			G.mount(speaker,"Dust cap",Vector3(0,y,-0.164),cap,Vector3.ZERO)
		G.box(speaker,"Power LED",Vector3(0,-0.202,-0.142),Vector3(0.018,0.005,0.004),G.glow(Color("81b6af"),0.6))
	G.box(desk,"Interface",Vector3(0.542,0.063,-0.221),Vector3(0.261,0.045,0.16),ink)
	G.box(desk,"Inset",Vector3(0.542,0.086,-0.221),Vector3(0.248,0.005,0.145),brass)
	G.box(desk,"Stand",Vector3(0,0.19,0.19),Vector3(0.084,0.3,0.08),ink)
	G.box(desk,"Display",Vector3(0,0.414,0.12),Vector3(0.99,0.485,0.062),ink)
	var screen := QuadMesh.new()
	screen.size = Vector2(0.95,0.438)
	screen.material = _art(false)
	var display := MeshInstance3D.new()
	display.mesh = screen
	display.rotation.y = PI
	G.mount(desk,"Arrangement",Vector3(0,0.42,0.086),display,Vector3.ZERO)
	G.box(desk,"Controller",Vector3(0,0.073,-0.24),Vector3(0.72,0.065,0.263),ink)
	_keys(desk,Vector3(0,0.11,-0.266),22,0.026,-1)
	for i in 8:
		C._round(desk,"Encoder",Vector3(0.46+(i%4)*0.055,0.105,-0.19-floorf(i/4.0)*0.065),0.018,0.018,0.04,ink)
	var chair := _seat(room,"MixChair",Vector3(-8.05,0,5.23),PI,0.56)
	C._round(chair,"Lift",Vector3(0,0.23,0),0.043,0.059,0.43,ink)
	for i in 5:
		var arm := Node3D.new()
		chair.add_child(arm)
		arm.rotation.y = i*TAU/5
		G.box(arm,"Spoke",Vector3(0,0.1,0.15),Vector3(0.037,0.032,0.31),ink)
		C._round(arm,"Roller",Vector3(0,0.048,0.28),0.048,0.048,0.044,ink).rotation.z = PI/2
	G.box(chair,"Seat cushion",Vector3(0,0.475,0),Vector3(0.53,0.113,0.48),felt)
	G.box(chair,"Backrest",Vector3(0,0.763,0.226),Vector3(0.49,0.57,0.105),felt).rotation.x = 0.14
	for x: float in [-0.28,0.28]:
		G.box(chair,"Armrest",Vector3(x,0.63,0.05),Vector3(0.066,0.057,0.32),walnut)
		G.box(chair,"Post",Vector3(x,0.55,0.145),Vector3(0.032,0.17,0.042),ink)
	G.box(self,"Absorber",Vector3(-8.05,1.69,6.72),Vector3(2.64,2.14,0.13),felt)
	G.box(self,"Floating shelf",Vector3(-8.05,2.07,6.53),Vector3(2.59,0.05,0.33),walnut)
	_records(Vector3(-9.18,2.095,6.54),18)
	preload("res://world/indoor_foliage.gd").new(65).vine(self,Vector3(-6.99,2.095,6.44),0.21,0.72,PI)


func _keys(parent: Node3D, p: Vector3, count: int, pitch: float, facing: int) -> void:
	var bed: Array = keybeds["piano" if facing>0 else "synth"]
	for i in count:
		var key := p+Vector3((i-(count-1)*0.5)*pitch,0,0)
		bed.append(G.box(parent,"Ivory key",key,Vector3(pitch*0.945,0.024,0.159),ivory))
		if i<count-1 and i%7 not in [1,4]:
			bed.append(G.box(parent,"Ebony key",key+Vector3(pitch*0.5,0.019,-0.031*facing),Vector3(0.014,0.024,0.096),ink))
	for key in bed:
		key.set_meta("rest_y",key.position.y)
	if facing<0:
		bed.reverse()

func _records(start: Vector3, count: int) -> void:
	var colors := [walnut,ivory,brass,ink,felt,honey]
	for i in count:
		var h := 0.29+0.009*(i%4)
		G.box(self,"Sleeve",start+Vector3(i*0.023,h*0.5,0),Vector3(0.021,h,0.29),colors[(i*i+3*i+i/3)%6])

func _piano(room: PrototypeRoom) -> void:
	var piano := G.box(self,"Stage piano",Vector3(-8.15,0.69,0.87),Vector3(1.59,0.138,0.48),walnut,true)
	piano.set_meta("play_id","StudioBench")
	G.box(piano,"Key bed",Vector3(0,0.075,0.08),Vector3(1.47,0.03,0.232),ink)
	_keys(piano,Vector3(0,0.104,0.09),52,0.0235,1)
	G.box(piano,"Fallboard",Vector3(0,0.147,-0.075),Vector3(1.42,0.11,0.13),ink)
	G.box(piano,"Music rest",Vector3(0,0.32,-0.127),Vector3(0.72,0.285,0.023),walnut).rotation.x = -0.2
	for i in 3:
		G.box(piano,"Damper",Vector3((i-1)*0.072,-0.637,0.073),Vector3(0.036,0.029,0.16),brass)
	var bench := _seat(room,"StudioBench",Vector3(-8.15,0,1.54),0,0.59)
	G.box(bench,"Padded stool",Vector3(0,0.458,0),Vector3(0.67,0.113,0.37),felt)
	for side: int in [-1,1]:
		G.box(piano,"Cheek",Vector3(side*0.724,-0.314,0),Vector3(0.081,0.64,0.42),walnut,true)
		G.box(bench,"Foot",Vector3(side*0.26,0.207,0),Vector3(0.054,0.415,0.287),walnut)
	G.box(self,"Vinyl cabinet",Vector3(-10.3,0.41,6.44),Vector3(1.03,0.82,0.55),walnut,true)
	for y: float in [0.055,0.44]:
		_records(Vector3(-10.74,y,6.27),39)
	preload("res://world/indoor_foliage.gd").new(89).vine(self,Vector3(-10.55,0.82,6.28),0.25,0.55,PI)

func _lounge(room: PrototypeRoom) -> void:
	var chair := _seat(room,"StudioLounge",Vector3(-6.12,0,1.67),0.79+PI/2,0.89)
	preload("res://world/club_chair.gd").new().build(chair,room,walnut,brass)
	C._round(self,"Cafe top",Vector3(-5.68,0.54,2.44),0.264,0.26,0.039,honey)
	C._round(self,"Stem",Vector3(-5.68,0.27,2.44),0.027,0.056,0.53,brass)
	C._round(self,"Base",Vector3(-5.68,0.024,2.44),0.18,0.19,0.04,ink)
	var base := StaticBody3D.new()
	add_child(base)
	base.position = Vector3(-5.68,0.27,2.44)
	G.add_collision(base,Vector3.ZERO,Vector3(0.37,0.54,0.37))

func _lighting(room: PrototypeRoom) -> void:
	for entry in [["mix",Vector3(-7.07,0.8,6.27),"制作台"],["vinyl",Vector3(-10.14,0.82,6.3),"唱片柜"],["tea",Vector3(-5.619,0.56,2.56),"休息角"]]:
		var p: Vector3 = entry[1]
		var lens := room._small_lamp(self,to_global(p),0.136,ink,ivory)
		var light := OmniLight3D.new()
		add_child(light)
		light.position = p+Vector3(0,0.4,0)
		light.light_energy = 0.69
		light.omni_range = 2.52
		var target := room._interaction(entry[0]+"Switch",to_global(p+Vector3.UP*0.23),Vector3.ONE*0.32)
		room.register_placed_light(entry[0],light,lens,target,entry[2])
		room.placed_light_labels[entry[0]] = entry[2]
		if entry[0] == "vinyl":
			var key := SpotLight3D.new()
			light.add_child(key)
			key.position = Vector3(-9.66,2.68,3.77)-light.position
			key.rotation.x = -PI/2
			key.spot_range = 4.8
			key.spot_angle = 68
			key.spot_angle_attenuation = 0.55
			key.light_specular = 0.18
			key.shadow_enabled = true
			key.light_size = 0.22
			key.shadow_blur = 1.5
			key.light_color = light.light_color
			key.light_energy = 1.56
			key.set_meta("linked_fill",1.56)
		if entry[0] == "mix":
			var fill := OmniLight3D.new()
			light.add_child(fill)
			fill.position = Vector3(-8.11,2.42,3.65)-light.position
			fill.light_energy = 0.42
			fill.light_color = light.light_color
			fill.omni_range = 4.65
			fill.set_meta("linked_fill",0.42)
			for side: int in [-1,1]:
				for x: float in [-2.12,0,2.12]:
					var bulb := C._round(lens,"Track lamp",Vector3.ZERO,0.049,0.049,0.009,lens.material_override)
					bulb.global_position = to_global(Vector3(-8.15+x,2.766,3.65+2.13*side))
					bulb.set_meta("linked_diffuser",true)
					bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# Original screen and paper artwork, generated once at room creation.
func _art(score: bool) -> Material:
	var img := Image.create(1024,512,false,Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 606
	if score:
		img.fill(Color("ebdec4"))
		for page in 2:
			var margin := 35+page*512
			img.fill_rect(Rect2i(margin+144,26,158,5),Color("443831"))
			for system in 5:
				var top := 76+system*88
				for row in 5:
					img.fill_rect(Rect2i(margin,top+row*7,439,2),Color("665448"))
				for note in 24:
					var x := margin+note*18
					var y := top+3*rng.randi_range(0,10)
					img.fill_rect(Rect2i(x,y,9,6),Color("362c23"))
					img.fill_rect(Rect2i(x+7,y-18,2,22),Color("362c23"))
					if note%6 == 0:
						img.fill_rect(Rect2i(x-3,top,2,30),Color("362c23"))
	else:
		img.fill(Color("1c2229"))
		for i in 48:
			img.fill_rect(Rect2i(134+i*16,42,1,455),Color("41404a") if i%4==0 else Color("29303b"))
		for i in 12:
			var tint := Color(["7a9c98","c38063","ad8bae","7d98b5","bba375"][i%5])
			var y := 48+i*37
			img.fill_rect(Rect2i(8,y,114,33),Color("38424c"))
			img.fill_rect(Rect2i(8,y,6,33),tint)
			img.fill_rect(Rect2i(23,y+5,rng.randi_range(30,76),3),Color("b6bec1"))
			for j in 4:
				img.fill_rect(Rect2i(23+14*j,y+17,9,8),tint if j==0 else Color("212633"))
			var cursor := 135+32*rng.randi_range(0,4)
			while cursor<820:
				var span := mini(32*rng.randi_range(2,6),897-cursor)
				img.fill_rect(Rect2i(cursor,y+1,span-3,31),tint.darkened(0.28))
				img.fill_rect(Rect2i(cursor,y+1,span-3,4),tint)
				for j in range(2,span-6,2):
					var h := rng.randi_range(1,11)
					if i<6:
						img.fill_rect(Rect2i(cursor+j,y+18-h,1,2*h),tint.lightened(0.37))
					elif j%8==2:
						img.fill_rect(Rect2i(cursor+j,y+8+h,7,2),tint.lightened(0.44))
				cursor += span+32*rng.randi_range(0,1)
		for i in 7:
			var x := 917+15*i
			img.fill_rect(Rect2i(x,68,10,408),Color("121a20"))
			var h := rng.randi_range(60,350)
			img.fill_rect(Rect2i(x,476-h,8,h),Color("74b999"))
			img.fill_rect(Rect2i(x,476-h,8,18),Color("ebbd7c"))
		img.fill_rect(Rect2i(418,32,2,468),Color("ffdc95"))
		for i in 28:
			img.fill_rect(Rect2i(22+i*32,11,19,11),Color("b78864") if i==5 else Color("515a65"))
	img.generate_mipmaps()
	var mat := G.surface(Color.WHITE,0.79 if score else 0.26)
	mat.albedo_texture = ImageTexture.create_from_image(img)
	if not score:
		mat.emission_enabled = true
		mat.emission_texture = mat.albedo_texture
		mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		mat.emission = Color.WHITE
		mat.emission_energy_multiplier = 0.68
	return mat

func _details() -> void:
	var green := G.glow(Color("8abfa3"),0.65)
	for side: int in [-1,1]:
		var x := -8.05+side*0.94
		for row in 5:
			var y := 0.62-row*0.112
			for k in 4:
				var center := Vector3(x-0.135+0.09*k,y,5.945)
				var angle := (k+row)*1.7
				G.box(self,"Dial mark",center+Vector3(0.012*sin(angle),0.012*cos(angle),0),Vector3(0.002,0.011,0.002),ivory).rotation.z = -angle
			G.box(self,"Signal",Vector3(x+0.176,y,5.97),Vector3(0.009,0.009,0.008),green)
		var page := G.box(self,"Sheet music",Vector3(-8.15+0.138*side,1.01,0.762),Vector3(0.277,0.266,0.008),ivory)
		page.rotation = Vector3(-0.2,-0.09*side,0)
		var paper := QuadMesh.new()
		paper.size = Vector2(0.275,0.263)
		paper.material = _art(true)
		var print_mesh := MeshInstance3D.new()
		print_mesh.mesh = paper
		G.mount(page,"Nocturne",Vector3(0,0,0.005),print_mesh,Vector3.ZERO)
		G.box(self,"Piping",Vector3(-8.15,0.46,1.54+side*0.185),Vector3(0.608,0.005,0.005),honey)
		for i in 5:
			C._round(self,"Tuft",Vector3(-8.15+(i-2)*0.113,0.514,1.54+side*0.074),0.009,0.009,0.006,walnut)
		G.box(self,"Cross brace",Vector3(-8.15,0.352,1.54+side*0.103),Vector3(0.52,0.054,0.025),walnut)
		var wire := Curve3D.new()
		wire.add_point(Vector3(x,0.84,6.59),Vector3.ZERO,Vector3(0,0,0.24))
		wire.add_point(Vector3(x,0.21,6.73),Vector3(0,0.41,0),Vector3(0,-0.23,0))
		wire.add_point(Vector3(-8.05,0.07,6.6),Vector3(side*0.41,0,0))
		var cable := CSGPolygon3D.new()
		var path := Path3D.new()
		path.curve = wire
		add_child(path)
		path.add_child(cable)
		var profile := PackedVector2Array()
		for j in 8:
			profile.append(Vector2(0.005,0).rotated(j*TAU/8))
		cable.polygon = profile
		cable.mode = CSGPolygon3D.MODE_PATH
		cable.path_node = NodePath("..")
		cable.path_interval = 0.042
		cable.material = ink
	for i in 3:
		var x := -8.45+0.377*i
		var jacket := G.box(self,"LP jacket",Vector3(x,2.253,6.54),Vector3(0.316,0.316,0.022),[walnut,felt,honey][i])
		jacket.rotation.x = 0.13
		C._round(jacket,"Vinyl",Vector3(0,0,-0.014),0.135,0.135,0.006,ink).rotation.x = PI/2
		C._round(jacket,"Centre label",Vector3(0,0,-0.019),0.048,0.048,0.006,[ivory,honey,brass][i]).rotation.x = PI/2
	var amp := G.box(self,"Bass combo",Vector3(-10.75,0.32,1.36),Vector3(0.41,0.621,0.63),ink,true)
	G.box(amp,"Tweed",Vector3(0.211,-0.043,0),Vector3(0.013,0.46,0.564),felt)
	for i in 32:
		G.box(amp,"Grille",Vector3(0.22,-0.043,-0.27+i*0.0174),Vector3(0.005,0.459,0.004),walnut)
	G.box(amp,"Preamp",Vector3(0.211,0.232,0),Vector3(0.021,0.069,0.559),brass)
	for i in 7:
		C._round(amp,"Pot",Vector3(0.235,0.231,-0.205+i*0.068),0.017,0.017,0.03,ink).rotation.z = PI/2
	G.box(amp,"Grip",Vector3(0,0.338,0),Vector3(0.045,0.031,0.218),walnut)
	for p: Vector3 in [Vector3(-9.55,0,1.04),Vector3(-5.56,0,6.04)]:
		var pot := G.box(self,"Planter support",p+Vector3.UP*0.143,Vector3(0.218,0.286,0.218),walnut,true)
		C._round(pot,"Stoneware",Vector3.ZERO,0.205,0.169,0.325,ivory)
		C._round(pot,"Soil",Vector3.UP*0.165,0.191,0.191,0.01,walnut)
		var plant := Node3D.new()
		pot.add_child(plant)
		plant.position.y = -0.143
		preload("res://world/indoor_foliage.gd").new(int(-p.x*123)).ficus(plant)


func _accents(room: PrototypeRoom) -> void:
	# Slatted side returns and concealed grazing lights frame the kit.
	for side: int in [-1,1]:
		var z := 3.65+side*3.078
		for i in 14:
			G.box(self,"Side slat",Vector3(-6.59+0.107*i,1.49,z),Vector3(0.053,2.98,0.093),walnut if i%3 else honey)
		var wash := OmniLight3D.new()
		add_child(wash)
		wash.position = Vector3(-10.64,1.13,3.65+side*1.74)
		wash.omni_range = 2.08
		wash.light_specular = 0.24
		wash.light_energy = 0.53
		var strip := G.box(self,"Recessed amber",Vector3(-11.08,1.44,3.65+side*1.318),Vector3(0.021,2.77,0.014),brass) as MeshInstance3D
		var id := "slats_left" if side>0 else "slats_right"
		var button := room._interaction(id,to_global(Vector3(-5.083,1.15,3.65+side*1.11)),Vector3(0.13,0.19,0.14))
		G.box(button,"Rocker",Vector3.ZERO,Vector3(0.044,0.122,0.079),brass)
		room.register_placed_light(id,wash,strip,button,"鼓墙")
		room.placed_light_labels[id] = "鼓墙 · 左" if side>0 else "鼓墙 · 右"
		room.set_light(id,true,0.86,2450)
	# Listening corner and record display.
	for i in 2:
		var shelf := G.box(self,"Sleeve ledge",Vector3(-10.31,1.49+i*0.54,6.678),Vector3(1.26,0.041,0.23),honey)
		G.box(shelf,"Lip",Vector3(0,0.031,-0.109),Vector3(1.26,0.04,0.014),brass)
		for j in 3:
			var cover := G.box(shelf,"Cover",Vector3((j-1)*0.383,0.187,0.013),Vector3(0.334,0.334,0.021),[felt,ivory,walnut,honey][i+j])
			cover.rotation.x = 0.18
			C._round(cover,"Sun",Vector3(0,0.03,-0.013),0.091,0.091,0.004,[brass,ink,ivory][j]).rotation.x = PI/2
			for line in 3:
				G.box(cover,"Foil",Vector3(0,-0.09-line*0.015,-0.012),Vector3(0.21-line*0.042,0.004,0.004),brass)
	var stand := Node3D.new()
	add_child(stand)
	stand.position = Vector3(-8.98,0.801,6.22)
	C._round(stand,"Headset base",Vector3(0,0.014,0),0.101,0.109,0.028,walnut)
	C._round(stand,"Hanger",Vector3(0,0.15,0),0.009,0.012,0.29,brass)
	G.box(stand,"Hook",Vector3(0,0.301,-0.046),Vector3(0.041,0.022,0.128),walnut)
	for i in 22:
		var a := PI*(i+0.5)/22
		G.box(stand,"Headband",Vector3(0.106*cos(a),0.211+0.106*sin(a),-0.078),Vector3(0.012,0.018,0.039),ink).rotation.z = a
	for side: int in [-1,1]:
		for j in 3:
			var cup := C._round(stand,"Earcup",Vector3(side*(0.08+0.019*j),0.165,-0.078),0.053,0.053,0.021,[felt,ink,brass][j])
			cup.rotation.z = PI/2
			cup.scale.x = 1.21


func _warmth(room: PrototypeRoom) -> void:
	# Walnut returns, washable felt inserts and a low cove behind the drum riser.
	var rail := room._finish(Color("965f37"),1,0.39)
	var cloth := room._finish(Color("67554c"),2,0.88,3.8)
	var ceramic := G.surface(Color("928773"),0.31)
	var pale := room._finish(Color("e0bc84"),2,0.84,3.6)
	for i in 2:
		G.box(self,"Panel frame",Vector3(-8.15+(i*2-1)*0.947,1.86,0.535),Vector3(0.85,1.28,0.026),felt)
	for side: int in [-1,1]:
		G.box(self,"Panel reveal",Vector3(-11.08,1.54,3.65+side*1.04),Vector3(0.034,2.52,0.46),cloth)
		for h: float in [0.28,2.80]:
			G.box(self,"Walnut cap",Vector3(-11.05,h,3.65+side*1.04),Vector3(0.047,0.037,0.48),rail)
		G.box(self,"Inset pilaster",Vector3(-5.093,1.5,3.65+side*2.08),Vector3(0.08,3,1.93),walnut)
		for j in 3:
			var z := 3.65+side*(1.5+j*0.59)
			G.box(self,"Wool pad",Vector3(-5.153,1.71,z),Vector3(0.067,1.99,0.55),cloth)
			G.box(self,"Pin rail",Vector3(-5.16,0.59,z),Vector3(0.07,0.034,0.57),brass)
		for h: float in [0.21,2.93]:
			G.box(self,"Studio cornice",Vector3(-8.15,h,3.65+side*3.09),Vector3(6.18,0.084,0.088),rail)
	# The machine rack and controller share a leather writing mat.
	G.box(self,"Leather pad",Vector3(-8.05,0.802,6.138),Vector3(1.49,0.004,0.418),felt)
	for side: int in [-1,1]:
		G.box(self,"Controller cheek",Vector3(-8.05+side*0.363,0.84,6.10),Vector3(0.021,0.08,0.262),rail)
		for i in 5:
			G.box(self,"Rack trim",Vector3(-8.05+side*0.94,0.561-i*0.112,5.982),Vector3(0.418,0.005,0.009),brass)
		G.box(self,"Rack lip",Vector3(-8.05+side*0.94,0.066,5.992),Vector3(0.46,0.099,0.053),walnut)
	for i in 8:
		C._round(self,"MIDI trim",Vector3(-8.285+i*0.065,0.875,6.187),0.013,0.014,0.027,brass)
		G.box(self,"Memory pad",Vector3(-8.37+(i%2)*0.036,0.878,6.031+floorf(i/2.0)*0.04),Vector3(0.028,0.013,0.033),[ceramic,honey,ivory][i%3])
	for i in 9:
		C._round(self,"Piano voice",Vector3(-8.68+i*0.039,0.847,0.865),0.011,0.011,0.013,brass).rotation.x = PI/2
	G.box(self,"Maker plate",Vector3(-8.15,0.844,0.866),Vector3(0.101,0.016,0.004),brass)
	var reading := G.box(self,"Score light",Vector3(-8.15,1.255,0.868),Vector3(0.54,0.032,0.052),brass)
	G.box(self,"Bent neck",Vector3(-8.15,1.063,0.677),Vector3(0.013,0.371,0.014),brass)
	G.box(self,"Bridge",Vector3(-8.15,1.247,0.767),Vector3(0.013,0.014,0.204),brass)
	var strip := G.box(reading,"Diffuser",Vector3(0,-0.017,0),Vector3(0.505,0.006,0.033),ivory) as MeshInstance3D
	var score_light := OmniLight3D.new()
	reading.add_child(score_light)
	score_light.position = Vector3(0,-0.071,0.146)
	score_light.light_energy = 0.106
	score_light.light_specular = 0.18
	score_light.omni_range = 1.13
	var rocker := room._interaction("ScoreSwitch",reading.global_position,Vector3(0.55,0.097,0.122))
	room.register_placed_light("score",score_light,strip,rocker,"谱灯")
	room.placed_light_labels["score"] = "电钢琴谱灯"
	room.set_light("score",true,0.79,3000)
	G.box(self,"Pedal rail",Vector3(-8.15,0.066,0.823),Vector3(1.45,0.118,0.098),walnut)
	G.box(self,"Resonance board",Vector3(-8.15,0.394,0.726),Vector3(1.44,0.41,0.055),walnut)
	for i in 6:
		G.box(self,"Veneer",Vector3(-8.15,0.219+i*0.066,0.757),Vector3(1.39,0.008,0.011),rail)
	# Flared linen standing lamp by the records.
	var root := StaticBody3D.new()
	add_child(root)
	root.position = Vector3(-10.65,0,5.44)
	G.add_collision(root,Vector3(0,0.75,0),Vector3(0.31,1.5,0.31))
	C._round(root,"Weighted foot",Vector3.UP*0.031,0.179,0.193,0.059,walnut)
	C._round(root,"Foot rim",Vector3.UP*0.06,0.164,0.174,0.011,brass)
	C._round(root,"Spindle",Vector3.UP*0.808,0.013,0.023,1.5,brass)
	var lens := C._round(root,"Linen shade",Vector3.UP*1.58,0.164,0.254,0.337,pale)
	(lens.mesh as CylinderMesh).cap_bottom = false
	(lens.mesh as CylinderMesh).cap_top = false
	for i in [-1,1]:
		var radius := 0.164 if i>0 else 0.254
		var rim := C._round(root,"Binding",Vector3.UP*(1.58+i*0.166),radius+0.003,radius+0.003,0.009,walnut)
		(rim.mesh as CylinderMesh).cap_bottom = false
		(rim.mesh as CylinderMesh).cap_top = false
	var bulb := OmniLight3D.new()
	root.add_child(bulb)
	bulb.position = Vector3.UP*1.52
	bulb.omni_range = 2.98
	bulb.light_energy = 0.94
	bulb.light_specular = 0.32
	room.register_placed_light("studio_linen",bulb,lens,root,"唱片落地灯")
	room.placed_light_labels["studio_linen"] = "唱片落地灯"
	room.set_light("studio_linen",true,0.88,2650)
	# Tea, open notebook and layered sleeves.
	C._round(self,"Saucer",Vector3(-5.78,0.568,2.395),0.088,0.065,0.016,ceramic)
	C._round(self,"Stoneware cup",Vector3(-5.78,0.618,2.395),0.055,0.039,0.09,ivory)
	C._round(self,"Tea",Vector3(-5.78,0.665,2.395),0.05,0.05,0.003,walnut)
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.022
	hoop.outer_radius = 0.033
	var handle := MeshInstance3D.new()
	handle.mesh = hoop
	handle.material_override = ivory
	handle.rotation.z = PI/2
	G.mount(self,"Loop",Vector3(-5.78,0.622,2.332),handle,Vector3.ZERO)
	for i in 3:
		G.box(self,"Pocket journal",Vector3(-5.58,0.567+0.009*i,2.356),Vector3(0.141,0.009,0.197),[walnut,ivory,ceramic][i]).rotation.y = 0.24
	for i in 2:
		var end := Vector3(-10.30,0.395+i*0.381,6.135)
		G.box(self,"LP divider",end,Vector3(1.045,0.041,0.081),rail)
		G.box(self,"LP label",end+Vector3.FORWARD*0.044,Vector3(0.124,0.023,0.005),brass)
	for x: float in [-10.807,-10.30,-9.793]:
		G.box(self,"LP stiles",Vector3(x,0.395,6.136),Vector3(0.032,0.79,0.08),rail)
	preload("res://world/indoor_foliage.gd").new(918).vine(self,Vector3(-9.84,2.052,6.655),0.149,0.84,PI)


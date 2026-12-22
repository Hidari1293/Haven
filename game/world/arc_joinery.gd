extends RefCounted

const G := preload("res://world/geometry.gd")
const C := preload("res://world/furniture_catalog.gd")
const Collection := preload("res://world/collected_objects.gd")
const Bedding := preload("res://world/bedding.gd")
const Flora := preload("res://world/indoor_foliage.gd")
const Joinery := preload("res://world/display_joinery.gd")
var room: PrototypeRoom
var wood: Material
var honey: Material
var leather: Material
var sage: Material
var brass := G.surface(Color("bd8953"),0.31,0.68)
var bronze := G.surface(Color("644329"),0.29,0.66)
var ivory := G.surface(Color("f4e6cd"),0.43)
var ink := G.surface(Color("292421"),0.49,0.16)

func build(home: PrototypeRoom) -> void:
	room = home
	wood = room._finish(Color("73432b"),1,0.4,1.4)
	honey = room._finish(Color("a06337"),1,0.38,1.2)
	leather = room._finish(Color("b87243"),6,0.54,1.45)
	sage = room._finish(Color("74744c"),5,0.93,1.6)
	_bed()
	_nook()
	_entry()
	_return_seat()
	_maple("ArcMaple",572)
	_maple("EntryMaple",421)
	_mat("EntryMat",Vector2(2.37,1.34))
	_mat("CloudMat",Vector2(3.37,3.58))

func _body(id: String, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = id
	room.add_child(b)
	G.add_collision(b,Vector3.UP*size.y*0.5,size)
	if size.y>0.05:
		var patch := PlaneMesh.new()
		patch.size = Vector2(size.x,size.z)*1.52
		var fade := ShaderMaterial.new()
		fade.shader = preload("res://assets/materials/contact_falloff.gdshader")
		_piece(b,"Floor contact",Vector3.UP*0.016,patch,fade).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return b

func _piece(parent: Node3D,label: String,p: Vector3,mesh: Mesh,mat: Material) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = mat
	G.mount(parent,label,p,item,Vector3.ZERO)
	return item

func _soft(parent: Node3D,p: Vector3,size: Vector3,r: float,mat: Material) -> MeshInstance3D:
	return _piece(parent,"Rolled edge",p,G._rounded_box(size,r,2),mat)

func _orb(parent: Node3D,p: Vector3,r: float,mat: Material) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radius = r
	shape.height = 2*r
	shape.radial_segments = 32
	shape.rings = 18
	return _piece(parent,"Globe",p,shape,mat)

# Sweep an eased rectangular section along a cubic spline. Distance along the
# centreline drives the veneer grain, including at the vertical returns.
func _bend(parent: Node3D,controls: Array,z: float,t: float,d: float,mat: Material=null, canopy:=false, backing:=false) -> MeshInstance3D:
	var points := PackedVector2Array()
	for k in range(0,controls.size()-3,3):
		var start: Vector2 = controls[k]
		for i in range(0 if k==0 else 1,25):
			points.append(start.bezier_interpolate(controls[k+1],controls[k+2],controls[k+3],i/24.0))
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var walk := 0.0
	if backing:
		# Close the triangular gaps between the stepped bays and the curved crest.
		var panel := PackedVector3Array()
		var flat := PackedVector3Array()
		var tex := PackedVector2Array()
		var faces := PackedInt32Array()
		for i in range(24,points.size()):
			var q := points[i]
			var k := panel.size()
			for height: float in [1.23,q.y]:
				panel.append(Vector3(q.x,height,z-d*0.5+0.025))
				flat.append(Vector3.BACK)
				tex.append(Vector2(height,q.x))
			if k>0:
				faces.append_array(PackedInt32Array([k-2,k-1,k,k,k-1,k+1]))
		_piece(parent,"Scribed back",Vector3.ZERO,G._indexed_mesh(panel,flat,tex,faces),wood)
	var bevel := minf(minf(t,d)*0.4,0.013)
	for i in points.size():
		var axis := (points[mini(i+1,points.size()-1)]-points[maxi(0,i-1)]).normalized()
		var up := Vector3(-axis.y,axis.x,0)
		var p := Vector3(points[i].x,points[i].y,z)
		if i>0:
			walk += points[i].distance_to(points[i-1])
		for j in 16:
			var a := (floorf(j/4.0)+(j%4)/3.0)*PI/2
			var n := up*cos(a)+Vector3.BACK*sin(a)
			var v := p+up*(t/2-bevel)*(1 if j<4 or j>=12 else -1)+Vector3.BACK*(d/2-bevel)*(1 if j<8 else -1)+n*bevel
			if canopy:
				var reach := smoothstep(1.68,3.19,p.y)*(0.41+0.88*smoothstep(-1.12,1.32,p.x))
				v.z += reach*smoothstep(-0.12,0.12,v.z-z)
			verts.append(v)
			norms.append(n)
			uv.append(Vector2(walk,v.z-z+(v-p).dot(up)))
			if i==points.size()-1 and j==15:
				for k in range(1,15):
					var end := i*16
					idx.append_array(PackedInt32Array([0,k+1,k,end,end+k,end+k+1]))
			if i>0:
				var b := i*16+j
				var c := i*16+(j+1)%16
				idx.append_array(PackedInt32Array([b-16,b,c,c,c-16,b-16]))
	if canopy:
		# Correct the front lip normals for the varying projection of the soffit.
		for i in points.size():
			for j in 8:
				var tangent := (verts[mini(i+1,points.size()-1)*16+j]-verts[maxi(0,i-1)*16+j]).normalized()
				var index := i*16+j
				norms[index] = norms[index].slide(tangent).normalized()
	var finish := mat
	if finish==null:
		finish = ShaderMaterial.new()
		finish.shader = preload("res://assets/materials/bent_oak.gdshader")
	return _piece(parent,"Steam bent veneer",Vector3.ZERO,G._indexed_mesh(verts,norms,uv,idx),finish)

func _lamp(body: Node3D,id: String,label: String,lens: MeshInstance3D,p: Vector3,energy: float,reach: float) -> OmniLight3D:
	var source := OmniLight3D.new()
	body.add_child(source)
	source.position = p
	source.light_energy = energy
	source.light_specular = 0.27
	source.omni_range = reach
	source.light_size = 0.13
	var button := StaticBody3D.new()
	body.add_child(button)
	button.position = body.to_local(lens.global_position)
	button.collision_layer = 2
	button.collision_mask = 0
	G.add_collision(button,Vector3.ZERO,Vector3(0.24,0.19,0.24))
	room.register_placed_light(id,source,lens,button,label)
	room.placed_light_labels[id] = label
	room.set_light(id,true,0.88,2670)
	return source

func _fill(source: OmniLight3D,offset: Vector3,energy: float,reach: float) -> void:
	var light := OmniLight3D.new()
	source.add_child(light)
	light.position = offset
	light.light_color = source.light_color
	light.light_energy = energy*0.88
	light.light_specular = 0.18
	light.omni_range = reach
	light.set_meta("linked_fill",energy)

func _paper(parent: Node3D,p: Vector3,r: float) -> MeshInstance3D:
	var lens := _orb(parent,p,r,ivory)
	lens.scale.y = 0.78
	for i in range(-7,8):
		var rim := TorusMesh.new()
		var radius := sqrt(1-pow(i/8.0,2))*r
		rim.outer_radius = radius+0.0017
		rim.inner_radius = radius-0.0017
		rim.rings = 36
		rim.ring_segments = 6
		_piece(lens,"Bamboo rib",Vector3.UP*i*r/8,rim,honey)
	return lens

func _mat(id: String,size: Vector2) -> void:
	var body := _body(id,Vector3(size.x,0.014,size.y))
	body.collision_layer = 2
	body.collision_mask = 0
	var plane := PlaneMesh.new()
	plane.size = size
	var wool := ShaderMaterial.new()
	wool.shader = preload("res://assets/materials/arc_rug.gdshader")
	_piece(body,"Contour weave",Vector3.UP*0.011,plane,wool)

func _art(parent: Node3D,p: Vector3,size: Vector2,landscape:=false) -> void:
	G.box(parent,"Satin frame",p,Vector3(size.x,size.y,0.035),bronze)
	G.box(parent,"Mat",p+Vector3.BACK*0.018,Vector3(size.x-0.027,size.y-0.027,0.006),ivory)
	var quad := QuadMesh.new()
	quad.size = size*0.88
	var print_mat := ShaderMaterial.new()
	print_mat.shader = preload("res://assets/materials/arc_print.gdshader")
	print_mat.set_shader_parameter("landscape",landscape)
	_piece(parent,"Textile print",p+Vector3.BACK*0.022,quad,print_mat)

func _books(parent: Node3D,p: Vector3,w: float,h: float,stack:=false) -> void:
	var books := Collection.new(int(absf(p.x*381))+17)
	if stack:
		books.stack(Vector3.ZERO,3)
	else:
		books.volumes(-w/2,w,0,h,true)
	books.mount(parent,"Cloth bindings",p).rotation.y = PI


func _bed() -> void:
	var b := _body("ArcBed",Vector3(2.29,0.65,2.37))
	G.add_collision(b,Vector3(0,0.72,-1.0),Vector3(3.10,1.42,0.37))
	_soft(b,Vector3(0,0.128,0.02),Vector3(2.08,0.23,2.12),0.09,wood)
	_soft(b,Vector3(0,0.221,0),Vector3(2.31,0.15,2.37),0.067,honey)
	_soft(b,Vector3(0,0.231,0),Vector3(2.315,0.032,2.373),0.014,wood)
	_soft(b,Vector3(0,0.462,0.01),Vector3(2.15,0.37,2.14),0.141,ivory)
	var drape := Node3D.new()
	b.add_child(drape)
	drape.rotation.y = PI
	drape.scale.x = 1.167
	var duvet := room.bedroom._soft(drape,"Duvet",Vector3.ZERO,Vector3(2.410,0.1,1.897),Color("f4e7d3"))
	duvet.material_override.set_shader_parameter("check_pattern",0.008)
	duvet.material_override.set_shader_parameter("washed_linen",true)
	duvet.mesh = Bedding.blanket(false,true)
	var throw := room.bedroom._soft(drape,"Sage throw",Vector3.ZERO,Vector3(2.548,0.024,0.57),Color("804930"))
	throw.material_override.set_shader_parameter("chunky",true)
	throw.mesh = Bedding.blanket(true,true)
	_piece(drape,"Knotted tassels",Vector3.ZERO,Bedding.fringe(true),room._finish(Color("97572f"),2,0.95))
	for side: int in [-1,1]:
		var rear := room.bedroom._soft(b,"Pillow",Vector3(side*0.504,0.906,-0.785),Vector3(0.98,0.273,0.59),Color("ddc4a1"))
		rear.material_override.set_shader_parameter("check_pattern",0.015)
		rear.rotation = Vector3(1.14,side*0.09,0.067*side)
		var pillow := room.bedroom._soft(b,"Pillow",Vector3(side*0.461,0.849,-0.516),Vector3(0.93,0.267,0.513),Color("f8e6cd"))
		pillow.material_override.set_shader_parameter("check_pattern",0.009)
		pillow.material_override.set_shader_parameter("washed_linen",true)
		pillow.rotation = Vector3(0.89+side*0.079,side*0.116,-side*0.094)
	var accent := room.bedroom._soft(b,"Lumbar cushion",Vector3(0.068,0.843,-0.291),Vector3(0.74,0.209,0.305),Color("62603a"))
	accent.rotation = Vector3(1.14,0.09,0.066)
	room.register_seat(b,Vector3(-0.21,1.087,-0.61),0.38)
	room.seats["ArcBed"].rotation.y = PI
	for spec in [[0.308,1.04,-1.116,1.51,1.13,Color("a97550")],[-0.321,0.954,-1.014,1.65,0.94,Color("d4b591")]]:
		var pos := Vector3(spec[0],spec[1],spec[2])
		for layer in 2:
			var pad := _soft(b,pos+Vector3.BACK*0.054*layer,Vector3(spec[3]-0.041*layer,spec[4]-0.041*layer,0.61),0.292,wood if layer==0 else room._finish(spec[5],5,0.92))
			pad.scale.z = 0.20
	_bend(b,[Vector2(-1.56,0.56),Vector2(-1.29,0.56),Vector2(-1.13,0.55),Vector2(-1.11,0.79),Vector2(-1.07,1.31),Vector2(-1.03,1.406),Vector2(-0.70,1.406),Vector2(-0.34,1.406),Vector2(-0.25,1.394),Vector2(-0.11,1.55),Vector2(0.01,1.639),Vector2(0.99,1.686),Vector2(1.07,1.373),Vector2(1.121,1.14),Vector2(1.2,1.107),Vector2(1.56,1.107)],-1.061,0.066,0.251)
	_soft(b,Vector3(0,0.37,-1.078),Vector3(3.105,0.47,0.224),0.062,wood)
	_soft(b,Vector3(-1.333,0.564,-1.003),Vector3(0.46,0.072,0.392),0.031,honey)
	Joinery.new()._vase(b,Vector3(-1.477,0.60,-0.89),0.86,Color("d5c6a5"))
	G.box(b,"Shelf",Vector3(1.335,0.595,-1.007),Vector3(0.45,0.055,0.376),wood)
	G.box(b,"End cheek",Vector3(1.119,0.851,-1.015),Vector3(0.043,0.5,0.354),wood)
	_books(b,Vector3(1.332,0.623,-0.924),0.33,0.346)
	_art(b,Vector3(1.313,1.468,-1.131),Vector2(0.415,0.622))
	_books(b,Vector3(-1.354,0.603,-1.007),0.2,0.2,true)
	C._round(b,"Cord",Vector3(-1.385,2.305,-0.923),0.004,0.004,1.844,bronze)
	C._round(b,"Ceiling rose",Vector3(-1.385,3.221,-0.923),0.061,0.064,0.04,brass)
	var globe := _paper(b,Vector3(-1.385,1.358,-0.923),0.185)
	var light := _lamp(b,"cloud_lamp","云弧 · 纸灯",globe,Vector3(-1.373,1.293,-0.752),0.78,3.45)
	_fill(light,Vector3(1.477,0.37,-0.302),0.57,1.68)
	_fill(light,Vector3(1.58,1.32,1.16),0.59,3.79)
	_fill(light,Vector3(1.723,-0.042,2.824),0.61,2.97)
	light.get_child(2).light_specular = 0.08
	var bench := _body("ArcBench",Vector3(1.56,0.435,0.478))
	_soft(bench,Vector3(0,0.315,0),Vector3(1.57,0.077,0.46),0.035,wood)
	_soft(bench,Vector3(0,0.384,0),Vector3(1.547,0.116,0.444),0.055,leather)
	_soft(bench,Vector3(0,0.379,0),Vector3(1.552,0.009,0.449),0.004,room._finish(Color("8c4f32"),6,0.54))
	for z: float in [-0.196,0.196]:
		for side: int in [-1,1]:
			var loop := Node3D.new()
			bench.add_child(loop)
			loop.rotation.y = 0 if side==1 else PI
			_bend(loop,[Vector2(0.39,0.31),Vector2(0.56,0.31),Vector2(0.556,0.023),Vector2(0.648,0.023),Vector2(0.718,0.023),Vector2(0.723,0.108),Vector2(0.741,0.18),Vector2(0.779,0.304),Vector2(0.752,0.312),Vector2(0.62,0.312)],z,0.042,0.055)
			C._round(loop,"Rivet",Vector3(0.512,0.251,z+0.032),0.014,0.014,0.012,brass).rotation.x = PI/2
	for x: float in [-0.43,0.43]:
		_soft(bench,Vector3(x,0.441,0),Vector3(0.004,0.003,0.357),0.001,wood)
	for sx in [-1,1]:
		for sz in [-1,1]:
			var foot := PlaneMesh.new()
			foot.size = Vector2(0.295,0.175)
			var contact := ShaderMaterial.new()
			contact.shader = preload("res://assets/materials/contact_falloff.gdshader")
			_piece(bench,"Foot contact",Vector3(0.649*sx,0.017,0.196*sz),foot,contact).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.register_seat(bench,Vector3(0,1.157,0))

func _nook() -> void:
	var b := _body("ArcNook",Vector3(2.382,0.48,0.39))
	_bend(b,[Vector2(-1.195,1.107),Vector2(-0.739,1.107),Vector2(-0.99,0.51),Vector2(-0.452,0.51),Vector2(-0.115,0.51),Vector2(0.1,0.51),Vector2(0.33,0.51)],0,0.073,0.383)
	_bend(b,[Vector2(-0.932,0.94),Vector2(-1.048,1.185),Vector2(-1.132,1.355),Vector2(-1.132,1.931),Vector2(-1.132,2.856),Vector2(-0.692,3.187),Vector2(0.14,3.187),Vector2(0.54,3.187),Vector2(0.93,3.187),Vector2(1.336,3.187)],0,0.14,0.415,null,true)
	_art(b,Vector3(0.045,1.862,-0.162),Vector2(1.763,1.017),true)
	var lamp := G.box(b,"Gallery rod",Vector3(0.045,2.54,0.149),Vector3(1.408,0.039,0.058),brass)
	for x: float in [-0.442,0.442]:
		G.box(b,"Gallery arm",Vector3(x,2.54,-0.016),Vector3(0.021,0.026,0.32),bronze)
	var lens := G.box(b,"Art light",lamp.position-Vector3.UP*0.023,Vector3(1.386,0.009,0.047),ivory) as MeshInstance3D
	var light := _lamp(b,"arc_painting","织景画灯",lens,Vector3(0.035,2.242,0.323),0.39,2.52)
	_fill(light,Vector3(0.37,-0.908,0.49),0.36,2.49)
	_fill(light,Vector3(0.74,0.652,0.482),0.29,1.89)
	light.get_child(1).light_specular = 0.0
	var lamp2 := room._small_lamp(b,b.to_global(Vector3(-0.485,0.551,0.021)),0.13,brass,ivory)
	_lamp(b,"arc_pearl","阅读角 · 乳白球灯",lamp2,Vector3(-0.5,0.892,0.204),0.38,1.83)
	var plate := Vector3(-0.902,1.146,0.04)
	C._round(b,"Stem",plate+Vector3.UP*0.124,0.039,0.056,0.24,bronze)
	var cap := _orb(b,plate+Vector3.UP*0.241,0.153,brass)
	(cap.mesh as SphereMesh).is_hemisphere = true
	(cap.mesh as SphereMesh).height = 0.153
	var pool := C._round(b,"Dome lamp",plate+Vector3.UP*0.232,0.134,0.134,0.017,ivory)
	_lamp(b,"arc_dome","床边 · 铜灯",pool,plate+Vector3(0,0.198,0.153),0.39,2.26)
	Flora.new(436).vine(b,Vector3(-1.124,1.139,0.096),0.142,0.61,PI)
	var chair := _body("ArcChair",Vector3(0.925,0.71,0.88))
	preload("res://world/club_chair.gd").new().build(chair,room,wood,brass,true)
	for part: MeshInstance3D in chair.find_children("*","MeshInstance3D",true,false):
		if "back" in part.name or "seat" in part.name:
			part.material_override = sage
	for side: int in [-1,1]:
		var frame := Node3D.new()
		chair.add_child(frame)
		frame.position.x = side*0.432
		frame.rotation.y = PI/2
		_bend(frame,[Vector2(0.447,0.035),Vector2(0.447,0.949),Vector2(-0.136,0.902),Vector2(-0.222,0.495),Vector2(-0.256,0.35),Vector2(-0.319,0.118),Vector2(-0.375,0.028)],0,0.061,0.085)
	room.register_seat(chair,Vector3(0,1.119,0))
	var tea := _body("ArcTea",Vector3(0.464,0.548,0.464))
	C._round(tea,"Travertine",Vector3.UP*0.542,0.244,0.237,0.035,ivory)
	for i in 32:
		var a := i*TAU/32
		var rib := C._round(tea,"Flute",Vector3(cos(a)*0.131,0.266,sin(a)*0.131),0.014,0.021,0.515,ivory)
		rib.rotation = Vector3(-0.143*sin(a),0,0.143*cos(a))
	C._round(tea,"Core",Vector3.UP*0.267,0.094,0.17,0.518,ivory)
	C._round(tea,"Saucer",Vector3(-0.111,0.57,0.02),0.077,0.06,0.017,ivory)
	C._round(tea,"Teacup",Vector3(-0.111,0.615,0.02),0.054,0.034,0.074,ivory)
	C._round(tea,"Oolong",Vector3(-0.111,0.653,0.02),0.048,0.048,0.003,wood)
	for s in [-1,1]:
		G.box(tea,"Pages",Vector3(0.095+s*0.061,0.59,0),Vector3(0.125,0.021,0.179),ivory).rotation.z = 0.215*s


func _entry() -> void:
	var b := _body("ArcEntry",Vector3(3.342,1.58,0.51))
	var cane := ShaderMaterial.new()
	cane.shader = preload("res://assets/materials/cane.gdshader")
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://assets/materials/fluted_glass.gdshader")
	var j := Joinery.new()
	G.box(b,"Recessed toe",Vector3(0,0.068,0),Vector3(3.235,0.136,0.409),wood)
	for i in 3:
		var x := -1.078+i*1.078
		G.box(b,"Raised panel",Vector3(x,0.324,0),Vector3(1.074,0.446,0.498),wood)
		G.box(b,"Cane",Vector3(x,0.327,0.255),Vector3(1.008,0.354,0.019),cane)
		C._round(b,"Pull",Vector3(x,0.421,0.281),0.023,0.015,0.037,brass).rotation.x = PI/2
		var top: float = [2.633,2.052,1.556][i]
		G.box(b,"Back panel",Vector3(x,(top+0.52)*0.5,-0.227),Vector3(1.087,top-0.52,0.037),wood)
		for y: float in [0.568,1.074,1.578,2.12]:
			if y>top-0.12:
				continue
			G.box(b,"Dado",Vector3(x,y,0),Vector3(1.09,0.048,0.501),honey)
			G.box(b,"Fine edge",Vector3(x,y-0.01,0.253),Vector3(1.082,0.006,0.006),brass)
	for i in 4:
		var height: float = [2.494,2.44,1.864,1.492][i]
		G.box(b,"Gable",Vector3(-1.62+i*1.08,height/2+0.073,0),Vector3(0.051,height,0.512),wood)
	_bend(b,[Vector2(-1.634,0.15),Vector2(-1.634,0.75),Vector2(-1.634,2.01),Vector2(-1.634,2.354),Vector2(-1.634,2.816),Vector2(-0.981,2.891),Vector2(-0.468,2.516),Vector2(-0.082,2.167),Vector2(0.245,2.227),Vector2(0.573,1.992),Vector2(0.978,1.702),Vector2(1.615,1.883),Vector2(1.615,1.404)],0,0.096,0.552,null,false,true)
	for x: float in [-0.523,0.523]:
		G.box(b,"Patinated stile",Vector3(x,1.322,0.282),Vector3(0.026,1.451,0.035),brass)
	for y: float in [0.61,2.034]:
		G.box(b,"Slider track",Vector3(0,y,0.282),Vector3(1.06,0.023,0.035),bronze)
	G.box(b,"Reeded glass",Vector3(0,1.323,0.273),Vector3(1.027,1.399,0.011),glass)
	G.box(b,"Finger pull",Vector3(0.462,1.136,0.299),Vector3(0.019,0.146,0.033),brass)
	_books(b,Vector3(-0.07,0.598,0.148),0.776,0.381)
	_books(b,Vector3(0.167,1.105,0.134),0.54,0.337)
	_books(b,Vector3(-1.304,1.101,0.126),0.402,0.346)
	_books(b,Vector3(0.792,0.596,0.149),0.334,0.418)
	_art(b,Vector3(-1.196,1.847,-0.154),Vector2(0.407,0.452))
	j._vase(b,Vector3(-1.151,2.148,0.023),1.52,Color("cda577"))
	j._vase(b,Vector3(1.366,1.102,-0.057),0.97,Color("84735c"))
	var bowl := _orb(b,Vector3(-1.109,0.702,0.023),0.198,ceramic())
	bowl.scale.y = 0.565
	C._round(b,"Bowl rim",Vector3(-1.109,0.769,0.023),0.197,0.181,0.044,bronze)
	C._round(b,"Glazed bowl",Vector3(-1.109,0.796,0.023),0.177,0.177,0.012,ink)
	var loop := TorusMesh.new()
	loop.inner_radius = 0.064
	loop.outer_radius = 0.127
	_piece(b,"Carved ring",Vector3(-0.787,1.743,0.064),loop,ivory).rotation.x = PI/2
	for i in 3:
		for k in 3:
			G.box(b,"Sculpture",Vector3(1.132+i*0.094,0.65+k*0.096,0.106),Vector3(0.091,0.091,0.171),wood if (i+k)%2==0 else honey).rotation.y = (i+k)*0.51
	G.box(b,"Camera",Vector3(-0.808,1.213,0.053),Vector3(0.334,0.207,0.121),ink)
	for x: float in [-0.921,-0.694]:
		C._round(b,"Camera dial",Vector3(x,1.358,0.049),0.032,0.032,0.029,bronze)
	_soft(b,Vector3(-0.811,1.358,0.054),Vector3(0.114,0.068,0.108),0.021,ink)
	G.box(b,"Prism",Vector3(-0.808,1.322,0.053),Vector3(0.327,0.044,0.123),ceramic())
	for i in 4:
		C._round(b,"Camera lens",Vector3(-0.811,1.219,0.124+i*0.032),0.091-i*0.008,0.091-i*0.008,0.035,[ink,brass,ink,bronze][i]).rotation.x = PI/2
	C._round(b,"Lens glass",Vector3(-0.811,1.219,0.239),0.053,0.053,0.009,G.surface(Color("19232c"),0.08,0.53)).rotation.x = PI/2
	Flora.new(71).vine(b,Vector3(-0.718,2.147,0.168),0.183,0.548,PI)
	var lens := _paper(b,Vector3(0.874,1.31,0.041),0.168)
	C._round(b,"Lamp shoe",Vector3(0.874,1.141,0.041),0.082,0.097,0.082,brass)
	var light := _lamp(b,"arc_gallery","玄关 · 收藏廊",lens,Vector3(0.857,1.383,0.261),0.42,2.71)
	for pos: Vector3 in [Vector3(-1.089,2.469,0.211),Vector3(-1.084,1.864,0.221),Vector3(-1.093,1.388,0.257),Vector3(-1.093,0.931,0.227),Vector3(0,1.728,0.19),Vector3(0.144,0.893,0.136)]:
		_fill(light,pos-light.position,0.188,1.18)
	_fill(light,Vector3(-2.01,1.28,1.03),0.88,3.86)
	_fill(light,Vector3(-3.42,1.091,0.943),1.13,4.33)
	for i in 3:
		for y: float in [1.042,1.544,2.084]:
			if y>2.10-i*0.5:
				continue
			var strip := G.box(lens,"LED",Vector3.ZERO,Vector3(0.981,0.009,0.014),lens.material_override)
			strip.global_position = b.to_global(Vector3(-1.078+1.078*i,y,0.192))
			strip.scale.y /= lens.scale.y
			strip.set_meta("linked_diffuser",true)
	_soft(b,Vector3(-1.723,1.027,0.014),Vector3(0.211,0.058,0.343),0.028,wood)
	C._round(b,"Key dish",Vector3(-1.733,1.068,0.057),0.084,0.057,0.042,brass)
	for i in 27:
		G.box(room,"Door flute",Vector3(-3.454+i*0.0365,1.136,6.937),Vector3(0.029,2.167,0.024),wood if i%3 else honey)
	G.box(room,"Bar handle",Vector3(-2.645,1.055,6.891),Vector3(0.036,0.567,0.051),G.surface(Color("ffce7d"),0.34,0.37))
	for y: float in [0.87,1.24]:
		G.box(room,"Rose",Vector3(-2.645,y,6.913),Vector3(0.057,0.061,0.042),bronze)

func ceramic() -> Material:
	return G.surface(Color("c3ae91"),0.43,0.12)

func _return_seat() -> void:
	var b := _body("ArcSeat",Vector3(1.691,0.477,0.537))
	_soft(b,Vector3(0,0.356,0),Vector3(1.711,0.113,0.543),0.052,wood)
	_soft(b,Vector3(-0.16,0.464,0.018),Vector3(1.329,0.128,0.494),0.061,leather)
	_bend(b,[Vector2(-0.849,1.574),Vector2(-0.815,0.329),Vector2(0.244,1.235),Vector2(0.516,0.426),Vector2(0.538,0.359),Vector2(0.636,0.375),Vector2(0.832,0.375)],-0.201,0.062,0.12)
	C._round(b,"Bolster",Vector3(0.199,0.623,-0.109),0.101,0.101,0.448,sage).rotation.z = PI/2
	for x: float in [-0.313,-0.017]:
		_soft(b,Vector3(x,0.062,0.024),Vector3(0.144,0.071,0.276),0.034,room._finish(Color("91745b"),2,0.88)).rotation.y = -0.26
		_soft(b,Vector3(x-0.012,0.101,0.062),Vector3(0.126,0.042,0.126),0.02,ink).rotation.y = -0.26
	var lens := _paper(b,Vector3(0.675,0.669,0.01),0.162)
	for i in 3:
		C._round(b,"Leg",Vector3(0.675+cos(i*TAU/3)*0.079,0.487,0.01+sin(i*TAU/3)*0.079),0.006,0.008,0.172,bronze)
	var light := _lamp(b,"arc_lantern","玄关 · 矮灯",lens,Vector3(0.689,0.764,0.199),0.48,2.71)
	_fill(light,Vector3(-1.093,0.99,-0.342),0.49,1.934)
	_fill(light,Vector3(-1.091,1.581,-0.319),0.18,1.03)
	light.get_child(0).light_specular = 0.0
	var mirror := _orb(b,Vector3(-0.372,1.777,-0.182),0.39,brass)
	mirror.scale = Vector3(1,1.79,0.136)
	mirror.rotation.z = -0.117
	var panel := QuadMesh.new()
	panel.size = Vector2(0.98,1.48)
	var silver := ShaderMaterial.new()
	silver.shader = preload("res://assets/materials/entry_mirror.gdshader")
	var face := _piece(b,"Looking glass",Vector3(-0.372,1.777,-0.122),panel,silver)
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.init_mirror(face)
	for x: float in [0.194,0.47,0.728]:
		C._round(b,"Peg",Vector3(x,1.898,-0.136),0.023,0.027,0.156,honey).rotation.x = PI/2
	_bend(b,[Vector2(0.418,1.49),Vector2(0.425,2.023),Vector2(0.504,2.097),Vector2(0.623,1.483)],-0.117,0.017,0.022,ivory)
	_coat(b)
	var tote := _soft(b,Vector3(0.542,1.316,-0.096),Vector3(0.381,0.417,0.128),0.059,room._finish(Color("e6c995"),2,0.88))
	tote.rotation.z = 0.117
	room.register_seat(b,Vector3(-0.248,1.195,0))
	room.seats["ArcSeat"].rotation.y = PI


func _maple(id: String,seed_value: int) -> void:
	var tree := _body(id,Vector3(0.56,0.58,0.56))
	var clay := room._finish(Color("b59a7e"),3,0.91,2.8)
	for spec in [[0.0,0.06,0.169,0.188],[0.06,0.36,0.188,0.243],[0.36,0.50,0.243,0.219],[0.50,0.588,0.219,0.19],[0.588,0.61,0.194,0.194]]:
		C._round(tree,"Thrown stoneware",Vector3.UP*(spec[0]+spec[1])*0.5,spec[3],spec[2],spec[1]-spec[0],clay)
	C._round(tree,"Soil",Vector3.UP*0.611,0.174,0.174,0.008,ink)
	var leaves := Flora.new(seed_value)
	var rng := leaves._rng
	var bark := room._finish(Color("55412c"),1,0.83)
	for branch in 6:
		var angle := 2.4*branch+0.7
		var ray := Vector3(cos(angle)*0.852,0,sin(angle)*0.78)
		var tip := Vector3.UP*(2.86-0.185*branch)+ray*(0.48+0.05*branch)
		var base := Vector3.UP*0.609
		var last := base
		for step in range(1,10):
			var t := step/9.0
			var end := base.bezier_interpolate(Vector3(-0.06,1.2,0.03),tip-ray*0.55,tip,t)
			end += Vector3(sin(step*2.4+angle),0,cos(step*2.6))*0.027
			var stem := C._round(tree,"Bark",(end+last)*0.5,0.016-0.014*t,0.018-0.014*t,last.distance_to(end)+0.009,bark)
			stem.quaternion = Quaternion(Vector3.UP,(end-last).normalized())
			last = end
			if step<6: continue
			for fork in 3:
				var a := fork*2.1+angle+step
				var twig := end+Vector3(cos(a)*0.23,rng.randf_range(0.08,0.207),sin(a)*0.196)
				leaves._stem(end,twig,0.004)
				for j in 8:
					var yaw := a+2.4*j
					var origin := end.lerp(twig,0.42+j*0.082)
					var axis := Vector3(cos(yaw),rng.randf_range(0.03,0.77),sin(yaw))*rng.randf_range(0.082,0.159)
					leaves._leaf(origin,axis,rng.randf_range(-0.64,0.64),Color("52622b").lerp(Color("adc354"),rng.randf()))
	leaves._mount(tree,"Maple canopy")


func _coat(body: Node3D) -> void:
	var linen := room._finish(Color("515031"),5,0.95)
	for part: int in [-1,0,1]:
		var verts := PackedVector3Array()
		var uv := PackedVector2Array()
		for i in 26:
			var t := i/25.0
			var span := 0.027+0.121*smoothstep(0.0,0.27,t)+0.027*t
			for j in 48:
				var a := TAU*j/48
				var width := span if part==0 else 0.058
				var r := 1+0.127*sin(7*a+3*t)+0.071*sin(13*a-2*t)
				var x := 0.193+part*(span*1.01+0.04*sin(t*PI))+width*r*cos(a)
				var y := 1.91-t*0.89+0.032*cos(a*3)*t if part==0 else 1.80-0.758*t+0.033*part
				var z := -0.081+sin(a)*r*(0.097 if part==0 else 0.065)
				verts.append(Vector3(x-0.193,y+0.019*r*sin(4*a),z+0.081))
				uv.append(Vector2(j/48.0,t))
		_piece(body,"Olive linen",Vector3(0.193,0,-0.081),Bedding._grid(verts,uv,48,true),linen)
	for i in 4:
		_orb(body,Vector3(0.19,1.192+i*0.123,0.026),0.012,bronze)

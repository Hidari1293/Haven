extends Node3D

const MODEL := "res://assets/cream_kitten.glb"
enum Mood { WATCH, EXPLORE, APPROACH, RETREAT, SNIFF, REST, LOUNGE, NAP, LEAP }
const CUSHION := Vector3(1.84,0.423,-0.36)
const EDGE := Vector3(2.27,0.423,-0.43)
const FLOOR := Vector3(2.77,0,-1.12)
var cafe := false
const CAFE_FLOOR := Vector3(-1.03,0,-1.08)
const CAFE_EDGE := Vector3(-.46,.452,-.41)
const CAFE_CUSHION := Vector3(-.175,.458,-.211)
var curled := 0.0
var asleep := 0.0
var going_up := false
var first_visit := true
var rested := false
var mood := Mood.WATCH
var home: HavenHome
var rig: Skeleton3D
var timer := 2.0
var age := 0.0
var energy := 1.0
var heading := 0.0
var speed := 0.0
var phase := 0.0
var gaze := Vector3.ZERO
var query := PhysicsShapeQueryParameters3D.new()
var rng := RandomNumberGenerator.new()
var blink := 3.0


func _ready() -> void:
	home = get_parent()
	var model := (load(MODEL) as PackedScene).instantiate()
	add_child(model)
	rig = model.find_children("*", "Skeleton3D", true, false)[0]
	var coat := model.find_child("Overcoat", true, false) as MeshInstance3D
	coat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in coat.mesh.get_surface_count():
		var mat := coat.mesh.surface_get_material(i).duplicate() as StandardMaterial3D
		mat.cull_mode = BaseMaterial3D.CULL_BACK
		mat.rim_enabled = true
		mat.rim = 0.25
		coat.set_surface_override_material(i, mat)
	var shape := CylinderShape3D.new()
	shape.radius = 0.32
	shape.height = 0.32
	query.shape = shape
	query.collision_mask = 1
	query.exclude = [home.player.get_rid()]
	visible = false


func clear_at(point: Vector3) -> bool:
	query.transform = Transform3D(Basis.IDENTITY, point + Vector3.UP * 0.20)
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _spawn() -> void:
	visible = false
	var origin := home.player.position
	origin.y = 0
	for i in 48:
		var offset := Vector3.FORWARD.rotated(Vector3.UP, home.player.yaw + i * 2.4)
		var point := origin + offset * (1.45 + i * 0.05)
		if absf(point.x) < 6.9 and absf(point.z - 2) < 4.6 and clear_at(point):
			position = point
			rotation.y = atan2(-offset.x, -offset.z)
			heading = rotation.y
			visible = true
			return
	if clear_at(Vector3(1.45, 0, 5.65)):
		position = Vector3(1.45, 0, 5.65)
		visible = true


func _choose(distance: float, bearing: float) -> void:
	timer = rng.randf_range(1.6, 4.0)
	if distance < 0.68:
		mood = Mood.RETREAT
		heading = bearing + PI
	elif energy < 0.23:
		mood = Mood.REST
		timer = 8
	elif mood in [Mood.EXPLORE, Mood.APPROACH, Mood.RETREAT]:
		mood = Mood.SNIFF if rng.randf() < 0.55 else Mood.WATCH
	elif distance > 1.6 and distance < 5 and rng.randf() < 0.55:
		mood = Mood.APPROACH
		heading = bearing
	else:
		mood = Mood.EXPLORE
		heading = rotation.y + rng.randf_range(-1.8,1.8)
	for turn in [0.0, 0.9, -0.9, 1.8, -1.8, PI]:
		if clear_at(position + Vector3.BACK.rotated(Vector3.UP, heading + turn) * 0.38):
			heading += turn
			return
	mood = Mood.WATCH


func _physics_process(delta: float) -> void:
	if home.layout.visible:
		visible = false
		first_visit = true
		return
	var cafe_sofa := home.room.get_node_or_null("WindowCafe/CafeSofa") as Node3D
	if first_visit:
		cafe = cafe_sofa != null and not home.arguments.has("lounge-study")
	elif cafe_sofa and mood not in [Mood.LOUNGE,Mood.NAP,Mood.LEAP] and energy < 0.42:
		cafe = not home.room.seat.visible or position.distance_to(cafe_sofa.to_global(CAFE_FLOOR)) < position.distance_to(home.room.seat.to_global(FLOOR))
	var couch := cafe_sofa if cafe else home.room.seat
	var available := cafe or (couch.is_visible_in_tree() and home.layout._layout.has("Sofa"))
	if first_visit:
		first_visit = false
		if available:
			visible = true
			mood = Mood.LOUNGE
			timer = 7.0
			curled = 1
	if mood in [Mood.LOUNGE,Mood.NAP,Mood.LEAP]:
		if available:
			_couch(delta,couch)
			return
		visible = false
		mood = Mood.WATCH
		curled = 0
		asleep = 0
		rig.reset_bone_poses()
	if not visible or not clear_at(position):
		_spawn()
		if not visible:
			return
	age += delta
	timer -= delta
	if energy < 0.42 and available:
		var landing := couch.to_global(CAFE_FLOOR if cafe else FLOOR)
		if position.distance_to(landing)<0.04 and clear_at(landing):
			mood = Mood.LEAP
			going_up = true
			timer = 1.2
			return
		if clear_at(landing) and position.distance_to(landing)<5:
			var direction := position.direction_to(landing)
			if clear_at(position+direction*0.24):
				heading = atan2(direction.x,direction.z)
				mood = Mood.EXPLORE
				timer = 0.6
	var toward := home.player.position - position
	toward.y = 0
	var distance := toward.length()
	var bearing := atan2(toward.x, toward.z)
	if timer <= 0 or (distance < 0.68 and mood not in [Mood.RETREAT, Mood.SNIFF]):
		_choose(distance, bearing)
	if mood == Mood.APPROACH and distance < 1.12:
		mood = Mood.WATCH
		timer = 2.5
	var walking := mood in [Mood.EXPLORE, Mood.APPROACH, Mood.RETREAT]
	if walking:
		rotation.y = rotate_toward(rotation.y, heading, delta * 2.8)
	var pace := 0.52 if mood == Mood.RETREAT else 0.32
	speed = move_toward(speed, pace if walking and absf(angle_difference(rotation.y,heading)) < 0.45 else 0.0, delta*1.8)
	var step := global_basis.z * speed * delta
	if speed > 0 and clear_at(position + step):
		position += step
		phase += step.length() * TAU / 0.24
		energy = maxf(0, energy - delta * 0.038)
	elif speed > 0:
		speed = 0
		mood = Mood.SNIFF
		timer = 1.1
	if mood == Mood.REST:
		energy = minf(1, energy + delta * 0.10)
	var look := Vector3(0.08, sin(age)*0.15, 0)
	if mood == Mood.WATCH and distance < 3:
		look = Vector3(-0.54, clampf(angle_difference(rotation.y,bearing),-0.8,0.8),0.14*sin(age))
	elif mood in [Mood.SNIFF, Mood.REST]:
		look = Vector3(0.58+0.06*sin(age*6),0.2*sin(age*2),0)
	gaze = gaze.lerp(look, 1-exp(-5*delta))
	blink -= delta
	if blink < -0.12:
		blink = rng.randf_range(2.4, 6.0)
	_pose()


func _couch(delta: float, couch: Node3D) -> void:
	age += delta
	timer -= delta
	speed = 0
	var yaw := couch.global_rotation.y
	var base := couch.to_global(CAFE_CUSHION if cafe else CUSHION)
	var near := home.player.position.distance_to(base)<1.05 or (cafe and home.player.seat_id=="CafeSofa")
	var floor_point := couch.to_global(CAFE_FLOOR if cafe else FLOOR)
	if mood == Mood.LOUNGE and timer<=0:
		if rested and clear_at(floor_point) and not near and home.player.position.distance_to(floor_point)>0.65:
			mood = Mood.LEAP
			going_up = false
			rested = false
			timer = 1.2
		elif not near:
			mood = Mood.NAP
			timer = 24
	if mood == Mood.NAP and (timer<=0 or near):
		mood = Mood.LOUNGE
		timer = 5
		rested = true
		energy = 1.0
	asleep = move_toward(asleep,1.0 if mood==Mood.NAP else 0.0,delta*0.65)
	var turn := 1.0
	var flight := 1.0
	position = base
	if mood == Mood.LEAP:
		var t := clampf(timer/1.2 if not going_up else 1-timer/1.2,0,1)
		flight = minf(1,t/0.43)
		turn = smoothstep(0.43,0.86,t)
		position = floor_point.lerp(couch.to_global(CAFE_EDGE if cafe else EDGE),flight).lerp(base,turn)
		position.y += 1.29*flight*(1-flight)
		curled = smoothstep(0.65,1.0,t)
		if timer<=0:
			if going_up:
				mood = Mood.LOUNGE
				energy = 0.2
				timer = 4
			else:
				mood = Mood.EXPLORE
				heading = yaw+PI
				energy = 1
				timer = 1.5
				rig.reset_bone_poses()
				return
	var run := CAFE_FLOOR-CAFE_EDGE if cafe else FLOOR-EDGE
	var takeoff := atan2(run.x,-run.z)
	var start_yaw := -takeoff if going_up else PI-takeoff
	rotation.y = yaw+lerp_angle(start_yaw,2.19 if cafe else PI/2,turn)
	blink -= delta
	if blink< -0.12:
		blink = rng.randf_range(3,6)
	gaze = Vector3(0.03,0.23+0.16*sin(age*0.8),0.03).lerp(Vector3(0.13,0.98,-0.29),asleep)
	gaze.x += 0.22*sin(PI*flight)*(1 if not going_up else -1)
	_pose()
	_fold()


func _fold() -> void:
	var f := curled
	var breath := sin(age*2.7)*0.002
	var spine := rig.find_bone("Spine")
	rig.set_bone_pose_position(spine,rig.get_bone_rest(spine).origin+Vector3.UP*(-0.084+breath)*f)
	var head := rig.find_bone("Head")
	rig.set_bone_pose_position(head,rig.get_bone_rest(head).origin+Vector3(0.026*asleep,-0.032-0.036*asleep,0.005)*f)
	for side in ["L","R"]:
		var eye := rig.find_bone("Eye"+side)
		var openness := minf(rig.get_bone_pose_scale(eye).y,1-asleep+0.045)
		rig.set_bone_pose_scale(eye,Vector3(1,openness,1))
		for leg in ["Fore","Hind"]:
			var key: String = leg+side
			var angles := [0.38,-1.66,0.14,1.14] if leg=="Fore" else [-1.03,2.32,-2.28,0.99]
			for i in 4:
				var joint := rig.find_bone(key+["","Knee","Hock","Paw"][i])
				rig.set_bone_pose_rotation(joint,Quaternion(Vector3.RIGHT,float(angles[i])*f))
	# Place successive tail joints on an arc around the near haunch.
	var previous := Basis.IDENTITY
	for i in 8:
		var bone := rig.find_bone("Tail"+str(i))
		var rest := rig.get_bone_rest(bone).origin
		var tangent := rig.get_bone_rest(rig.find_bone("Tail"+str(i+1))).origin if i<7 else rest
		var angle := 1.58+i*0.39
		var direction := Vector3(sin(angle),-0.34 if i<3 else 0.0,-cos(angle)).normalized()
		var target := Basis(Quaternion(tangent.normalized(),direction))
		rig.set_bone_pose_rotation(bone,Quaternion.IDENTITY.slerp((previous.inverse()*target).get_rotation_quaternion(),f))
		previous = target


func _pose() -> void:
	rig.set_bone_pose_rotation(rig.find_bone("Head"),Quaternion.from_euler(gaze))
	for i in 8:
		var sway := sin(age*1.9-i*0.43)*0.085
		rig.set_bone_pose_rotation(rig.find_bone("Tail"+str(i)),Quaternion(Vector3.UP,sway))
	for side in ["L","R"]:
		var offset := 0.0 if side=="L" else PI
		var twitch := pow(maxf(0,sin(age*2.2+offset)),18)*0.22
		rig.set_bone_pose_rotation(rig.find_bone("Ear"+side),Quaternion(Vector3.UP,twitch))
		var open := 0.07 if mood==Mood.REST else clampf(absf(blink)*10,0.06,1.0)
		rig.set_bone_pose_scale(rig.find_bone("Eye"+side),Vector3(1,open,1))
		for leg in ["Fore","Hind"]:
			var key: String = leg+side
			var t := phase + offset + (0.0 if leg=="Fore" else PI*0.68)
			var weight := minf(1,speed/0.30)
			var swing := 0.35*sin(t)*weight
			var lift := maxf(0,cos(t))*weight
			var bend := lift*(0.63 if leg=="Fore" else -0.63)
			rig.set_bone_pose_rotation(rig.find_bone(key),Quaternion(Vector3.RIGHT,-swing+bend*0.5))
			rig.set_bone_pose_rotation(rig.find_bone(key+"Knee"),Quaternion(Vector3.RIGHT,-bend))
			rig.set_bone_pose_rotation(rig.find_bone(key+"Hock"),Quaternion(Vector3.RIGHT,bend*0.5))
			rig.set_bone_pose_rotation(rig.find_bone(key+"Paw"),Quaternion(Vector3.RIGHT,swing))

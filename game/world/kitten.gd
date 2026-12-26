extends Node3D

const MODEL := "res://assets/cream_kitten.glb"
enum Mood { WATCH, EXPLORE, APPROACH, RETREAT, SNIFF, REST }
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
		if absf(point.x + 1.2) < 5.7 and absf(point.z - 2) < 4.6 and clear_at(point):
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
		return
	if not visible or not clear_at(position):
		_spawn()
		if not visible:
			return
	age += delta
	timer -= delta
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

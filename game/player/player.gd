class_name HavenPlayer
extends CharacterBody3D

const EYE := 1.62
const SPEED := 2.4
const MOUSE_GAIN := 0.0022

var camera: Camera3D
var seated := false
var seat_id := ""
var enabled := true
var yaw := PrototypeRoom.SPAWN_YAW
var pitch := -0.11
var sensitivity := 1.0
var bob_amount := 0.35
var _standing_yaw := yaw
var _standing_pitch := pitch
var _view_target := Vector3.ZERO
var _view_motion: Tween
var _stride_phase := 0.0

signal footfall(point: Vector3)


func _ready() -> void:
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.7
	capsule.radius = 0.27
	collider.shape = capsule
	collider.position.y = capsule.height * 0.5
	add_child(collider)
	camera = Camera3D.new()
	camera.name = "Eye"
	camera.top_level = true
	camera.fov = 72.0
	camera.near = 0.055
	add_child(camera)
	camera.make_current()
	_update_view()


func _unhandled_input(event: InputEvent) -> void:
	if enabled and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw = wrapf(yaw - event.relative.x * MOUSE_GAIN * sensitivity, -PI, PI)
		pitch = clampf(pitch - event.relative.y * MOUSE_GAIN * sensitivity, -1.36, 1.36)


func _physics_process(delta: float) -> void:
	var input := Vector2.ZERO
	if enabled and not seated:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var movement := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, yaw) * SPEED
	velocity.x = movement.x
	velocity.z = movement.z
	if not seated:
		velocity.y = 0.0 if is_on_floor() else velocity.y - 9.8 * delta
		move_and_slide()
		var actual_speed := Vector2(get_real_velocity().x, get_real_velocity().z).length()
		if enabled and is_on_floor() and actual_speed > 0.22:
			var last := floori(_stride_phase / PI)
			_stride_phase += actual_speed * delta * 4.7
			if floori(_stride_phase / PI) != last:
				footfall.emit(global_position)
		else:
			_stride_phase = 0.0
	_update_view()


func _update_view() -> void:
	if _view_motion == null or not _view_motion.is_running():
		var step_offset := sin(_stride_phase * 2.0) * 0.018 * bob_amount
		camera.global_position = _view_target if seated else global_position + Vector3.UP * (EYE + step_offset)
		camera.rotation = Vector3(pitch, yaw, 0)


func sit(id: String, marker: Vector3, facing: float, look_down: float) -> void:
	if seated:
		return
	_standing_yaw = yaw
	_standing_pitch = pitch
	seated = true
	seat_id = id
	yaw = facing
	pitch = look_down
	_view_target = marker
	if _view_motion != null:
		_view_motion.kill()
	var turn := angle_difference(camera.rotation.y, yaw)
	var final_yaw := camera.rotation.y + turn
	var pivot := camera.global_position.lerp(marker, 0.46)
	pivot.y = camera.global_position.y - 0.09
	_view_motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_view_motion.tween_property(camera, "global_position", pivot, 0.43)
	_view_motion.parallel().tween_property(camera, "rotation", Vector3(pitch - 0.06, final_yaw - turn * 0.13, 0.025 * signf(turn)), 0.43)
	_view_motion.tween_interval(0.10)
	_view_motion.tween_property(camera, "global_position", marker, 0.56)
	_view_motion.parallel().tween_property(camera, "rotation", Vector3(pitch, final_yaw, 0), 0.56)


func stand() -> void:
	if not seated:
		return
	seated = false
	seat_id = ""
	yaw = _standing_yaw
	pitch = _standing_pitch
	_animate_view(global_position + Vector3.UP * EYE)


func _animate_view(destination: Vector3) -> void:
	if _view_motion != null:
		_view_motion.kill()
	_view_motion = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_view_motion.tween_property(camera, "global_position", destination, 0.42)
	var shortest_yaw := camera.rotation.y + angle_difference(camera.rotation.y, yaw)
	_view_motion.tween_property(camera, "rotation", Vector3(pitch, shortest_yaw, 0), 0.42)

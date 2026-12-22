extends SceneTree


func _initialize() -> void:
	call_deferred("_verify")


func _verify() -> void:
	var scene := load("res://assets/import_marker.glb") as PackedScene
	if scene == null:
		printerr("Imported calibration scene is missing")
		quit(1)
		return
	var model := scene.instantiate() as Node3D
	root.add_child(model)
	var cube := model.find_child("one_meter_cube", true, false) as MeshInstance3D
	var marker := model.find_child("forward_marker", true, false) as MeshInstance3D
	var animation_player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var geometry_ok := cube != null and marker != null
	if geometry_ok:
		geometry_ok = cube.get_aabb().size.is_equal_approx(Vector3.ONE) and is_equal_approx(cube.position.y, 0.5)
		geometry_ok = geometry_ok and is_equal_approx(marker.position.z, -0.75)
		geometry_ok = geometry_ok and cube.mesh.surface_get_material(0) != null
	var animation_ok := animation_player != null and animation_player.has_animation("marker_pulse")
	if animation_ok and geometry_ok:
		var animation := animation_player.get_animation("marker_pulse")
		animation_player.play("marker_pulse")
		animation_player.seek(animation.length / 2, true)
		animation_ok = marker.position.y > 0.52
	print("Calibration geometry/material/front: ", geometry_ok, " | animation sample: ", animation_ok)
	quit(0 if geometry_ok and animation_ok else 1)

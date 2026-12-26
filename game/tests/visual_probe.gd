extends Node

var _home: HavenHome
var _camera: Camera3D
var _dir := ""
var _failures: Array[String] = []
var _track_switch_memory := false
var _switch_video_peak := 0.0


func _ready() -> void:
	_home = get_parent() as HavenHome
	_dir = _home.arguments["evidence-dir"]
	if DisplayServer.get_name() == "headless" or not _dir.is_absolute_path() or DirAccess.make_dir_recursive_absolute(_dir) != OK:
		printerr("The visual probe requires a real renderer and an absolute evidence directory.")
		get_tree().quit(2)
		return
	call_deferred("_run")


func _process(_delta: float) -> void:
	if _track_switch_memory:
		_switch_video_peak = maxf(_switch_video_peak, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))


func _run() -> void:
	_home.overlay.visible = false
	await get_tree().create_timer(1.0).timeout
	_check(_home.room.sofa_imported, "room uses the sofa imported from Blender")
	_check(_home.room.furnishings_imported, "room uses the finished furniture group imported from Blender")
	_camera = Camera3D.new()
	_camera.fov = 70
	_camera.near = 0.055
	add_child(_camera)
	_camera.make_current()
	if _home.arguments.has("lounge-study") or _home.arguments.has("cafe-study"):
		if _home.arguments.has("cafe-study"):
			await _cafe_study()
		else:
			await _lounge_study()
		_home.sound.process_mode = Node.PROCESS_MODE_DISABLED
		for node in _home.find_children("*", "", true, false):
			if node is AudioStreamPlayer or node is AudioStreamPlayer3D:
				node.stop()
		await get_tree().create_timer(0.5).timeout
		_home.store.close()
		get_tree().quit(0 if _failures.is_empty() else 1)
		return
	if _home.arguments.has("kitten-study"):
		const Pet := preload("res://world/kitten.gd")
		var cat := _home.get_node("Kitten") as Pet
		_check(cat.visible and cat.rig.get_bone_count()==30,"kitten skin and rig")
		_check(cat.mood==Pet.Mood.LOUNGE,"awake on sofa")
		cat.timer = 0.01
		await get_tree().create_timer(1.9).timeout
		_check(cat.mood==Pet.Mood.NAP and cat.asleep>0.98,"settle to sleep")
		cat.timer = 0.01
		await get_tree().create_timer(1.9).timeout
		_check(cat.mood==Pet.Mood.LOUNGE and cat.asleep<0.01,"wake up")
		cat.timer = 0.01
		await get_tree().create_timer(1.28).timeout
		_check(cat.mood==Pet.Mood.EXPLORE and cat.position.y<0.01,"jump down")
		cat.energy = 0.3
		await get_tree().create_timer(1.55).timeout
		_check(cat.mood==Pet.Mood.LOUNGE and cat.position.y>0.40,"return to sofa")
		cat.mood = Pet.Mood.WATCH
		cat.rig.reset_bone_poses()
		cat.visible = false
		cat.energy = 1
		cat.timer = 10.0
		await get_tree().create_timer(0.2).timeout
		var start := cat.position
		await _capture("kitten",start+cat.basis*Vector3(0.35,0.60,0.81),start+Vector3.UP*0.21,36)
		cat.mood = Pet.Mood.EXPLORE
		cat.heading = cat.rotation.y
		cat.timer = 3.0
		await get_tree().create_timer(0.85).timeout
		_check(cat.position.distance_to(start)>0.1 and cat.clear_at(cat.position),"walk on clear ground")
		await _capture("stride",cat.position+cat.basis*Vector3(0.91,0.32,0.24),cat.position+Vector3.UP*0.19,36)
		_home.player.position = cat.position + cat.basis.z*0.55
		await get_tree().create_timer(0.25).timeout
		_check(cat.mood==Pet.Mood.RETREAT,"retreat from close player")
		_check(not cat.clear_at(Vector3(0,0,PrototypeRoom.REAR_Z)), "wall blocks kitten")
		var tick := Time.get_ticks_usec()
		for i in 120:
			await RenderingServer.frame_post_draw
		print("kitten FPS ",120000000.0/(Time.get_ticks_usec()-tick))
		_home.sound.process_mode = Node.PROCESS_MODE_DISABLED
		for node in _home.find_children("*", "", true, false):
			if node is AudioStreamPlayer or node is AudioStreamPlayer3D:
				node.stop()
		await get_tree().create_timer(0.35).timeout
		_home.store.close()
		get_tree().quit(0 if _failures.is_empty() else 1)
		return
	if _home.arguments.has("arc-study"):
		await _arc_study()
		_home.store.close()
		get_tree().quit(0 if _failures.is_empty() else 1)
		return
	if _home.arguments.has("studio-study"):
		var studio := _home.room.music_room
		var saved: Dictionary = _home.store.load_latest().get("furniture_layout",{})
		_check(not saved.is_empty(), "owner baseline loaded")
		var current := _home.layout.snapshot()
		for id in ["DrumKit","MarcusMillerStyleBass"]:
			_check(_home.layout._can_place(id,_home.layout._layout),"instrument clearance "+id)
		_home.layout.open()
		_check(not studio.ceiling.visible, "studio overhead open")
		_home.layout.close()
		_check(studio.ceiling.visible, "studio overhead closed")
		_camera.make_current()
		for key in saved:
			_check(current.has(key), "retained furniture key")
			if saved[key] is Array and current.has(key):
				for axis in 3:
					_check(is_equal_approx(saved[key][axis],current[key][axis]), "retained pose")
		_check(saved.size() == current.size(), "same furniture overrides")
		_home.room.toggle_light("vinyl")
		_check(not _home.room._fixtures["vinyl"].light.visible,"cabinet lamp off")
		_home.room.toggle_light("vinyl")
		await _capture("console",Vector3(-10.45,1.29,5.23),Vector3(-10.45,1.05,6.43),62)
		await _capture("kit",Vector3(-10.84,1.27,3.33),Vector3(-12.29,0.77,3.65),71)
		await _capture("sofa",Vector3(-4.45,1.58,-2.3),Vector3(-0.54,0.68,0.87),63)
		await _capture("entry",Vector3(-6.13,1.54,3.65),Vector3(-11,1.33,3.65),57)
		await _capture("lounge",Vector3(-8.54,1.22,2.03),Vector3(-11.78,1.14,4.58),69)
		await _capture("live",Vector3(-7.58,1.51,3.65),Vector3(-11,1.21,3.65),78)
		await _capture("mix",Vector3(-8.66,1.48,3.21),Vector3(-10.45,1.12,6.38),65)
		await _capture("piano",Vector3(-10.15,1.4,4.11),Vector3(-10.48,1.13,0.65),76)
		await _capture("living",Vector3(-4.85,1.63,5.35),Vector3(-0.95,1.14,-0.7),75)
		await _capture("wide",Vector3(2.8,1.62,4.42),Vector3(-2.46,1.23,-0.32),72)
		await _capture("bedroom",Vector3(5.5,1.56,1.36),Vector3(9.12,1.0,-1.01),75)
		await _capture("vanity",Vector3(9.99,1.6,-0.05),Vector3(7.08,1.04,2.23),75)
		await _capture("door",Vector3(-1.58,1.57,2.48),Vector3(-4.46,1.21,6.7),78)
		await _capture("corner",Vector3(-3.88,1.6,3.28),Vector3(-6.55,1.26,-1.23),68)
		await _capture("reading",Vector3(-0.87,1.49,2.8),Vector3(2.42,1.24,5.82),72)
		for i in 28:
			_check(_home._safe_position(Vector3(-6.65-i*0.16,0,3.65)), "studio route %d"%i)
		print("STUDIO perf ",await _benchmark())
		_home.room.set_curtains(true,false)
		await _capture("drapes",Vector3(-1.2,1.63,4.1),Vector3(-1.2,1.6,-3),63)
		_home.room.set_curtains(false,false)
		await _capture("listener",Vector3(-10.45,1.16,5.23),Vector3(-10.45,1.12,6.34),74)
		var audio := _home.sound
		var wave := AudioStreamWAV.new()
		var silence := PackedByteArray()
		silence.resize(44100)
		wave.data = silence
		audio.music.stream = wave
		audio.music.play()
		audio.set_floor_speakers(true)
		for monitor in studio.monitors:
			_check(monitor.get_node("Nearfield").playing,"nearfield routed")
		audio.set_floor_speakers(false)
		for monitor in studio.monitors:
			_check(not monitor.get_node("Nearfield").playing,"nearfield off")
		audio.music.stop()
		_home.player.position = Vector3(-10.43,0,4.12)
		_home._sit_at("MixChair")
		await get_tree().create_timer(0.8).timeout
		var state := _home.snapshot()
		_check(_home._save(state),"save studio seat")
		_home.player.stand()
		await get_tree().create_timer(0.8).timeout
		_home._restore_view(_home.store.load_latest())
		_check(_home.player.seat_id=="MixChair","restore studio seat")
		await _play_test()
		await _reference_views()
		_home.store.close()
		get_tree().quit(0 if _failures.is_empty() else 1)
		return
	if _home.arguments.has("cloud-study"):
		await _cloud_study()
		_home.store.close()
		get_tree().quit(0 if _failures.is_empty() else 1)
		return
	if _home.arguments.has("coffee-study"):
		await _exercise_coffee_clearance()
		_home.store.close()
		get_tree().quit(0 if _failures.is_empty() else 1)
		return
	if _home.arguments.has("photo-study") or _home.arguments.has("furniture-study"):
		if _home.arguments.has("furniture-study"):
			await _furniture_study()
		else:
			await _photo_study()
		_home.store.close()
		get_tree().quit(0 if _failures.is_empty() else 1)
		return
	await _capture("entry", Vector3(3.38, 1.67, PrototypeRoom.REAR_Z - 0.50), Vector3(-0.62, 1.12, -2.57))
	await _capture("sofa", PrototypeRoom.SEAT_EYE, Vector3(0.7, 0.99, -10))
	var near_point := Vector3(2, 1.10, -13)
	var far_point := Vector3(2, 1.10, -61)
	await _capture("window-left", Vector3(-0.64, 1.65, -1.78), Vector3(-0.24, 1.48, -11.78))
	var near_x := _camera.unproject_position(near_point).x
	var far_x := _camera.unproject_position(far_point).x
	await _capture("window-right", Vector3(0.64, 1.65, -1.78), Vector3(1.04, 1.48, -11.78))
	var near_shift := absf(_camera.unproject_position(near_point).x - near_x)
	var far_shift := absf(_camera.unproject_position(far_point).x - far_x)
	_check(near_shift > 3 * far_shift and far_shift > 1.0, "projected near point moves farther than the distant point")
	await _capture("music", Vector3(-2.38, 1.67, 0.06), Vector3(-4.0, 1.25, -2.91))
	await _capture("collection", Vector3(-2.38, 1.60, 1.55), Vector3(-4.17, 1.24, 0.39))
	await _capture("rear-aisle", Vector3(3.85, 1.66, 3.43), Vector3(-2.68, 0.78, 1.42))
	await _capture("rear-extension", Vector3(-3.8, 1.66, PrototypeRoom.REAR_Z - 0.43), Vector3(2.4, 0.88, 1.0))
	await _capture("desk", Vector3(2.78, 1.58, 0.64), Vector3(4.09, 1.04, -1.47))
	await _capture("glass-left", Vector3(-3.20, 1.66, -2.71), Vector3(-3.85, -5.6, -15.7))
	await _capture("glass-right", Vector3(3.72, 1.66, -2.71), Vector3(4.05, -5.6, -15.7))
	await _capture("window-edge-left", Vector3(-4.08, 1.65, -2.86), Vector3(-27.0, -2.5, -14.2))
	await _capture("window-edge-right", Vector3(4.08, 1.65, -2.86), Vector3(27.0, -2.5, -14.2))
	await _capture("tower-detail", Vector3(0.94, 1.68, -2.66), Vector3(4.38, 1.8, -34.0), 36.0)
	await _capture("holiday-corner", Vector3(0.55, 1.63, 3.72), Vector3(2.80, 1.03, 5.92))
	await _capture("music-annex", Vector3(-0.44, 1.65, 3.55), Vector3(-3.46, 0.65, 3.66))
	await _capture("bass-detail", Vector3(-1.55, 1.18, 2.66), Vector3(-3.58, 0.63, 2.72), 39.0)
	await _capture("drum-detail", Vector3(-1.95, 1.24, 4.82), Vector3(-3.53, 0.59, 4.28), 48.0)
	await _capture("floor-speakers", Vector3(0.82, 1.60, -0.36), Vector3(0.0, 0.72, 2.45))
	_check_city_footprints()
	_check_furnishing_compatibility()
	var performance := await _benchmark()
	await _exercise_player()
	await _exercise_furniture()
	await _exercise_world()
	await _exercise_bedroom()
	await _exercise_layout()
	await _exercise_keepsakes()
	await _exercise_computer_and_storage()
	await _exercise_furniture_groups()
	_home._open_menu()
	await get_tree().create_timer(0.3).timeout
	await _write_capture("menu")
	_check(_home.menu.visible and not _home.player.enabled, "menu uses the live room camera and suspends movement")
	_home.menu.enter_room.emit()
	await get_tree().create_timer(0.65).timeout
	_check(not _home.menu.visible and _home.player.camera.current, "enter room transfers the camera back to the player")
	var report := {
		"godot": Engine.get_version_info().string,
		"renderer": RenderingServer.get_current_rendering_method(),
		"adapter": RenderingServer.get_video_adapter_name(),
		"window": [get_window().size.x, get_window().size.y],
		"near_shift_px": near_shift, "far_shift_px": far_shift,
		"performance": performance, "switch_peak_video_bytes": _switch_video_peak, "failures": _failures,
	}
	var output := FileAccess.open(_dir.path_join("visual-report.json"), FileAccess.WRITE)
	if output != null:
		output.store_string(JSON.stringify(report, "\t"))
		output.close()
	else:
		_check(false, "write visual report")
	_home.store.close()
	print("Visual checks failed: ", _failures.size())
	get_tree().quit(0 if _failures.is_empty() else 1)


func _cloud_study() -> void:
	var layout := _home.layout
	var source: Dictionary = _home.store.load_latest()
	_check(_home.player.seated == source.seated and _home.player.seat_id == source.seat_id, "restore saved posture after physics sync")
	_check(_home.player.position.distance_to(Vector3(source.position[0],source.position[1],source.position[2])) < 0.025, "preserve the previous standing point")
	_check(absf(angle_difference(source.yaw,_home.player.yaw)) < 0.002 and absf(source.pitch-_home.player.pitch)<0.002, "restore look direction")
	var saved: Dictionary = source.get("furniture_layout", {})
	var before := layout.snapshot()
	var expected := saved.duplicate(true)
	for id in FurnitureLayout.WALL_PREDECESSORS:
		expected[id] = false
	for id in saved:
		if saved[id] is Array and saved[id].size() == 4 and saved[id][3] == "stock/CornerLibrary":
			expected.erase(id)
	expected["WalnutWall"] = [1.585,6.70,0.0]
	_check(before.size() == expected.size(), "only the six predecessor cabinets replaced by one wall")
	var exact := true
	for id in expected:
		var pose: Variant = expected[id]
		if not pose is Array:
			exact = exact and before.get(id) == pose
			continue
		var now: Array = before.get(id, [])
		if pose.size() != now.size() or (pose.size() == 4 and pose[3] != now[3]):
			exact = false
			continue
		for axis in range(3):
			exact = exact and is_equal_approx(float(pose[axis]),float(now[axis]))
	_check(exact, "saved furniture identities, poses and stored items survive upgrade")
	_check(layout._can_place("Sofa",layout._layout), "full chaise clears all neighbours")
	_check(not layout._layout.has("CornerLibrary") and not layout._layout.has("ClassicSofa"), "stored furniture stays off the floor")
	_check_wall()
	if not layout._layout.has("WalnutWall"):
		return
	_home.climate.time_mode = "frozen"
	_home.climate.minute = 1280
	_home.climate.apply_weather()
	var couch := AABB()
	for mesh: MeshInstance3D in _home.room.seat.find_children("*","MeshInstance3D",true,false):
		if mesh.name != &"Contact shade":
			couch = couch.merge(_home.room.seat.global_transform.affine_inverse()*mesh.global_transform*mesh.get_aabb())
	print("Cloud geometry ",couch)
	_check(couch.size.x > 3.77 and couch.size.z > 2.10, "enlarged upholstered silhouette")
	_check(layout._curved_parts.get("Sofa",[]).size() == 4 and layout._curved_parts.has("CoffeeTable"), "cushion outlines and table rim imported")
	var collision := layout._layout.duplicate(true)
	collision.CoffeeTable = [0.0,-0.48,0.0]
	_check(not layout._can_place("CoffeeTable",collision), "reject a table pushed into the chaise")
	var nearest := INF
	for rim: PackedVector2Array in layout._curved_parts.get("Sofa",[]):
		for point in rim:
			var p := point + Vector2(0,0.94)
			for edge: PackedVector2Array in layout._curved_parts.get("CoffeeTable",[]):
				for i in range(edge.size()):
					var base := Vector2(0,-0.75)
					nearest = minf(nearest,p.distance_to(Geometry2D.get_closest_point_to_segment(p,base+edge[i],base+edge[i-1])))
	print("Minimum table clearance (m) ",nearest)
	_check(nearest>0.02 and is_finite(nearest), "more than 2 cm around oval table")
	await _capture("wrap", Vector3(-1.52,2.612,-1.781), Vector3(0.157,0.343,0.561), 60)
	await _capture("silhouette", Vector3(-2.16,1.21,-2.754), Vector3(0.16,0.599,0.789), 40)
	await _capture("lounge", Vector3(-2.39,1.024,-2.67), Vector3(0.10,0.612,0.744), 36)
	await _capture("evening", Vector3(-1.79,1.083,-2.782), Vector3(0.155,0.604,0.774), 36)
	await _capture("cloud-side", Vector3(1.986,1.184,-1.786), Vector3(0.079,0.49,0.82), 39)
	await _capture("throw",Vector3(0.568,0.46,-0.296),Vector3(-0.523,0.32,0.325),48)
	await _capture("chaise", Vector3(-2.43,0.933,-1.587), Vector3(-0.09,0.474,0.804), 37)
	await _capture("drape", Vector3(-0.248,0.652,-0.332), Vector3(-0.597,0.378,0.537), 56)
	await _capture("outline", Vector3(0.06,2.92,0.17), Vector3(0.222,0.36,0.73), 53)
	await _capture("seams", Vector3(1.544,0.89,-0.455), Vector3(1.021,0.543,0.922), 37)
	await _capture("cloud", Vector3(-1.72,1.17,-2.28), Vector3(0.06,0.46,0.82), 38)
	await _capture("cloud-back", Vector3(1.96,1.47,3.89), Vector3(0,0.46,0.87), 42)
	await _capture("cloud-textile", Vector3(-0.32,0.84,-0.49), Vector3(-0.709,0.399,0.54), 47)
	await _capture("wall", Vector3(1.35,1.46,3.84), Vector3(3.96,1.15,6.204), 48)
	await _capture("vitrine", Vector3(-0.27,1.456,5.04), Vector3(-1.04,1.104,6.68), 57)
	await _capture("panorama", Vector3(0.16,1.41,2.58), Vector3(1.63,1.149,6.70), 51)
	await _capture("walnut", Vector3(0.42,1.55,2.473), Vector3(1.34,1.215,6.407), 58)
	await _capture("nook", Vector3(-1.436,1.43,3.674), Vector3(0.93,1.26,6.611), 62)
	await _capture("curved-back",Vector3(0.04,1.175,4.0),Vector3(0.10,0.473,1.08), 40)
	await _capture("long-wall", Vector3(0.343,1.363,3.679), Vector3(1.64,1.205,6.70), 62)
	await _capture("console", Vector3(-2.345,1.48,4.58), Vector3(0.59,1.15,6.67), 52)
	await _capture("wall-top", Vector3(1.521,3.08,3.287), Vector3(1.563,0.76,6.68), 55)
	await _capture("room-portrait", Vector3(-2.58,1.25,-1.624), Vector3(0.43,0.885,1.22), 48)
	await _capture("bookends", Vector3(3.01,1.297,5.38), Vector3(4.56,1.226,5.65), 68)
	await _capture("reading", Vector3(1.66,1.37,5.18), Vector3(3.70,1.19,6.13), 64)
	await _capture("window-seat", PrototypeRoom.SEAT_EYE, Vector3(0.7, 0.99, -10))
	await _capture("cloud-wide", Vector3(-0.57,1.61,-2.54), Vector3(0.08,0.45,0.95), 40)
	_home.climate.minute = 760
	_home.climate.apply_weather()
	await _capture("lounge-day", Vector3(-2.39,1.024,-2.67), Vector3(0.10,0.612,0.744), 36)
	_home.climate.minute = 1280
	_home.climate.apply_weather()
	_home.player.stand()
	layout.open()
	var browser := layout._library
	for id: String in ["Sofa","CornerLibrary","globe_lamp","WalnutWall"]:
		var catalog := not layout._layout.has(id)
		if catalog:
			layout._filter_catalog(id.to_lower())
			layout._catalog_preview.pressed.emit()
		else:
			layout._sync_selection(id)
			layout._selection_preview.pressed.emit()
		var list := browser._items
		_check(list.get_item_metadata(list.get_selected_items()[0]) == id, "preview focuses " + id)
		for step in range(list.item_count+6):
			await RenderingServer.frame_post_draw
		var complete := true
		for i in range(list.item_count):
			complete = complete and list.get_item_icon(i) != null and list.get_item_icon(i) != browser._empty_icon
		_check(complete, "all %d entries have thumbnails for %s" % [list.item_count,id])
		await _write_capture("preview-" + id)
		browser.hide()
	layout._filter_catalog("")
	_check(layout.snapshot() == before, "browsing leaves the layout intact")
	layout._sync_selection("WalnutWall")
	layout._refresh()
	_check(layout.nudge(Vector2(-0.05,0),0.0), "move both wall runs as one")
	layout.undo()
	_check(layout.snapshot() == before, "undo wall movement without changing any other pose")
	layout._sync_selection("WalnutWall")
	layout._refresh()
	layout._surface.select(0)
	layout._toggle_decoration()
	_check(layout.decorations().get("WalnutWall") == [0], "place a personal object on the wall")
	layout.undo()
	var room_state := _home.snapshot()
	_home._restore(room_state,false)
	_check(layout.snapshot() == before, "reopening the upgraded layout is idempotent")
	_home.player.stand()
	await get_tree().physics_frame
	var stored := layout._layout.duplicate(true)
	stored.erase("Sofa")
	stored.erase("WalnutWall")
	stored["ClassicSofa"] = layout._layout["Sofa"]
	for id in FurnitureLayout.WALL_PREDECESSORS:
		stored[id] = saved.get(id,layout._initial[id])
	for id in saved:
		if saved[id] is Array and saved[id].size() == 4 and saved[id][3] == "stock/CornerLibrary":
			stored[id] = saved[id]
	layout._commit(stored, "ClassicSofa")
	var classic := layout.snapshot()
	layout.undo()
	_check(layout.snapshot() == before, "undo switching to both archived pieces")
	layout.restore(classic)
	_check(layout._bodies["ClassicSofa"].visible and layout._bodies["CornerLibrary"].visible and _home.room.seats.has("ClassicSofa"), "restore both classic pieces and seat")
	_home.room.set_light("library",false,0.5,2800)
	_check(not _home.room._fixtures["library"].light.visible, "classic bookcase responds to dimmer")
	_home.room.set_light("library",true,0.78,2800)
	_camera.make_current()
	layout.hide()
	layout._ceiling.show()
	await _capture("classic-sofa", Vector3(-0.57,1.61,-2.54), Vector3(0.08,0.45,0.95), 40)
	await _capture("classic-wall", Vector3(1.35,1.46,3.84), Vector3(3.96,1.15,6.204), 48)


func _check_wall() -> void:
	var layout := _home.layout
	_check(layout._layout.has("WalnutWall"), "L wall installed")
	if not layout._layout.has("WalnutWall"):
		return
	var regions := layout._regions("WalnutWall",layout._layout["WalnutWall"])
	var bounds := regions[0].merge(regions[1])
	_check(bounds.size.is_equal_approx(Vector2(6.30,2.10)), "wall spans both old furniture runs")
	var wall := layout._bodies["WalnutWall"]
	var actual := AABB()
	for mesh: MeshInstance3D in wall.find_children("*","MeshInstance3D",true,false):
		var local := wall.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		actual = actual.merge(local)
	print("Measured walnut wall including plants ",actual.size)
	_check(actual.size.x >= 6.299 and actual.size.z >= 2.099, "measured geometry spans both runs")
	_check(layout._can_place("WalnutWall",layout._layout), "reading chair and lamp clear both branches")
	var candidate := layout._layout.duplicate(true)
	candidate["CornerLamp"] = [4.55,5.0,0.0]
	_check(not layout._can_place("CornerLamp",candidate), "return blocks an overlapping placement")
	var copy := layout._make_placed("placed_994", "stock/WalnutWall")
	_home.room.set_light("placed_994",false,0.72,2800)
	_check(not _home.room._fixtures["placed_994"].light.visible and _home.room._fixtures.wall.light.visible, "copied wall switches independently")
	_home.room.unregister_placed_light("placed_994")
	copy.free()


func _exercise_coffee_clearance() -> void:
	var room := _home.room
	var bar := room.reading_corner.get_node("CornerCoffeeBar") as StaticBody3D
	var niche := room.get_node("Study alcove") as Node3D
	var lower := bar.get_node("Lower coffee shelf") as MeshInstance3D
	var machine := room.reading_corner.machine
	var lowest_gap := _world_bounds(lower).position.y
	for piece: MeshInstance3D in machine.find_children("*", "MeshInstance3D", true, false):
		lowest_gap = minf(lowest_gap, _world_bounds(lower).position.y - _world_bounds(piece).end.y)
	_check(lowest_gap >= 0.07, "keep at least 7 cm above the espresso machine")
	var clearance := INF
	for decoration: MeshInstance3D in bar.find_children("*", "MeshInstance3D", true, false):
		var bounds := _world_bounds(decoration)
		for mount: MeshInstance3D in niche.find_children("*", "MeshInstance3D", true, false):
			var above := _world_bounds(mount)
			var floor_a := Rect2(Vector2(bounds.position.x, bounds.position.z), Vector2(bounds.size.x, bounds.size.z))
			var floor_b := Rect2(Vector2(above.position.x, above.position.z), Vector2(above.size.x, above.size.z))
			if floor_a.intersects(floor_b):
				clearance = minf(clearance, above.position.y - bounds.end.y)
	_check(clearance >= 0.03 and is_finite(clearance), "coffee hutch and wall fittings clear each other")
	print("Coffee clearances in metres. Machine: %.3f. Wall fittings: %.3f." % [lowest_gap, clearance])
	var pivot := bar.global_position
	await _capture("coffee-wall", pivot + Vector3(-1.75, 1.55, 0.65), pivot + Vector3(-0.08, 1.57, 0), 58)
	await _capture("coffee-clearance", pivot + Vector3(-1.21, 1.45, -0.42), pivot + Vector3(-0.04, 1.63, 0.08), 63)
	room.reading_corner.brew(machine)
	await _capture("coffee-pour", machine.global_position + Vector3(-0.74, 0.48, -0.34), machine.global_position + Vector3(0, 0.26, 0), 52)
	await get_tree().create_timer(2.40).timeout
	_check(not room.reading_corner.brewing and machine.get_node("Espresso").visible, "coffee still brews with the shortened shelves")
	var frame_ms := []
	for frame in range(75):
		var start := Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		frame_ms.append((Time.get_ticks_usec() - start) / 1000.0)
	frame_ms.sort()
	print("Coffee view p95 frame time in ms: %.3f" % frame_ms[71])


func _world_bounds(piece: MeshInstance3D) -> AABB:
	return piece.global_transform * piece.get_aabb()


func _check_furnishing_compatibility() -> void:
	var layout := _home.layout
	var chair := layout._bodies["CornerChair"]
	_check(chair.position.distance_to(layout._bodies["CornerLamp"].position) < 1.20, "reading seat and lamp are together in the new layout")
	var chair_copy := layout._make_placed("placed_997", "stock/CornerChair")
	_check(_home.room.seats["placed_997"].get_parent() == chair_copy, "copied reading seat retains its own eye marker")
	_home.room.seats.erase("placed_997")
	chair_copy.free()
	var cabinet := layout._make_placed("placed_998", "stock/DisplayCabinet02")
	_home.room.set_light("placed_998", false, 0.5, 3000)
	_check(not _home.room._fixtures["placed_998"]["light"].visible and _home.room._fixtures["case_2"]["light"].visible, "copied cabinet strips operate independently")
	_home.room.unregister_placed_light("placed_998")
	cabinet.free()
	var headphones := layout._bodies["RecordCabinet"].find_child("Headphone band", true, false).get_parent() as Area3D
	_check(headphones.position.is_equal_approx(Vector3(-0.47, 0.835, 0.15)), "headphones start clear of the turntable and light")
	var saved_moves := layout._surface_moves.duplicate(true)
	layout._surface_moves["RecordCabinet"] = {"0": [-0.30, 0.047]}
	layout._apply_surface_location(headphones)
	_check(headphones.position.is_equal_approx(Vector3(0.06, 0.835, 0.187)), "preserve dev.3 record shelf relative coordinates")
	layout._surface_moves = saved_moves
	layout._apply_surface_location(headphones)
	_check(not layout._is_light("stock/CornerCoffeeBar") and not layout._is_light("stock/CornerLibrary") and layout._is_light("stock/FloorLamp"), "built-in cabinet lighting preserves the dev.3 standalone lamp budget")
	for id: String in ["study", "gallery", "bar", "library", "wall"]:
		var lens := _home.room._fixtures[id]["lens"] as MeshInstance3D
		var light := _home.room._fixtures[id]["light"] as OmniLight3D
		_home.room.set_light(id, false, 0.5, 2800)
		var dark := not light.visible and is_zero_approx(lens.material_override.get_shader_parameter("power"))
		_home.room.set_light(id, true, 1.0, 2800)
		_check(dark and light.visible and is_equal_approx(lens.material_override.get_shader_parameter("power"), 1.0), "switch the light and diffuser together for " + id)


func _furniture_study() -> void:
	var chair := _home.layout._bodies["CornerChair"]
	var lamp := _home.layout._bodies["CornerLamp"]
	_check(chair.global_position.distance_to(lamp.global_position) < 1.20, "the new reading chair has its lamp within reach")
	await _capture("armchair", chair.to_global(Vector3(-1.0, 1.22, -1.65)), chair.to_global(Vector3(0, 0.52, 0)), 52)
	await _capture("chair-front", chair.to_global(Vector3(0.34, 1.06, -1.76)), chair.to_global(Vector3(0, 0.55, 0)), 53)
	await _capture("chair-view", chair.to_global(Vector3(0.0, 1.10, 0.03)), chair.to_global(Vector3(0, 0.84, -4)), 70)
	await _capture("reading", Vector3(1.10, 1.39, 3.87), Vector3(3.08, 1.04, 5.87), 62)
	await _capture("library", Vector3(3.27, 1.49, 4.79), Vector3(3.38, 1.55, 6.72), 51)
	var bar := _home.room.reading_corner.machine.global_position
	await _capture("coffee", bar+Vector3(1.153, 0.65, 0.48), bar+Vector3.UP*0.31, 69)
	await _capture("speaker", Vector3(0.99, 0.89, 1.78), Vector3(1.55, 0.62, 2.56), 55)
	await _capture("speaker-back", Vector3(-0.73, 0.78, 3.51), Vector3(-1.55, 0.45, 2.56), 54)
	await _capture("instrument-wall", Vector3(-1.49, 1.35, 1.834), Vector3(-3.71, 1.03, 3.61), 60)
	await _capture("bass-detail", Vector3(-1.55, 1.18, 2.66), Vector3(-3.58, 0.63, 2.72), 39.0)
	await _capture("drum-detail", Vector3(-1.95, 1.24, 4.82), Vector3(-3.53, 0.59, 4.28), 48.0)
	await _capture("drums", Vector3(-2.64, 0.92, 2.24), Vector3(-3.48, 0.63, 4.36), 47)
	await _capture("collector", Vector3(-0.85, 1.39, 4.36), Vector3(0.25, 1.22, 6.69), 61)
	await _capture("shelf", Vector3(-2.38, 1.60, 1.55), Vector3(-4.17, 1.24, 0.39))
	await _capture("home", Vector3(3.38, 1.67, PrototypeRoom.REAR_Z - 0.50), Vector3(-0.62, 1.12, -2.57))
	await _capture("room", Vector3(-1.21, 1.58, -0.66), Vector3(0.54, 1.02, 4.96), 62)
	print("FURNITURE BENCH ", JSON.stringify(await _benchmark()))


func _photo_study() -> void:
	var world := _home.climate
	world.minute = 1300
	world.weather_id = "clear"
	world.apply_weather()
	await _capture("home", Vector3(-2.37, 1.43, 3.31), Vector3(0.39, 1.18, -1.84), 55)
	await _capture("entry", Vector3(3.38, 1.67, PrototypeRoom.REAR_Z - 0.50), Vector3(-0.62, 1.12, -2.57))
	await _capture("sofa", PrototypeRoom.SEAT_EYE, Vector3(0.7, 0.99, -10))
	await _capture("window-right", Vector3(0.64, 1.65, -1.78), Vector3(1.04, 1.48, -11.78))
	await _capture("tower-detail", Vector3(0.94, 1.68, -2.66), Vector3(4.38, 1.8, -34.0), 36.0)
	await _capture("music", Vector3(-2.38, 1.67, 0.06), Vector3(-4.0, 1.25, -2.91))
	await _capture("desk", Vector3(2.78, 1.58, 0.64), Vector3(4.09, 1.04, -1.47))
	await _capture("floor-speakers", Vector3(0.82, 1.60, -0.36), Vector3(0.0, 0.72, 2.45))
	await _capture("bedroom", Vector3(5.45, 1.53, 1.80), Vector3(8.14, 1.03, -1.74), 64)
	await _capture("bedding", Vector3(7.15, 1.40, 0.52), Vector3(9.03, 0.79, -1.38), 55)
	await _capture("tea", Vector3(-1.77, 1.04, -1.63), Vector3(0.26, 0.55, 0.11), 43)
	await _capture("lounge", Vector3(2.24, 1.32, 3.33), Vector3(-0.45, 1.21, -1.84), 56)
	world.weather_id = "rain"
	world.intensity = 0.86
	world.apply_weather()
	await get_tree().create_timer(1.0).timeout
	await _capture("tokyo-rain", Vector3(-3.5, 1.65, -2.36), Vector3(-1.75, 0.24, -17))
	await _capture("rain", Vector3(0.64, 1.65, -2.44), Vector3(1.04, 1.48, -11.78), 54)
	await _capture("street-rain", Vector3(2.72, 1.66, -2.64), Vector3(2.98, -8.6, -12.14), 45)
	await _capture("rain-sofa", PrototypeRoom.SEAT_EYE, Vector3(0.7, 0.99, -10))
	await _capture("rain-music", Vector3(-3.18, 1.26, -0.42), Vector3(-2.92, 1.24, -2.50), 55)
	await _capture("rain-home", Vector3(-2.04, 1.33, 2.12), Vector3(0.33, 1.19, -2.94), 51)
	await _capture("rain-lounge", Vector3(2.78, 1.38, 1.76), Vector3(-0.94, 1.11, -2.80), 55)
	await _capture("rain-tea", Vector3(-1.25, 0.91, 0.28), Vector3(-0.34, 0.92, -2.66), 48)
	await _capture("rain-tower", Vector3(0.77, 1.46, -2.31), Vector3(3.67, 1.65, -30.0), 35)
	await _capture("rain-reading", Vector3(-2.65, 1.47, 2.26), Vector3(-2.36, 1.24, -2.03), 62)
	print("RAIN BENCH ", JSON.stringify(await _benchmark()))
	world.minute = 1070
	world.weather_id = "clear"
	world.apply_weather()
	await _capture("dusk", Vector3(-0.73, 1.44, -0.81), Vector3(0.70, 1.33, -12.0), 53)
	world.minute = 720
	world.apply_light()
	await _capture("day", Vector3(-2.37, 1.43, 3.31), Vector3(0.39, 1.18, -1.84), 55)
	world.minute = 1300
	world.apply_light()
	_home._open_menu()
	await get_tree().create_timer(0.25).timeout
	await _write_capture("menu")


func _exercise_layout() -> void:
	_check_wall()
	# Bring the original cases out of storage for the existing personal shelf tests.
	var previous := _home.layout.snapshot()
	previous.erase("WalnutWall")
	for id in FurnitureLayout.WALL_PREDECESSORS:
		previous.erase(id)
	_home.layout.restore(previous)
	var layout := _home.layout
	var speaker := _home.room.props.get_node("FloorSpeaker0") as Node3D
	var source := _home.sound._speakers[0]
	var initial := speaker.position
	var baseline_audio := source.global_position
	_home.player.position = Vector3(0, 0.018, 3.55)
	_emit_action("edit_layout")
	await get_tree().process_frame
	_check(layout.visible and not _home.player.enabled and layout._camera.current, "enter the furniture editor through G")
	if not layout.visible:
		return
	layout._selection.select(1)
	layout._refresh()
	_check(layout.nudge(Vector2(0.0, 0.25), 0.0), "move a floor speaker a quarter metre on the grid")
	_check(source.global_position.is_equal_approx(baseline_audio + Vector3(0, 0, 0.25)), "the spatial audio emitter follows the floor speaker")
	_check(layout.nudge(Vector2.ZERO, PI / 12.0) and is_equal_approx(speaker.rotation.y, PI / 12.0), "rotate a furniture item by fifteen degrees")
	_check(not layout.nudge(Vector2(20.0, 0.0), 0.0), "reject furniture outside the room")
	_check(not layout.nudge(Vector2(3.10, 0.0), 0.0), "reject placement over another speaker")
	layout.undo()
	_check(is_zero_approx(speaker.rotation.y), "undo a rotation")
	layout.redo()
	_check(is_equal_approx(speaker.rotation.y, PI / 12.0), "redo a rotation")
	layout._filter_catalog("落地灯")
	_check(layout._catalog.item_count == 2 and layout._catalog.get_item_metadata(0) == "floor_lamp" and layout._catalog.get_item_metadata(1) == "globe_lamp", "search matches the original and new floor lamps by their Chinese names")
	layout._filter_catalog("")
	layout._toggle_view()
	_check(_home.player.camera.current, "switch to first person while editing")
	layout._toggle_view()
	layout.begin_add("armchair")
	_check(not layout.place_pending(Vector2(1.5, 2.5)), "block new catalog furniture over an existing speaker")
	_check(not layout.place_pending(Vector2(2.92, 5.57)), "keep the reading chair footprint clear of new furniture")
	var armchair_spot := Vector3(-1.35, 0, 4.95)
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.position = layout._camera.unproject_position(armchair_spot)
	mouse.pressed = true
	layout.handle_input(mouse)
	_check(layout._bodies.has("placed_1") and layout._bodies["placed_1"].position.is_equal_approx(armchair_spot), "place new furniture by clicking the floor")
	layout.begin_add("floor_lamp")
	_check(layout.place_pending(Vector2(2.15, 3.44)) and _home.room.lights.has("placed_2"), "place a catalog lamp and register it as a real fixture")
	_home.room.set_light("placed_2", false, 0.66, 3500)
	_home.room.schedule_light("placed_2", false, 18.5, 5)
	layout.remove_selected()
	_check(not layout._bodies.has("placed_2") and not _home.room.lights.has("placed_2") and not _home.room.schedules.has("placed_2"), "remove an added lamp and its runtime controls")
	layout.undo()
	_check(_home.room.lights.has("placed_2") and not _home.room.lights["placed_2"]["enabled"] and _home.room.schedules.has("placed_2"), "undo removal restores the lamp, brightness state and timer")
	layout.redo()
	_check(not layout._bodies.has("placed_2"), "redo removal of the added lamp")
	layout.undo()
	_home.controls.refresh()
	var choices: OptionButton = _home.controls._estate["fixture"]
	var displayed := false
	for index in range(choices.item_count):
		displayed = displayed or choices.get_item_metadata(index) == "placed_2"
	_check(displayed, "the added lamp appears in the environment panel")
	var bedroom := _home.room.bedroom
	var bed_start := bedroom.bed.position
	layout._sync_selection("Bed")
	layout._refresh()
	_check(layout.nudge(Vector2(0.05, -0.10), PI / 36.0), "move and rotate the bedroom bed with its sleep anchor")
	layout.set_finish("sage")
	var duvet := (bedroom.bed.get_node("Duvet") as MeshInstance3D).material_override as ShaderMaterial
	_check(layout.finishes().get("Bed") == "sage" and duvet.get_shader_parameter("cloth") == FurnitureLayout.FINISH_COLORS["sage"], "apply the sage finish to the bed textile")
	layout.undo()
	_check(layout.finishes().is_empty(), "undo a furniture finish change")
	layout.redo()
	layout.begin_add("globe_lamp")
	_check(layout.place_pending(Vector2(6.55, 0.0)) and _home.room.lights.has("placed_3"), "add a catalog globe lamp in the bedroom")
	layout.begin_add("console")
	_check(not layout.place_pending(Vector2(5.40, 1.55)), "reserve the doorway while placing new furniture")
	_check(layout.place_pending(Vector2(7.02, 2.62)), "add a catalog console in the bedroom")
	await _write_capture("bedroom-editor")
	var desk := _home.room.desk
	var monitor := desk.get_node("MonitorPicture") as Node3D
	var lamp := _home.room._fixtures["desk"]["light"] as OmniLight3D
	var desk_start := desk.position
	var monitor_start := monitor.global_position
	var lamp_start := lamp.global_position
	var desk_leaves := desk.find_children("botanical_foliage*", "MeshInstance3D", true, false)
	var shelf_leaves := _home.room.bookcase.find_children("botanical_foliage*", "MeshInstance3D", true, false)
	_check(desk_leaves.size() == 1 and shelf_leaves.size() == 1, "group the visible foliage with its desk or bookcase planter")
	var leaves := desk_leaves[0] as MeshInstance3D if desk_leaves.size() == 1 else null
	var leaves_start := leaves.to_global(leaves.get_aabb().get_center()) if leaves != null else Vector3.ZERO
	layout._grid = 0.01
	await get_tree().physics_frame
	await get_tree().physics_frame
	mouse.position = layout._camera.unproject_position(desk.global_position + Vector3.UP * 0.76)
	layout.handle_input(mouse)
	_check(layout._selected() == "ComputerDesk" and layout._dragging, "click the original desk to select it for dragging")
	var motion := InputEventMouseMotion.new()
	motion.position = mouse.position + Vector2(-15, 0)
	layout.handle_input(motion)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = motion.position
	layout._input(release)
	var desk_delta := desk.position - desk_start
	_check(leaves != null and leaves.to_global(leaves.get_aabb().get_center()).is_equal_approx(leaves_start + desk_delta), "the tabletop foliage moves with its pot when the desk is dragged")
	_check(absf(desk_delta.x) > 0.05 and absf(desk_delta.x) < 0.20 and monitor.global_position.is_equal_approx(monitor_start + desk_delta) and lamp.global_position.is_equal_approx(lamp_start + desk_delta), "drag the original desk with its monitor and lamp")
	_check(layout.nudge(Vector2(-0.01, 0), 0.0) and is_equal_approx(desk.position.x, desk_start.x + desk_delta.x - 0.01), "nudge the desk by one centimetre")
	layout._sync_selection("DisplayCabinet01")
	layout._refresh()
	layout._toggle_decoration()
	_check(layout.decorations().get("DisplayCabinet01") == [0] and not _home.room.props.get_node("DisplayCabinet01").find_children("Ceramic keepsake", "MeshInstance3D", true, false).is_empty(), "place a ceramic keepsake on a cabinet shelf")
	_check(not layout._bodies["DisplayCabinet01"].get_node("Collection0").visible, "personal object takes precedence over the shelf display")
	layout.undo()
	_check(layout.decorations().is_empty(), "undo shelf placement")
	_check(layout._bodies["DisplayCabinet01"].get_node("Collection0").visible, "emptying a shelf restores the original display")
	layout.redo()
	var photo_path := _dir.path_join("photo-import-fixture.png")
	var photo := Image.create(160, 100, false, Image.FORMAT_RGB8)
	for y in range(photo.get_height()):
		for x in range(photo.get_width()):
			var ridge := 48.0 + sin(x * 0.062) * 13.0
			var sky := Color("4f778a").lerp(Color("f1aa77"), y / 100.0)
			var sun := Vector2(x, y).distance_to(Vector2(113, 33)) < 11.0
			photo.set_pixel(x, y, Color("fae1ac") if sun else (Color("243f48") if y > ridge else sky))
	_check(photo.save_png(photo_path) == OK and layout.import_photo(photo_path), "import a local PNG into the personal photo library")
	var photo_id := layout._selected_photo()
	_check(layout.import_photo(photo_path) and layout.photos.snapshot().size() == 1, "reuse identical photo content without duplicating library entries")
	var jpeg_path := _dir.path_join("photo-import-fixture.jpeg")
	_check(photo.save_jpg(jpeg_path, 0.9) == OK and layout.import_photo(jpeg_path), "import a JPEG photo")
	layout._sync_photos(photo_id)
	layout._sync_selection("ComputerDesk")
	layout._refresh()
	layout._toggle_photo()
	_check(layout.photo_slots().get("ComputerDesk", {}).get("0") == photo_id, "place a framed photo onto the moved computer desk")
	layout.undo()
	_check(layout.photo_slots().is_empty(), "undo photo placement while keeping the imported library")
	layout.redo()
	var frame := desk.get_node("PhotoFrame") as Area3D
	await get_tree().physics_frame
	await get_tree().physics_frame
	var origin := frame.global_position
	var screen := layout._camera.unproject_position(origin + Vector3.UP * 0.11)
	_check(layout._start_surface_drag(screen), "pick the small photo frame instead of dragging its desk")
	if is_instance_valid(layout._surface_drag):
		layout._preview_surface(layout._camera.unproject_position(origin + Vector3(-0.09, 0, 0.045)))
		layout._commit_surface()
	_check(frame.global_position.distance_to(origin) > 0.075 and desk.position.distance_to(desk_start) < 0.30, "drag the frame independently along the desk surface")
	_check(DirAccess.rename_absolute(photo_path, _dir.path_join("photo-source-detached.png")) == OK, "detach the original photo source before loading the world")
	await _write_capture("furniture-editor")
	layout.close()
	_home.player.position = Vector3(2.15, 0.018, 2.39)
	_home.player.yaw = PI
	_home.player.pitch = -0.37
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(_home._target() == layout._bodies.get("placed_2"), "aim at the added floor lamp using the ordinary interaction ray")
	_home._use_object()
	_check(_home.room.lights.get("placed_2", {}).get("enabled") == true, "ordinary room interaction turns on the placed lamp")
	_home._save(_home.snapshot())
	var state := _home.store.load_latest()
	layout.restore({})
	_check(speaker.position.is_equal_approx(initial), "a legacy layout keeps the original furniture positions")
	_check(layout._bodies["CornerChair"].position.is_equal_approx(Vector3(2.80, 0, 3.67)), "legacy defaults retain the earlier reading arrangement")
	_home._restore(state, false)
	_check(layout._bodies["CornerChair"].position.is_equal_approx(Vector3(2.92, 0, 5.57)), "the new reading arrangement survives save and reload")
	_check(speaker.position.is_equal_approx(initial + Vector3(0, 0, 0.25)) and is_equal_approx(speaker.rotation.y, PI / 12.0), "reload the committed furniture transform from disk")
	_check(layout._bodies.has("placed_1") and layout._bodies.has("placed_2") and _home.room.lights.get("placed_2", {}).get("enabled") == true and _home.room.lights.get("placed_2", {}).get("kelvin") == 3500, "reload added furniture and the lamp settings from disk")
	_check(layout.snapshot().has("ComputerDesk") and layout.decorations().get("DisplayCabinet01") == [0], "reload the desk position and shelf keepsake")
	_check(layout.photo_slots().get("ComputerDesk", {}).get("0") == photo_id and layout.photos.texture(photo_id) != null and layout.photos.snapshot().size() == 2, "restore the framed photo from the profile after disconnecting its source")
	_check(layout.surface_moves().has("ComputerDesk") and (desk.get_node("PhotoFrame") as Node3D).global_position.distance_to(origin) > 0.075, "reload the new frame position")
	_check(bedroom.bed.position.is_equal_approx(bed_start + Vector3(0.05, 0, -0.10)) and layout.finishes().get("Bed") == "sage" and layout.snapshot().has("placed_4"), "reload the bedroom bed, additional furniture and selected finish")
	var player := _home.player
	var restored_frame := desk.get_node("PhotoFrame") as Node3D
	player.position = Vector3(restored_frame.global_position.x, 0.018, restored_frame.global_position.z + 1.05)
	var toward := (restored_frame.global_position + Vector3.UP * 0.10 - player.position - Vector3.UP * HavenPlayer.EYE).normalized()
	player.yaw = atan2(-toward.x, -toward.z)
	player.pitch = asin(toward.y)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_home._use_object()
	_check(layout._photo_preview.visible and layout._photo_picture.texture != null, "open the framed photograph from ordinary room interaction")
	layout._photo_preview.hide()
	_camera.make_current()
	await _capture("photo-frame", desk.global_position + Vector3(-0.70, 1.33, 1.0), desk.global_position + Vector3(-0.31, 0.89, 0.16), 41.0)
	await _capture("desk-after-move", desk.global_position + Vector3(-0.65, 1.72, 1.55), desk.global_position + Vector3(0.24, 0.85, 0), 62.0)
	await _capture("catalog-furniture", Vector3(0.68, 1.65, 5.3), Vector3(3.23, 0.77, 3.0), 56.0)


func _exercise_keepsakes() -> void:
	var layout := _home.layout
	layout.open()
	var pic := Image.create_empty(80, 80, false, Image.FORMAT_RGBA8)
	pic.fill(Color.TRANSPARENT)
	pic.fill_rect(Rect2i(27, 29, 30, 45), Color("da9a45"))
	pic.fill_rect(Rect2i(12, 9, 58, 28), Color("709675"))
	var path := _dir.get_base_dir().path_join("小摆件.png")
	var saved := pic.save_png(path) == OK
	layout._as_relief = true
	_check(saved and layout.import_photo(path) and layout.keepsakes.pending.get("kind") == "relief", "image import creates a placeable relief from a transparent PNG")
	DirAccess.remove_absolute(path)
	var table := layout._bodies["CoffeeTable"]
	var table_point := table.to_global(Vector3(-0.66, 0.4565, 0.0))
	await get_tree().physics_frame
	var placed := layout._place_keepsake(layout._camera.unproject_position(table_point))
	_check(placed, "place relief through the table ray in the editor")
	if not placed:
		layout.close()
		return
	var id := layout.keepsakes.selection
	var model := layout.keepsakes.nodes[id].get_child(0) as MeshInstance3D
	_check(model.get_aabb().size.z > 0.012, "generated relief has enclosed 3D depth")
	layout._focus_selection()
	var orbit := InputEventMouseMotion.new()
	orbit.button_mask = MOUSE_BUTTON_MASK_RIGHT
	orbit.relative = Vector2(14, -7)
	var before := layout._camera.global_transform
	layout.handle_input(orbit)
	_check(not before.is_equal_approx(layout._camera.global_transform), "right drag rotates the independent editing camera")
	await _write_capture("keepsake-editor")
	layout.keepsakes.start_move()
	var shelf := layout._bodies["DisplayCabinet01"]
	var destination := shelf.to_global(Vector3(0.24, 0.584, -0.07))
	layout._camera.global_position = destination + Vector3(0, 0.35, -1.3)
	layout._camera.look_at(destination)
	await get_tree().physics_frame
	var moved := layout._place_keepsake(layout._camera.unproject_position(destination))
	_check(moved and layout.keepsakes.items[id].host == "DisplayCabinet01" and layout.keepsakes.items[id].slot == "0", "move the relief from the table to the lower display shelf")
	layout.nudge(Vector2(0.01, 0.0), 0.10)
	layout._scale_keepsake(0.30)
	if moved:
		_check(is_equal_approx(layout.keepsakes.items[id].size, 1.30), "fine movement, rotation and scaling apply to the selected keepsake")
		layout.undo()
		_check(is_equal_approx(layout.keepsakes.items[id].size, 1.0), "undo restores the prior scale")
		layout.redo()
	var plant: Area3D = layout._original_props.get("DeskPlant")
	if plant != null:
		var old_parent := plant.get_parent()
		var floor := {"host": HavenKeepsakes.FLOOR, "slot": "0", "x": 0.20, "z": 4.65, "angle": 0.0}
		_check(layout._save_surface_location(plant, floor) and plant.get_parent() == _home.room, "move the original desk plant and foliage to the floor as one object")
		layout.undo()
		_check(plant.get_parent() == old_parent, "undo returns the native plant to its desk")
	var book_path := _dir.get_base_dir().path_join("我的书.txt")
	var text_content := "Haven\n在窗边读一本书。"
	var file := FileAccess.open(book_path, FileAccess.WRITE)
	file.store_string(text_content)
	file.close()
	_check(layout.import_collection(book_path) and layout.import_collection(book_path), "import a UTF-8 book and deduplicate a second import")
	DirAccess.remove_absolute(book_path)
	var book_id: String = layout.keepsakes.library.entries.keys()[0]
	layout.open_media(book_id)
	_check(layout._media_dialog.visible and layout._reading.text == text_content, "read the copied book after removing its original")
	layout._media_dialog.hide()
	var movie_path := ProjectSettings.globalize_path("res://../_local/collection-test/test-video.ogv")
	if FileAccess.file_exists(movie_path):
		var video_ok := layout.import_collection(movie_path)
		_check(video_ok, "import a locally authored Theora video")
		if video_ok:
			var ids := layout.keepsakes.library.entries.keys()
			layout.open_media(ids.back())
			await get_tree().create_timer(0.30).timeout
			_check(layout._video.is_playing() and layout._video.stream_position > 0.05 and layout._video.get_video_texture().get_width() == 128, "decode and play actual video frames in the room")
			layout._media_dialog.hide()
	var glb_path := ProjectSettings.globalize_path("res://../_local/collection-test/test-model.glb")
	if FileAccess.file_exists(glb_path):
		var model_ok := layout.import_collection(glb_path)
		_check(model_ok, "import a bounded, self-contained static GLB model")
		if model_ok:
			var asset: String = layout.keepsakes.library.entries.keys().back()
			layout.keepsakes.begin("model", asset)
			var floor := {"host": HavenKeepsakes.FLOOR, "slot": "0", "x": 0.20, "z": 4.65}
			_check(layout.keepsakes.place(layout.keepsakes.pending.merged(floor)) and layout.keepsakes.nodes.has(layout.keepsakes.selection), "place the imported GLB on open floor")
	var recording := ProjectSettings.globalize_path(HomeAudio.DEFAULT_MUSIC)
	var imported := layout.import_collection(recording)
	_check(imported, "import a music file into the collection")
	if imported:
		layout.open_media(layout.keepsakes.library.entries.keys().back())
		_check(_home.sound.playing(), "play a saved collection recording through the room audio")
	var snapshot := _home.snapshot()
	layout.close()
	_home._restore(snapshot)
	_check(layout.keepsakes.items.has(id) and layout.keepsakes.nodes.has(id) and layout.keepsakes.library.book(book_id) == text_content, "restore keepsake geometry, position, scale and local book from the save")
	_camera.make_current()


func _exercise_computer_and_storage() -> void:
	var layout := _home.layout
	_check(_home.room.reading_corner.get_node("CornerCoffeeBar/Counter").mesh is ArrayMesh, "solid furniture edges use rounded geometry")
	_check(layout._bodies["ClassicSofa"].find_child("seat_welt_2", true, false) != null, "stored original sofa retains the upholstered seam")
	_check(_home.room.seat.find_child("Chaise", true, false) != null, "cloud chaise imported at the original seat")
	layout.open()
	var desk := _home.room.desk
	var pose := desk.position
	var yaw := desk.rotation.y
	layout._sync_selection("ComputerDesk")
	layout.remove_selected()
	_check(not desk.visible and layout.snapshot().get("ComputerDesk") == false, "store original furniture and persist its absence")
	layout.undo()
	_check(desk.visible and desk.position.is_equal_approx(pose), "undo restores the original desk and its fittings")
	layout.redo()
	var snapshot := _home.snapshot()
	layout.close()
	_home._restore(snapshot, false)
	_check(not desk.visible and not layout._layout.has("ComputerDesk"), "original furniture stays removed after reloading a save")
	layout.open()
	layout._filter_catalog("电脑桌")
	_check(layout._catalog.item_count == 1 and layout._catalog.get_item_metadata(0) == "ComputerDesk", "stored original appears in searchable catalog")
	_home.player.position = Vector3(0.5, 0.02, 3.55)
	layout.begin_add("ComputerDesk")
	layout._pending_angle = yaw
	_check(layout.place_pending(Vector2(pose.x, pose.z)) and desk.visible, "place the original computer desk back with its monitor")
	await _write_capture("layout-furniture-tabs")
	layout.close()
	_home.player.camera.make_current()
	_home._sit_at("DeskChair")
	await get_tree().create_timer(1.18).timeout
	_emit_action("computer")
	await get_tree().create_timer(0.55).timeout
	_check(_home.computer.camera.current and _home.desktop.visible and not _home.player.enabled, "Tab uses the room monitor and pauses player input")
	_check(_home.desktop._app_controls != null and not _home.controls.visible, "environment controls are embedded on the monitor")
	await _write_capture("computer-environment")
	var desktop := _home.desktop
	var weather: OptionButton = desktop._app_controls._controls["weather"]
	await _click_screen(weather)
	_check(weather.get_popup().visible and desktop.visible, "embedded monitor menus open on the physical display")
	var dismiss := InputEventKey.new()
	dismiss.keycode = KEY_ESCAPE
	dismiss.pressed = true
	get_window().push_input(dismiss)
	_check(not weather.get_popup().visible and desktop.visible, "escape closes a monitor menu before leaving the computer")
	var dock := desktop.get_child(0).get_child(1).get_child(0).get_child(1).get_child(0)
	await _click_screen(dock.get_child(2))
	_check(desktop._active == "notes", "world-space mouse activates a desktop application")
	var text_edit := desktop._body.get_child(0) as TextEdit if desktop._active == "notes" else null
	if text_edit != null:
		await _click_screen(text_edit)
		var key := InputEventKey.new()
		key.unicode = "栖".unicode_at(0)
		key.pressed = true
		get_window().push_input(key)
		await get_tree().process_frame
		_check(desktop.notes == "栖", "monitor text receives forwarded Unicode keyboard input")
		await _write_capture("computer-notes")
	await _click_screen(dock.get_child(1))
	_check(desktop._active == "music" and desktop._tracks.item_count >= 2, "monitor lists imported music and the original track")
	if desktop._active == "music" and desktop._tracks.item_count >= 2:
		var previous := _home.sound.track_file
		var transport := desktop._body.get_child(2)
		await _click_screen(transport.get_child(2))
		_check(previous != _home.sound.track_file and _home.sound.playing(), "next track switches playback from the monitor")
		await _click_screen(transport.get_child(0))
		_check(previous == _home.sound.track_file and _home.sound.playing(), "previous track returns to the prior recording")
		await _write_capture("computer-music")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	get_window().push_input(escape)
	_check(not desktop.visible and _home.player.camera.current and _home.player.seated, "escape restores the seated first-person view")
	_check(_home.computer.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED, "idle monitor stops rendering the desktop")
	_home.player.stand()
	_camera.make_current()


func _click_screen(control: Control) -> void:
	await get_tree().process_frame
	var desk := _home.computer
	var uv := control.get_global_rect().get_center() / Vector2(DeskScreen.RESOLUTION)
	var point := Vector3((uv.x - 0.5) * desk._screen_size.x, (0.5 - uv.y) * desk._screen_size.y, 0)
	var pixel := desk.camera.unproject_position(desk._screen.to_global(point))
	var motion := InputEventMouseMotion.new()
	motion.position = pixel
	get_window().push_input(motion)
	var event := InputEventMouseButton.new()
	event.position = pixel
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	get_window().push_input(event)
	await get_tree().process_frame
	var release := event.duplicate() as InputEventMouseButton
	release.pressed = false
	get_window().push_input(release)
	await get_tree().process_frame


func _exercise_furniture_groups() -> void:
	var layout := _home.layout
	layout.open()
	layout._library.open()
	_check(layout._library._items.item_count == layout._layout.size() and is_instance_valid(layout._library._model), "visual furniture library includes every installed item and renders a model preview")
	for index in range(layout._library._items.item_count):
		if layout._library._items.get_item_metadata(index) == "DrumKit":
			layout._library._choose(index)
			_check(not layout._library._model.find_children("*", "MultiMeshInstance3D", true, false).is_empty(), "instrument hardware is visible in library previews")
			break
	layout._library._search.text = "梳妆台"
	layout._library._populate()
	await _write_capture("visual-furniture-library")
	layout._library.hide()
	layout._sync_selection("FloorSpeaker0")
	layout._group.clear()
	layout._begin_copy()
	var copied := layout._pending_id
	var copied_ok := _put_furniture_in_open_space(layout)
	_check(copied_ok and layout.stock_source(copied, layout._layout) == "FloorSpeaker0", "copy an original speaker and preserve its type")
	layout._group.clear()
	var speaker_count := _home.sound._speakers.size()
	layout.begin_add("speaker_studio")
	var first := layout._pending_id
	var placed := _put_furniture_in_open_space(layout)
	layout.begin_add("speaker_column")
	var second := layout._pending_id
	placed = _put_furniture_in_open_space(layout) and placed
	_check(placed and _home.sound._speakers.size() == speaker_count + 2, "two new speaker styles register as actual music outputs")
	if placed:
		layout._group.assign([first, second])
		var relative := layout._bodies[first].position - layout._bodies[second].position
		layout._begin_move()
		var moved := _put_furniture_in_open_space(layout, true)
		_check(moved and (layout._bodies[first].position - layout._bodies[second].position).is_equal_approx(relative), "move a furniture group while preserving relative placement")
		var origin := layout._bodies[first].position
		layout.undo()
		_check(not layout._bodies[first].position.is_equal_approx(origin), "undo a group move in one step")
		layout.redo()
	layout.close()
	var floor := _home.sound._floor_step as AudioStreamRandomizer
	var fabric := _home.sound._rug_step as AudioStreamRandomizer
	_check(floor != null and fabric != null and floor.streams_count == 4 and fabric.streams_count == 4, "wood and textile steps use separately authored four-take sets")
	_check(layout.on_rug(layout._bodies["BedroomRug"].global_position) and not layout.on_rug(Vector3(5.0, 0, 1.62)), "detect the moved bedroom rug and distinguish wood at the doorway")
	var local := _dir.get_base_dir()
	var exported := ProfileBackup.export_to(_home.store, _home.snapshot(), local)
	_check(exported.has("folder"), "export a portable backup with current state and media files")
	if exported.has("folder"):
		var recovered := WorldStore.new(local.path_join("backup-recovery-profile"))
		recovered.open()
		var restored := ProfileBackup.restore_from(recovered, exported["folder"])
		var source := _home.snapshot()
		var matching_layout := restored.has("state") and JSON.stringify(restored["state"]["furniture_layout"]) == JSON.stringify(source["furniture_layout"])
		var record: String = source["record_file"]
		var matches_audio := record.is_empty() or FileAccess.get_sha256(recovered.root.path_join("media").path_join(record)) == record.get_basename()
		_check(matching_layout and matches_audio, "restore verified furniture and media to an isolated profile")
		if restored.has("state"):
			_check(recovered.commit(restored["state"]) == OK and not recovered.load_latest().is_empty(), "restored backup becomes a valid new save generation")
		recovered.close()
	_camera.make_current()


func _put_furniture_in_open_space(layout: FurnitureLayout, require_difference := false) -> bool:
	if layout._pending_id.is_empty():
		return false
	var current: Array = layout._layout.get(layout._pending_id, [])
	for forward in range(16):
		for across in range(18):
			var point := Vector2(-4.42 + across * 0.53, -2.68 + forward * 0.56)
			if require_difference and Vector2(current[0], current[1]).distance_to(point) < 0.18:
				continue
			if layout._can_commit_candidate(layout._candidate_at(point)):
				return layout.place_pending(point)
	layout.cancel_placement()
	return false


func _exercise_bedroom() -> void:
	var player := _home.player
	player.position = Vector3(3.65, 0.018, 1.55)
	player.yaw = 0.0
	player.pitch = 0.0
	player.camera.make_current()
	await get_tree().physics_frame
	Input.action_press("move_right")
	for frame in range(75):
		await get_tree().physics_frame
	Input.action_release("move_right")
	_check(player.position.x > 6.0 and _home._safe_position(player.position), "walk through the new doorway to the bedroom")
	_camera.make_current()
	await _capture("bedroom", Vector3(5.55, 1.65, 1.82), Vector3(8.45, 0.92, -1.54), 78.0)
	await _capture("bed-and-window", Vector3(9.96, 2.24, 2.58), Vector3(7.61, 0.77, -1.60), 78.0)
	await _capture("bedroom-storage", Vector3(7.28, 1.63, -2.66), Vector3(8.30, 1.02, 3.14), 79.0)
	player.position = Vector3(7.28, 0.018, -0.70)
	var direction := (_home.room.bedroom.bed.global_position + Vector3.UP * 0.49 - player.position - Vector3.UP * HavenPlayer.EYE).normalized()
	player.yaw = atan2(-direction.x, -direction.z)
	player.pitch = asin(direction.y)
	player.camera.make_current()
	await get_tree().physics_frame
	await get_tree().physics_frame
	_home._use_object()
	await get_tree().create_timer(1.17).timeout
	_check(player.seat_id == "Bed" and player.camera.global_position.distance_to(_home.room.seats["Bed"].global_position) < 0.04, "lie down at the bed using the ordinary interaction ray")
	var clock := _home.climate.minute
	await _home._sleep_in_bed()
	_check(is_equal_approx(_home.climate.minute, 420.0) and player.seat_id == "Bed", "sleep advances the virtual clock to seven and leaves the player on the bed")
	var asleep := _home.store.load_latest()
	_home._restore(asleep, false)
	await get_tree().create_timer(1.16).timeout
	_check(player.seat_id == "Bed" and player.position.x > 6.5, "restoring a bedroom save preserves both the room and bed state")
	_home.climate.minute = clock
	_home.climate.apply_weather()
	player.stand()
	await get_tree().create_timer(0.52).timeout
	_check(not player.seated and player.position.x > 6.5, "get up into the clear bedside aisle")
	_camera.make_current()


func _capture(label: String, eye: Vector3, target: Vector3, fov := 70.0) -> void:
	_camera.fov = fov
	_camera.position = eye
	_camera.look_at(target)
	await _write_capture(label)


func _write_capture(label: String) -> void:
	if _home.arguments.has("arc-study"):
		await get_tree().create_timer(0.12).timeout
	for frame in range(3):
		await RenderingServer.frame_post_draw
	var texture := get_viewport().get_texture()
	var image := texture.get_image()
	var ok := image != null and not image.is_empty()
	if ok:
		ok = image.save_png(_dir.path_join(label + ".png")) == OK
	_check(ok, "capture %s" % label)


func _arc_study() -> void:
	var current := _home.layout.snapshot()
	var saved: Dictionary = _home.store.load_latest()["furniture_layout"]
	_check(_home.store.generation==47 and saved.size()==38,"dev.4 layout baseline")
	for id in saved:
		_check(current.get(id)==saved[id],"preserved "+id)
	_check(current.has("ArcBed") and current.has("ArcEntry"),"arc furniture installed")
	_home.climate.time_mode = "frozen"
	_home.climate.minute = 1280
	_home.climate.apply_weather()
	await get_tree().create_timer(0.55).timeout
	var chaise := _home.layout._bodies["Sofa"].find_child("Chaise",true,false) as MeshInstance3D
	_check(chaise != null and chaise.material_override.get_shader_parameter("throw_contact") is ImageTexture3D,"chaise contact volume")
	await _capture("sofa",Vector3(-0.58,1.39,-1.75),Vector3(-1.45,0.4,0.69),43)
	await _capture("throw",Vector3(-1.05,1.12,-0.56),Vector3(-1.79,0.34,0.202),47)
	await _capture("bedroom",Vector3(5.54,1.07,-0.224),Vector3(9.54,1.035,-0.39),61)
	await _capture("entry",Vector3(-1.74,1.18,2.38),Vector3(-4.54,1.34,6.42),48)
	await _capture("linen",Vector3(7.23,1.48,0.57),Vector3(9.23,0.81,-1.17),45)
	await _capture("nook",Vector3(6.58,1.28,0.22),Vector3(9.71,1.55,1.36),62)
	await _capture("gallery",Vector3(-4.91,1.27,3.8),Vector3(-5.35,1.21,6.62),53)
	await _capture("seat",Vector3(-4.53,1.32,4.74),Vector3(-6.95,1.24,5.59),57)
	for point in [Vector3(-6.75,0,3.65),Vector3(-5.97,0,5.42),Vector3(7.18,0,0.27),Vector3(8.01,0,1.21)]:
		_check(_home._safe_position(point),"clearance "+str(point))
	if current.has("ArcBed"):
		_home._sit_at("ArcBed")
		await get_tree().create_timer(0.85).timeout
		_check(_home.player.seat_id=="ArcBed","bed seat")
		await _home._sleep_in_bed()
		_check(is_equal_approx(_home.climate.minute,420.0),"sleep to seven")
		await _capture("throw_day",Vector3(-1.05,1.12,-0.56),Vector3(-1.79,0.34,0.202),47)
		await _capture("morning",Vector3(5.69,1.12,-0.28),Vector3(9.54,1.08,-0.41),64)
		_home.climate.minute = 1280
		_home.climate.apply_weather()
		_check(_home._save(_home.snapshot()),"save temporary layout")
		_home._restore(_home.store.load_latest(),false,false)
		var restored := _home.layout.snapshot()
		_check(restored.size()==current.size(),"layout reload count")
		for key in current:
			var a: Variant = current[key]
			var b: Variant = restored.get(key)
			var matches: bool = a==b
			if a is Array and b is Array and a.size()==b.size():
				matches = a.slice(3)==b.slice(3)
				for i in 3:
					matches = matches and absf(a[i]-b[i])<0.000001
			_check(matches,"reload "+key)
	print("ARC perf ",await _benchmark())
	_home.room.set_light("arc_gallery",false,0.8,2700)
	_check(not _home.room._fixtures["arc_gallery"]["light"].visible,"gallery switch")
	for id in ["ArcChair","ArcBench","ArcSeat"]:
		_home._sit_at(id)
		await get_tree().create_timer(0.6).timeout
		_check(_home.player.seat_id==id,"sit "+id)
		_home.player.stand()


func _benchmark() -> Dictionary:
	var samples: Array[float] = []
	var duration := clampf(float(_home.arguments.get("bench-seconds", "6")), 2.0, 180.0)
	var begin := Time.get_ticks_usec()
	var previous := begin
	var now := begin
	var peak_draws := 0.0
	while now - begin < duration * 1000000.0:
		var elapsed := float(now - begin) / 1000000.0
		var eye := Vector3(2.9 * cos(elapsed * 0.57), 1.64, 1.77 + 0.5 * sin(elapsed * 0.42))
		_camera.position = eye
		_camera.look_at(Vector3(0, 1.23, -3.9))
		if _home.arguments.has("studio-study"):
			_camera.position = Vector3(-7.8,1.53,3.65+sin(elapsed*2)*0.34)
			_camera.look_at(Vector3(-11,1.23,3.65))
		if _home.arguments.has("arc-study"):
			var bedroom := elapsed < duration*0.5
			_camera.position = Vector3(5.85,1.41,sin(elapsed)*0.37) if bedroom else Vector3(-2.7+sin(elapsed),1.4,2.62)
			_camera.look_at(Vector3(9.54,1.21,0.07) if bedroom else Vector3(-4.9,1.30,6.42))
		await RenderingServer.frame_post_draw
		now = Time.get_ticks_usec()
		samples.append(float(now - previous) / 1000.0)
		previous = now
		peak_draws = maxf(peak_draws, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	samples.sort()
	var elapsed_seconds := float(now - begin) / 1000000.0
	return {
		"seconds": elapsed_seconds, "frames": samples.size(), "average_fps": samples.size() / elapsed_seconds,
		"p95_ms": samples[ceili(samples.size() * 0.95) - 1], "p99_ms": samples[ceili(samples.size() * 0.99) - 1],
		"peak_draws": peak_draws, "renderer_video_bytes": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),
	}


func _exercise_player() -> void:
	var player := _home.player
	player.camera.make_current()
	player.position = Vector3(0.7, 0.015, -2.30)
	player.yaw = 0
	player.pitch = 0
	await get_tree().physics_frame
	Input.action_press("move_forward")
	for frame in range(32):
		await get_tree().physics_frame
	Input.action_release("move_forward")
	_check(player.position.z < -2.58 and player.position.z > -2.9, "movement reaches and stops at the window collision")
	player.position = Vector3(0, 0.015, -0.015)
	var direction := player.position.direction_to(Vector3(0, -1.08, 0.90))
	player.yaw = atan2(-direction.x, -direction.z)
	player.pitch = asin(direction.y)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_use_key()
	await get_tree().create_timer(0.45).timeout
	var pivot := player.camera.global_position
	await get_tree().create_timer(0.065).timeout
	_check(player.seated and pivot.distance_to(player.camera.global_position) < 0.02 and pivot.y > 1.38, "pause at the turn before lowering into the sofa")
	await get_tree().create_timer(0.68).timeout
	_check(player.seated and player.camera.global_position.distance_to(PrototypeRoom.SEAT_EYE) < 0.08, "use the sofa and reach the seat camera")
	_use_key()
	await get_tree().create_timer(0.55).timeout
	_check(not player.seated and absf(player.camera.global_position.y - (player.position.y + HavenPlayer.EYE)) < 0.08, "stand and restore eye height")
	player.position = Vector3(2.36, 0.015, 0.55)
	player.yaw = 0
	player.pitch = -0.18
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(_home._target() == _home.room.lamp_handle, "the normal interaction ray hits the floor lamp")
	var old_lamp := _home.room.lamp.visible
	_use_key()
	await get_tree().create_timer(0.08).timeout
	_check(_home.room.lamp.visible != old_lamp, "toggle one furniture action through normal input")
	_check(_home.room.chime.playing, "switch starts a spatial cue on the lamp")
	await _exercise_seat("DeskChair", Vector3(3.10, 0.018, 0.02), Vector3(4.03, 0.57, -0.235), "desk-seated")
	await _exercise_seat("DrumKit", Vector3(-1.76, 0.018, 4.72), Vector3(-3.48, 0.57, 4.65), "drums-seated")
	var chair := _home.layout._bodies["CornerChair"]
	await _exercise_seat("CornerChair", Vector3(1.74, 0.018, 4.68), chair.global_position + Vector3.UP * 0.53, "reading-seated")
	await _exercise_bar()


func _exercise_bar() -> void:
	var player := _home.player
	var corner := _home.room.reading_corner
	var layout := _home.layout
	var machine := corner.machine
	player.position = machine.global_position + Vector3(0.84,0,0.24)
	player.position.y = 0.018
	var ray := (machine.global_position + Vector3.UP * 0.25 - player.position - Vector3.UP * HavenPlayer.EYE).normalized()
	player.yaw = atan2(-ray.x, -ray.z)
	player.pitch = asin(ray.y)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(_home._target() == machine, "coffee machine is reachable from the aisle")
	_home._use_object()
	_check(corner.brewing and machine.get_node("Extraction").visible, "the coffee machine starts pouring")
	var copy := layout._make_placed("placed_999", "stock/CornerCoffeeBar")
	copy.position = Vector3(-0.63, 0, 4.61)
	var other := copy.get_node("EspressoMachine") as StaticBody3D
	_check(not other.get_meta("brewing", true) and not other.get_node("Extraction").visible, "copying a working coffee machine resets the new machine")
	corner.brew(other)
	_check(other.get_node("Extraction").visible, "the copied machine can pour independently")
	await get_tree().create_timer(2.44).timeout
	_check(not corner.brewing and machine.get_node("Espresso").visible and other.get_node("Espresso").visible, "both coffee machines finish pouring")
	_home.room.unregister_placed_light("placed_999")
	copy.free()


func _exercise_seat(id: String, standing: Vector3, focus: Vector3, capture: String) -> void:
	var player := _home.player
	player.position = standing
	var direction := (focus - standing - Vector3.UP * HavenPlayer.EYE).normalized()
	player.yaw = atan2(-direction.x, -direction.z)
	player.pitch = asin(direction.y)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_home._use_object()
	await get_tree().create_timer(1.17).timeout
	_check(player.seat_id == id and player.camera.global_position.distance_to(_home.room.seats[id].global_position) < 0.04, "sit at " + id + " through the ordinary interaction ray")
	await _write_capture(capture)
	player.stand()
	await get_tree().create_timer(0.50).timeout
	_check(not player.seated and player.position.distance_to(standing) < 0.06, "stand back into the adjacent clear aisle")


func _use_key() -> void:
	_emit_action("use_object")


func _emit_action(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	var up := InputEventAction.new()
	up.action = action
	Input.parse_input_event(up)


func _exercise_furniture() -> void:
	var player := _home.player
	player.position = Vector3(0.15, 0.015, -1.73)
	player.yaw = 0.0
	player.pitch = -0.29
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(_home._target() == _home.room.window_handle, "point at the physical window handle")
	_use_key()
	await get_tree().create_timer(0.10).timeout
	_check(_home.room.window_open and _home.sound._city_filter.cutoff_hz > 4500.0, "open glazing and reduce window attenuation")
	await get_tree().create_timer(0.52).timeout
	_check(is_equal_approx(_home.room._sliding_pane.position.x, 2.37) and is_equal_approx(_home.room.window_handle.global_position.x, 1.309), "window pull follows the sliding pane to the end of the rail")
	_emit_action("switch_curtains")
	await get_tree().create_timer(0.88).timeout
	_check(_home.room.curtains_closed and _home.room._curtains[0].scale.x > 0.95, "close the curtains and animate them across the glass")
	_emit_action("switch_curtains")
	await get_tree().create_timer(0.87).timeout
	player.position = Vector3(-3.20, 0.015, -1.03)
	var vector := (Vector3(-4.16, 1.04, -1.71) - (player.position + Vector3.UP * HavenPlayer.EYE)).normalized()
	player.yaw = atan2(-vector.x, -vector.z)
	player.pitch = asin(vector.y)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(_home._target() == _home.room.record_handle, "point at the physical record player")
	_use_key()
	await get_tree().create_timer(0.14).timeout
	_check(_home.sound.playing() and _home.room._record_playing, "start spatial music and spin the record through normal input")
	_emit_action("music_output")
	await get_tree().process_frame
	_check(_home.sound.use_floor_speakers and _home.sound._speakers.size() == 2 and _home.sound._speakers[0].playing and _home.sound._speakers[1].playing and _home.sound.music.volume_db <= -79.0, "B routes the active record to both rear floor speakers")
	_use_key()
	await get_tree().create_timer(0.12).timeout
	_check(not _home.sound.playing() and not _home.sound._speakers[0].playing and not _home.sound._speakers[1].playing and _home.sound.record_position() > 0.0, "pausing the record silences both floor speakers and holds the playhead")
	_use_key()
	await get_tree().create_timer(0.12).timeout
	_check(_home.sound.playing() and _home.sound._speakers[0].playing and _home.sound._speakers[1].playing, "resume the record through both floor speakers")
	var source := ProjectSettings.globalize_path("res://assets/after_the_last_train.wav")
	var error := _home.sound.import_record(_home.store.root, source)
	var current := _home.snapshot()
	var saved := _home._save(current)
	_check(error.is_empty() and not _home.sound.track_file.is_empty() and saved, "copy a local audio file into the profile and save the stable media reference")
	_home.sound.music.stop()
	_home._restore(_home.store.load_latest())
	_check(_home.sound.playing() and _home.room.window_open, "restore music and window state from the committed profile")
	_check(_home.sound.use_floor_speakers and _home.sound._speakers[0].playing and _home.sound._speakers[1].playing, "reload the selected record output and resume both speakers")
	_emit_action("music_output")
	await get_tree().process_frame
	_check(not _home.sound.use_floor_speakers and not _home.sound._speakers[0].playing and not _home.sound._speakers[1].playing and _home.sound.playing(), "return sound to the turntable without stopping the record")


func _check_city_footprints() -> void:
	var footprints: Array[Rect2] = []
	var grounded := true
	for node in _home.climate._landscape.find_children("*", "MeshInstance3D", true, false):
		if not node.has_meta("city_footprint"):
			continue
		var box: Vector3 = node.get_meta("city_footprint")
		var center: Vector3 = node.global_position
		grounded = grounded and absf(center.y - box.y / 2.0 - (TokyoPrototype.TERRAIN_HEIGHT + 0.10)) < 0.002
		var footprint := Rect2(Vector2(center.x - box.x / 2.0, center.z - box.z / 2.0), Vector2(box.x, box.z))
		for earlier in footprints:
			grounded = grounded and not earlier.intersects(footprint)
		footprints.append(footprint)
	_check(grounded and footprints.size() >= 145, "Tokyo buildings meet the block surface and use distinct footprints")


func _exercise_world() -> void:
	var world := _home.climate
	_track_switch_memory = true
	var player := _home.player
	player.position = Vector3(-1.98, 0.013, 2.35)
	player.yaw = 0
	await get_tree().physics_frame
	Input.action_press("move_back")
	for step in range(150):
		await get_tree().physics_frame
	Input.action_release("move_back")
	_check(player.position.z > PrototypeRoom.REAR_Z - 0.55 and player.position.z < PrototypeRoom.REAR_Z - 0.26, "walk into the extended rear aisle and stop at its new exterior wall")
	var music := _home.sound.music.stream
	var xz := Vector2(player.position.x, player.position.z)
	var old_path: String = world.sources["forest"]
	world.sources["forest"] = "res://tests/nonexistent_scene_for_recovery.gd"
	_check(not (await world.switch_landscape("forest")) and world.landscape_id == "tokyo" and not _home.room.curtains_closed, "restore curtains and Tokyo after a failed staged transition")
	world.sources["forest"] = old_path
	_check(await world.switch_landscape("forest"), "switch to forest after closing and reopening curtains")
	_check(_home.sound.playing() and _home.sound.music.stream == music and xz.is_equal_approx(Vector2(player.position.x, player.position.z)), "landscape changes preserve the player and playback")
	_camera.make_current()
	world.minute = 1030
	world.apply_light()
	await _capture("forest-evening", PrototypeRoom.SEAT_EYE, Vector3(-0.9, 0.58, -14.4))
	world.transition_seconds = 0.025
	var combinations := 0
	var switched := true
	for id: String in ["forest", "lake", "tokyo"]:
		switched = (await world.switch_landscape(id)) and switched
		for weather: String in WorldClimate.WEATHER:
			for time: int in [720, 1070, 1300]:
				world.weather_id = weather
				world.intensity = 0.82
				world.minute = time
				world.apply_weather()
				if world._rain.emitting == (weather == "rain") and world._snow.emitting == (weather == "snow") and world.landscape_id == id:
					combinations += 1
		if id == "lake":
			world.minute = 720
			world.weather_id = "clear"
			world.apply_weather()
			await _capture("lake-day", PrototypeRoom.SEAT_EYE, Vector3(0.8, 0.45, -19.0))
	_check(combinations == 45 and switched, "all 45 landscape, weather and time combinations update independently")
	for cycle in range(20):
		var id: String = ["lake", "forest", "tokyo"][cycle % 3]
		switched = (await world.switch_landscape(id)) and switched
	_check(switched, "20 repeated landscape switches complete and leave a valid scene")
	await world.switch_landscape("tokyo")
	_track_switch_memory = false
	world.weather_id = "clear"
	world.natural_weather = true
	world._weather_elapsed = WorldClimate.WEATHER_PERIOD
	await get_tree().process_frame
	await get_tree().process_frame
	_check(world.weather_id == "cloudy" and world._weather_elapsed < 2.0, "natural weather advances to its next state without wall-clock changes")
	world.natural_weather = false
	world.time_mode = "running"
	world.rate = 4.0
	world.minute = 400
	await get_tree().create_timer(0.24).timeout
	_check(world.minute > 400.5, "independent clock advances while the window stays active")
	world.time_mode = "frozen"
	world.rate = 1.0
	world.minute = 720
	world.weather_id = "snow"
	world.apply_weather()
	await get_tree().create_timer(1.15).timeout
	await _capture("tokyo-snow-day", Vector3(0.65, 1.65, -2.39), Vector3(2.0, 1.2, -27.0))
	world.weather_id = "clear"
	world.apply_weather()
	_check(not world._snow.visible and not world._snow.emitting, "snow vanishes when changing to clear weather")
	await _capture("tokyo-clear-after-snow", Vector3(0.65, 1.65, -2.39), Vector3(2.0, 1.2, -27.0))
	await _capture("rear-ceiling-day", Vector3(0.30, 1.65, 2.40), Vector3(-0.50, 2.78, 6.75), 76.0)
	world.weather_id = "rain"
	world.minute = 1300
	world.apply_weather()
	await get_tree().create_timer(1.3).timeout
	await _capture("tokyo-rain", Vector3(-3.5, 1.65, -2.36), Vector3(-1.75, 0.24, -17))
	_check(WorldClimate.after_offline(1370, "advance", 2, 100.0, 150.0, 400.0) == 30.0 and
		WorldClimate.after_offline(120, "pause", 2, 100.0, 150.0, 400.0) == 120.0 and
		WorldClimate.after_offline(120, "real", 2, 100.0, 150.0, 400.0) == 400.0 and
		WorldClimate.after_offline(120, "advance", 2, 150.0, 100.0, 400.0) == 120.0, "offline rules support pause, advance, local time, midnight and backward system clocks")
	_home.room.schedule_light("desk", true, 20, 5)
	_home.room.evaluate_light_schedule(1300)
	_check(_home.room.lights["desk"]["enabled"], "the timed desk light turns on before midnight")
	_home.room.evaluate_light_schedule(420)
	_check(not _home.room.lights["desk"]["enabled"], "the timed desk light switches off after its overnight period")
	_home.room.schedule_light("desk", false, 20, 5)
	_home.room.preset_lighting("warm")
	_home.room.saved_lighting = _home.room.lights.duplicate(true)
	_home.room.preset_lighting("night")
	_home.room.apply_lights(_home.room.saved_lighting)
	_check(_home.room.lights["desk"]["enabled"], "a custom light scene restores the individual lights")
	_home._open_environment()
	await _write_capture("environment-panel")
	_home._close_environment()
	await world.switch_landscape("lake")
	world.weather_id = "snow"
	world.minute = 710.0
	world.apply_weather()
	_home.room.set_light("desk", false, 0.42, 4200)
	var saved := _home._save(_home.snapshot())
	await world.switch_landscape("tokyo")
	world.weather_id = "clear"
	_home.room.set_light("desk", true, 1.0, 2800)
	_home._restore(_home.store.load_latest(), false)
	_check(saved and world.landscape_id == "lake" and world.weather_id == "snow" and is_equal_approx(world.minute, 710.0)
		and not _home.room.lights["desk"]["enabled"] and _home.room.lights["desk"]["kelvin"] == 4200, "reload the committed landscape, weather, clock and individual lamp state")
	await world.switch_landscape("tokyo")
	world.weather_id = "clear"
	world.minute = 1300.0
	world.apply_weather()
	player.camera.make_current()


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS ", description)
	else:
		_failures.append(description)
		printerr("FAIL ", description)

func _play_key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	_home._input(event)

func _play_test() -> void:
	var s := _home.session
	var bus := AudioServer.get_bus_index("Haven Music")
	var tap := AudioEffectCapture.new()
	tap.buffer_length = 2
	AudioServer.add_bus_effect(bus,tap)
	_home.player.camera.make_current()
	for id in ["MixChair","StudioBench","DrumKit","MarcusMillerStyleBass"]:
		var bass: bool = id=="MarcusMillerStyleBass"
		if bass:
			var instrument := _home.layout._bodies[id]
			_home.player.position = instrument.position+Vector3(0.86,0,0.35)
			_home.player.yaw = 1.184
			_home.player.pitch = -0.88
			await get_tree().create_timer(0.3).timeout
			_check(_home._target()==instrument,"bass ray")
			_play_key(KEY_E,true)
			_play_key(KEY_E,false)
		else:
			if not _home.player.seated:
				_home._sit_at(id)
			await get_tree().create_timer(0.85).timeout
			_play_key(KEY_TAB,true)
			_play_key(KEY_TAB,false)
		_check(s.visible and s.kind==s.TYPES[id],"start "+id)
		if not s.visible:
			continue
		await get_tree().create_timer(0.23).timeout
		tap.clear_buffer()
		for code in [KEY_A,KEY_D,KEY_G]:
			_play_key(code,true)
		_check(s.held.size()==3,"three note input "+id)
		await get_tree().create_timer(0.23).timeout
		var frames := tap.get_buffer(tap.get_frames_available())
		var peak := 0.0
		for frame in frames:
			peak = maxf(peak,maxf(absf(frame.x),absf(frame.y)))
		print("PLAY ",id," frames=",frames.size()," peak=",peak)
		_check(peak>0.0002 and peak<0.99,"audible mix "+id)
		await _write_capture("play-"+s.kind)
		if s.kind=="kit":
			tap.clear_buffer()
			for n in 8:
				s.release(n)
				s.strike(n,true)
			await get_tree().create_timer(0.21).timeout
			var stress := tap.get_buffer(tap.get_frames_available())
			var largest := 0.0
			for frame in stress:
				largest = maxf(largest,maxf(absf(frame.x),absf(frame.y)))
			_check(largest>0.001 and largest<0.99,"eight accented pads")
			print("KIT peak ",largest)
			for n in 8:
				s.release(n)
		_play_key(KEY_SPACE,true)
		for code in [KEY_A,KEY_D,KEY_G]:
			_play_key(code,false)
		if s.kind!="kit":
			_check(s.sustained.size()==3,"pedal "+id)
			_play_key(KEY_SPACE,false)
			var old := s.base
			_play_key(KEY_X,true)
			_check(s.base==old+12,"octave "+id)
		else:
			for key in [KEY_S,KEY_F,KEY_H,KEY_J,KEY_K]:
				_play_key(key,true)
				_play_key(key,false)
		await RenderingServer.frame_post_draw
		var click := InputEventMouseButton.new()
		click.position = s.zones[1].get_center()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		_home._input(click)
		_check(s.held.has(1),"pointer strike "+id)
		click.pressed = false
		_home._input(click)
		_check(s.held.is_empty(),"pointer release "+id)
		_play_key(KEY_ESCAPE,true)
		_play_key(KEY_ESCAPE,false)
		_check(not s.visible and not _home.menu.visible and _home.player.enabled,"exit "+id)
		if _home.player.seated:
			_home.player.stand()
			await get_tree().create_timer(0.65).timeout
	AudioServer.remove_bus_effect(bus,AudioServer.get_bus_effect_count(bus)-1)
	_camera.make_current()
	_home.overlay.hide()

func _reference_views() -> void:
	# Existing catalogue only. Never persist concept staging, even in the test copy.
	_home._profile_ready = false
	var room := _home.room
	var furniture := _home.layout._bodies
	furniture["BedroomPlant"].position = Vector3(10.02,0,2.29)
	furniture["BedroomReadingLamp"].position = Vector3(10.04,0,0.21)
	var chair := FurnitureCatalog.build("ReferenceChair","armchair",room)
	chair.position = Vector3(9.70,0,1.17)
	chair.rotation.y = 1.19
	var table := FurnitureCatalog.build("ReferenceTea","table",room)
	table.position = Vector3(9.01,0,1.88)
	var gallery := room.get_node("Listening gallery")
	var art := gallery.duplicate(0) as Node3D
	room.add_child(art)
	art.position = Vector3(10.43,0,1.26)
	art.rotation.y = PI/2
	art.scale = Vector3(0.63,0.88,0.84)
	for child in art.get_children():
		if absf(child.position.x)>0.4 and child.position.y<2.5:
			child.hide()
		elif child.position.y<2.5 and child is MeshInstance3D:
			child.scale.x = 2.85
			if child.material_override is ShaderMaterial:
				var mat := child.material_override.duplicate() as ShaderMaterial
				var flat := Shader.new()
				flat.code = mat.shader.code.replace("vec2(1.0, 1.38)","vec2(2.04, 1.38)")
				mat.shader = flat
				mat.set_shader_parameter("plate",1)
				child.material_override = mat
	for lamp in art.find_children("*","OmniLight3D",true,false):
		lamp.light_energy = 0.38
	await _capture("idea-bedroom",Vector3(5.5,1.56,1.36),Vector3(9.12,1.0,-1.01),75)
	await _capture("idea-bed-focus",Vector3(6.18,1.51,-0.17),Vector3(9.86,1.28,0.86),62)
	furniture["placed_1"].position = Vector3(-3.96,0,6.45)
	var entry_rug := furniture["BedroomRug"].duplicate(0) as Node3D
	room.add_child(entry_rug)
	entry_rug.position = Vector3(-2.98,0,5.81)
	entry_rug.scale = Vector3(0.56,1,0.67)
	var glow := FurnitureCatalog.build("EntryGlow","lantern",room)
	glow.position = Vector3(-6.58,0,4.84)
	var bench := FurnitureCatalog.build("ReferenceBench","bench",room)
	bench.position = Vector3(-7.0,0,5.50)
	bench.rotation.y = -PI/2
	var fern := FurnitureCatalog.build("ReferenceFern","potted_tree",room)
	fern.position = Vector3(-2.02,0,6.53)
	await _capture("idea-door",Vector3(-1.58,1.57,2.48),Vector3(-4.46,1.21,6.7),78)
	var listener := furniture["CornerChair"].duplicate(0) as Node3D
	room.add_child(listener)
	listener.position = Vector3(-5.02,0,-0.64)
	listener.rotation.y = -0.9
	var lamp := FurnitureCatalog.build("ListeningLamp","floor_lamp",room)
	lamp.position = Vector3(-5.78,0,-0.52)
	await _capture("idea-corner",Vector3(-3.88,1.6,3.28),Vector3(-6.55,1.26,-1.23),68)
	await _capture("idea-wide",Vector3(2.8,1.62,4.42),Vector3(-2.46,1.23,-0.32),72)


func _lounge_study() -> void:
	_home.climate.time_mode = "frozen"
	_home.climate.minute = 1260
	_home.climate.apply_weather()
	var cat := _home.get_node("Kitten") as Node3D
	var pet = cat
	pet.timer = 100
	var couch := _home.room.seat
	var focus := couch.to_global(pet.CUSHION)
	var eye := focus+couch.global_basis*Vector3(.28,.216,-.961)
	await get_tree().create_timer(.6).timeout
	await _capture("awake",eye,focus+Vector3.UP*.111,27)
	pet.timer = .01
	await get_tree().create_timer(2).timeout
	await _capture("sleep",eye,focus+Vector3.UP*.111,27)
	cat.set_physics_process(false)
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var path := ProjectSettings.globalize_path("res://../_local/lounge.glb")
	_check(doc.append_from_file(path,state)==OK,"read lounge")
	var group := doc.generate_scene(state) as Node3D
	add_child(group)
	for part: MeshInstance3D in group.find_children("*","MeshInstance3D",true,false):
		for i in part.mesh.get_surface_count():
			var mat := part.mesh.surface_get_material(i) as StandardMaterial3D
			var key := mat.resource_name
			if key=="Light":
				part.set_surface_override_material(i,HavenGeometry.glow(Color("ffb451"),1.55))
			elif key in ["Walnut","Oak","Feet","Basket"]:
				part.set_surface_override_material(i,_home.room._finish(mat.albedo_color,1,.54))
			elif key in ["Tweed","Edge","Rug","Wine","Wheat","Spice","Rust","Flax"]:
				part.set_surface_override_material(i,_home.room._finish(mat.albedo_color,5 if key in ["Rug","Tweed"] else 6,.92,1.2))
	for loc in [Vector3(-.032,.528,1.27),Vector3(.098,.578,.985),Vector3(-.65,1.48,.34)]:
		var lamp := OmniLight3D.new()
		group.add_child(lamp)
		lamp.position=loc
		lamp.light_color=Color("ffba72")
		lamp.omni_range=2.9 if loc.y>1 else .8
		lamp.light_energy=1.1 if loc.y>1 else .085
		lamp.shadow_enabled=true
		lamp.shadow_bias=.025
	for coffee in [true,false]:
		var label := "coffee" if coffee else "books"
		if not coffee:
			_home.layout._bodies["CornerChair"].hide()
			_home.layout._bodies["CornerLamp"].position.x -= 0.29
		group.position = Vector3(2.73,0,-2.27) if coffee else Vector3(2.91,0,5.63)
		group.rotation.y = -.27 if coffee else -2.58
		cat.position=group.to_global(Vector3(-.169,.442,.231))
		cat.rotation.y=group.rotation.y-1.04
		await get_tree().create_timer(.5).timeout
		await _capture(label,group.to_global(Vector3(-1.62,1.22,2.84) if coffee else Vector3(1.39,1.19,2.95)),group.to_global(Vector3(.14,.53,.43)),49)
		await _capture(label+"-wide",group.to_global(Vector3(-1.34,1.56,3.62) if coffee else Vector3(1.02,1.56,3.65)),group.to_global(Vector3(.22,.74,.47)),57)
		await _capture(label+"-nap",group.to_global(Vector3(-.41,.696,1.14)),cat.position+Vector3.UP*.105,28)
		await _capture(label+"-close",group.to_global(Vector3(.95,.762,2.12)),group.to_global(Vector3(.05,.43,.65)),45)
		await _capture(label+"-table",group.to_global(Vector3(-.38,.69,1.94)),group.to_global(Vector3(0,.38,1.11)),44)
	group.queue_free()
	await get_tree().create_timer(.4).timeout

func _cafe_study() -> void:
	var room := _home.room
	var bar := room.get_node("WindowCafe") as Node3D
	var layout := _home.layout
	print("Cafe layout ",layout._layout.keys())
	var baseline := _home.store.load_latest()
	var saved: Dictionary = baseline.get("furniture_layout",{})
	var valid := true
	for id in saved:
		if not saved[id] is Array or id=="CornerCoffeeBar":
			continue
		var now: Array = layout._layout.get(id,[])
		var x: float = saved[id][0]
		if x>=5 and baseline.get("window_bays",5)==5:
			x+=2.4
		if now.is_empty() or absf(now[0]-x)>.001 or absf(now[1]-saved[id][1])>.001:
			print("Layout delta ",id," ",now)
			valid=false
	_check(valid,"preserve old layout across bay extension")
	_check(room.get_children().filter(func(n): return n is MeshInstance3D and n.material_override==room._glass).size()==6,"six panes")
	_home.climate.time_mode="frozen"
	_home.climate.minute=1260
	_home.climate.apply_weather()
	room.set_light("cafe",true,.86,2700)
	await get_tree().create_timer(.45).timeout
	var cat := _home.get_node("Kitten") as Node3D
	cat.set("timer",0.01)
	await get_tree().create_timer(1.86).timeout
	await _capture("kitten-cafe",Vector3(4.47,.786,-.91),Vector3(4.97,.534,-.215),32)
	await _capture("hero",Vector3(2.65,1.285,.78),Vector3(4.77,1.075,-1.48),72)
	await _capture("arm",Vector3(3.37,.953,-1.16),Vector3(5.12,.72,-.065),51)
	await _capture("corner",Vector3(2.71,1.31,1.47),Vector3(4.83,1.09,-1.18),67)
	await _capture("wall",Vector3(4.06,1.49,-1.92),Vector3(6.91,1.39,-.93),58)
	await _capture("curve",Vector3(3.51,1.53,2.78),Vector3(5.55,1.02,.14),54)
	await _capture("lounge",Vector3(3.56,1.15,-2.29),Vector3(5.39,.71,-.11),49)
	await _capture("wide",Vector3(.71,1.67,3.38),Vector3(4.48,1.22,-.95),62)
	for x in [3.4,4.5,5.5,6.1]:
		_check(_home._safe_position(Vector3(x,.02,-2.24)),"window route "+str(x))
	_check(_home._safe_position(Vector3(7.35,.02,1.55)),"bedroom doorway")
	await _capture("bedroom-bay",Vector3(7.34,1.51,1.51),Vector3(10.87,1.0,-.58),72)
	await _capture("shelf",Vector3(4.32,1.164,2.118),Vector3(5.21,.58,.66),48)
	room.set_curtains(true,false)
	await _capture("drape",Vector3(2.58,1.43,1.53),Vector3(2.11,1.42,-2.5),71)
	room.set_curtains(false,false)
	var unit := bar.get_node("CafeMachine") as StaticBody3D
	_home.player.position=Vector3(6.03,.02,-1.42)
	_home.player.yaw=-PI/2
	_home.player.pitch=-.53
	await get_tree().create_timer(.24).timeout
	print("Target ",_home._target())
	_check(_home._target()==unit,"espresso reachable")
	room.reading_corner.brew(unit)
	await _capture("brew",Vector3(6.24,1.27,-1.70),Vector3(6.89,1.106,-1.36),53)
	await get_tree().create_timer(2.5).timeout
	_check(unit.get_node("Espresso").visible,"coffee ready")
	_home.player.position=Vector3(3.77,.02,-.23)
	_home.player.yaw = -PI/2
	_home.player.pitch = -.91
	await get_tree().create_timer(.2).timeout
	_check(_home._target()==bar.get_node("CafeSofa"),"seat reachable from aisle")
	_home._use_object()
	await get_tree().create_timer(1.32).timeout
	var cam := _home.player.camera
	_check(_home.player.seated and cam.global_position.distance_to(room.seats["CafeSofa"].global_position)<.06,"cafe seat")
	await _capture("view",cam.global_position,cam.global_position-cam.global_basis.z,cam.fov)
	var state := _home.snapshot()
	_check(_home._save(state),"save six bay apartment")
	_home._restore(_home.store.load_latest(),false)
	_check(_home.player.seat_id=="CafeSofa","restore cafe seat")
	_check(_home.snapshot().furniture_layout==state.furniture_layout or JSON.stringify(_home.snapshot().furniture_layout)==JSON.stringify(state.furniture_layout),"six-bay layout stable on reload")
	room.set_light("cafe",false,.86,2700)
	_check(not room._fixtures["cafe"].light.visible,"cafe switch off")
	room.set_light("cafe",true,.86,2700)
	_check(room._fixtures["cafe"].light.visible,"cafe switch on")
	var tick := Time.get_ticks_usec()
	for i in 120:
		await RenderingServer.frame_post_draw
	print("Cafe FPS ",120000000.0/(Time.get_ticks_usec()-tick))

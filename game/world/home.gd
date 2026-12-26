class_name HavenHome
extends Node3D

const AUTOSAVE_INTERVAL := 2.0
const CHECK_INTERVAL := 0.25
const USE_DISTANCE := 2.3

var session := preload("res://ui/play_session.gd").new()
var player: HavenPlayer
var room: PrototypeRoom
var store: WorldStore
var sound: HomeAudio
var menu: HomeMenu
var climate: WorldClimate
var controls: EnvironmentPanel
var layout: FurnitureLayout
var desktop: HavenDesktop
var computer: DeskScreen
var overlay: CanvasLayer
var interaction_label: Label
var status_label: Label
var arguments: Dictionary = {}
var _last_observed: Dictionary = {}
var _last_committed: Dictionary = {}
var _check_in := CHECK_INTERVAL
var _stable_for := 0.0
var _closing := false
var _sleeping := false
var _profile_ready := false
var _menu_camera: Camera3D
var _changing_view := false
var _show_hud := true
var _skip_intro := false
var _music_level := 0.82
var _city_level := 0.73
var _picker: FileDialog
var _backup_picker: FileDialog
var _backup_import := false
var _camera_clock := 0.0
var _world_environment: WorldEnvironment
var _sky_material: ShaderMaterial
var _opened_from_menu := false
var _last_input := 0


func _ready() -> void:
	_configure_input()
	for value in OS.get_cmdline_user_args():
		if value.begins_with("--") and "=" in value:
			var pair := value.trim_prefix("--").split("=", true, 1)
			arguments[pair[0]] = pair[1]
	get_tree().auto_accept_quit = false
	_make_environment()
	room = PrototypeRoom.new()
	room.name = "MainRoom"
	add_child(room)
	player = HavenPlayer.new()
	player.name = "Player"
	player.position = PrototypeRoom.SPAWN
	add_child(player)
	sound = HomeAudio.new()
	add_child(sound)
	sound.bind_floor_speakers(room.props)
	room.speaker_added.connect(sound.add_speaker)
	room.speaker_removed.connect(sound.remove_speaker)
	sound.music.reparent(room.record_cabinet)
	sound.music.position.x -= 2.4
	sound.bind_monitors(room.music_room.monitors)
	sound.music.process_mode = Node.PROCESS_MODE_ALWAYS
	climate = WorldClimate.new()
	add_child(climate)
	climate.initialize(room, sound, _world_environment.environment, _sky_material)
	if DisplayServer.get_name() != "headless":
		var reflection := preload("res://environment/pane_reflection.gd").new()
		add_child(reflection)
		reflection.setup(_world_environment.environment, room._glass, room.bedroom.glass)
	player.footfall.connect(func(point: Vector3): sound.step(point, layout != null and layout.on_rug(point)))
	_make_overlay()
	_create_menu()
	controls = EnvironmentPanel.new()
	add_child(controls)
	controls.initialize(climate, room, menu._theme())
	controls.close_requested.connect(_close_environment)
	layout = FurnitureLayout.new()
	add_child(layout)
	layout.initialize(room, player, menu._theme(), _save_furniture_layout, DisplayServer.get_name() != "headless" and not arguments.has("evidence-dir"))
	desktop = HavenDesktop.new()
	computer = DeskScreen.new()
	add_child(computer)
	computer.initialize(room.desk.get_node("MonitorPicture") as MeshInstance3D)
	computer.viewport.add_child(desktop)
	desktop.initialize(self, menu._theme())
	desktop.exit_requested.connect(_close_desktop)
	_last_input = Time.get_ticks_msec()
	session.setup(self)
	store = WorldStore.new(arguments.get("data-root", _default_profile()))
	store.open()
	layout.photos.initialize(store.root, store.writable)
	layout.keepsakes.library.profile = store.root
	layout.keepsakes.library.writable = store.writable
	layout.music_from_collection = _play_collection_music
	layout._media_dialog.visibility_changed.connect(_collection_dialog_visibility)
	var state := store.load_latest()
	_set_status(store.issue if not store.writable else ("A previous save was recovered." if store.recovered else ""))
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not state.is_empty():
		_restore(state, true, false)
		# Moved furniture can still occupy its old position in the physics
		# broad phase until the next tick. Validate the saved exit point after sync.
		await get_tree().physics_frame
		_restore_view(state)
	else:
		layout.arrange_reading_corner()
		layout.upgrade_arcs({},true)
	menu.sync_settings(_settings())
	sound.set_mix(_music_level, _city_level)
	_last_observed = _without_playhead(snapshot())
	_last_committed = state
	_profile_ready = true
	const KITTEN := preload("res://world/kitten.gd")
	if ResourceLoader.exists(KITTEN.MODEL):
		var kitten := KITTEN.new()
		kitten.name = "Kitten"
		add_child(kitten)
	print("Haven profile: ", store.root, " generation=", store.generation, " writable=", store.writable, " sofa_glb=", room.sofa_imported)
	if arguments.has("evidence-dir") and OS.has_feature("editor"):
		var probe := load("res://tests/visual_probe.gd") as GDScript
		var runner := probe.new() as Node
		add_child(runner)
	elif DisplayServer.get_name() != "headless" and not _skip_intro:
		_open_menu()
	elif DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _default_profile() -> String:
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://../_local/profiles/prototype").simplify_path()
	return OS.get_executable_path().get_base_dir().path_join("../haven-data").simplify_path()


func _configure_input() -> void:
	var mapping := {
		"move_forward": KEY_W, "move_back": KEY_S, "move_left": KEY_A, "move_right": KEY_D,
		"use_object": KEY_E, "toggle_hud": KEY_H, "toggle_window": KEY_F11, "close_haven": KEY_F10,
		"sleep": KEY_N,
		"switch_record": KEY_R, "switch_curtains": KEY_V, "choose_track": KEY_M,
		"environment": KEY_T, "music_output": KEY_B, "edit_layout": KEY_G, "computer": KEY_TAB,
	}
	for action: String in mapping:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			var key := InputEventKey.new()
			key.physical_keycode = mapping[action]
			InputMap.action_add_event(action, key)


func _make_environment() -> void:
	var environment := Environment.new()
	_sky_material = ShaderMaterial.new()
	_sky_material.shader = preload("res://assets/materials/tokyo_sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = _sky_material
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("bcaea8")
	environment.ambient_light_energy = 0.28
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.72
	environment.glow_hdr_threshold = 0.94
	environment.glow_hdr_scale = 1.22
	environment.ssao_enabled = true
	environment.ssao_radius = 0.46
	environment.ssao_intensity = 2.15
	environment.ssao_light_affect = 0.68
	environment.ssao_detail = 0.72
	environment.ssr_enabled = true
	environment.ssr_max_steps = 48
	environment.ssr_depth_tolerance = 0.16
	_world_environment = WorldEnvironment.new()
	_world_environment.environment = environment
	add_child(_world_environment)


func _make_overlay() -> void:
	overlay = CanvasLayer.new()
	add_child(overlay)
	var viewport_ui := Control.new()
	viewport_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(viewport_ui)
	var fonts := SystemFont.new()
	fonts.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Segoe UI"])
	var interface_theme := Theme.new()
	interface_theme.default_font = fonts
	interface_theme.default_font_size = 23
	viewport_ui.theme = interface_theme
	interaction_label = Label.new()
	interaction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interaction_label.add_theme_font_size_override("font_size", 22)
	interaction_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	interaction_label.offset_left = -180
	interaction_label.offset_right = 180
	interaction_label.offset_top = -102
	interaction_label.offset_bottom = -70
	viewport_ui.add_child(interaction_label)
	status_label = Label.new()
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	status_label.offset_left = -520
	status_label.offset_right = -24
	status_label.offset_top = 24
	status_label.offset_bottom = 55
	viewport_ui.add_child(status_label)


func _create_menu() -> void:
	_menu_camera = Camera3D.new()
	_menu_camera.fov = 51.0
	_menu_camera.near = 0.055
	add_child(_menu_camera)
	menu = HomeMenu.new()
	menu.visible = false
	add_child(menu)
	menu.enter_room.connect(_enter_room)
	menu.exit_haven.connect(_finish)
	menu.save_now.connect(_manual_save)
	menu.restore_previous.connect(_restore_previous)
	menu.export_backup.connect(_choose_backup.bind(false))
	menu.import_backup.connect(_choose_backup.bind(true))
	menu.choose_music.connect(_pick_music)
	menu.open_environment.connect(_open_environment)
	menu.settings_changed.connect(_apply_settings)
	_picker = FileDialog.new()
	_picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_picker.access = FileDialog.ACCESS_FILESYSTEM
	_picker.use_native_dialog = true
	_picker.title = "选择本地音乐"
	_picker.filters = PackedStringArray(["*.mp3, *.ogg, *.wav ; 本地音乐"])
	_picker.file_selected.connect(_import_music)
	_picker.canceled.connect(_restore_mouse)
	add_child(_picker)
	_backup_picker = FileDialog.new()
	_backup_picker.file_mode = FileDialog.FILE_MODE_OPEN_DIR
	_backup_picker.access = FileDialog.ACCESS_FILESYSTEM
	_backup_picker.use_native_dialog = true
	_backup_picker.dir_selected.connect(_backup_selected)
	add_child(_backup_picker)


func _choose_backup(importing: bool) -> void:
	_backup_import = importing
	_backup_picker.title = "选择 Haven 备份文件夹" if importing else "选择备份存放位置"
	_backup_picker.current_dir = store.root.get_base_dir()
	_backup_picker.popup_centered_ratio(0.65)


func _backup_selected(directory: String) -> void:
	if not _backup_import:
		var exported := ProfileBackup.export_to(store, snapshot(), directory)
		_set_status(exported.get("error", "备份已导出到所选目录。"))
		return
	if not _save(snapshot(), true):
		_set_status("无法保护当前存档，恢复已停止。")
		return
	var imported := ProfileBackup.restore_from(store, directory)
	if imported.has("error"):
		_set_status(imported["error"])
		return
	if _save(imported["state"], true):
		_restore(imported["state"], false)
		_set_status("已恢复备份。也可以回到上一份有效存档。")


func _process(delta: float) -> void:
	if menu != null and menu.visible and not _changing_view:
		_camera_clock += delta
		_menu_camera.position = Vector3(-2.26 + sin(_camera_clock * 0.12) * 0.14, 1.37, 2.07)
		_menu_camera.look_at(Vector3(-1.69, 1.04, -2.94))
	if _profile_ready and not arguments.has("evidence-dir") and DisplayServer.get_name() != "headless":
		var requested := 60
		if get_window().mode == Window.MODE_MINIMIZED:
			requested = 5
		elif Time.get_ticks_msec() - _last_input >= 60000:
			requested = 15
		elif player.seated:
			requested = 30
		if Engine.max_fps != requested:
			Engine.max_fps = requested


func _input(event: InputEvent) -> void:
	_last_input = Time.get_ticks_msec()
	if _profile_ready and session.handle(event):
		get_viewport().set_input_as_handled()
		return
	if _profile_ready and player.enabled and player.seated and event.is_action_pressed("computer"):
		var seat := player.seat_id
		var kind := "DrumKit" if layout.stock_source(seat,layout._layout)=="DrumKit" else seat
		if session.TYPES.has(kind):
			session.begin(kind,room.seats[seat].get_parent())
			get_viewport().set_input_as_handled()
			return
	if _profile_ready and desktop.visible and not _picker.visible:
		if event.is_action_pressed("close_haven") or event.is_action_pressed("toggle_window"):
			return
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			if not desktop.close_display_popup():
				_close_desktop()
		else:
			computer.forward_event(event)
		get_viewport().set_input_as_handled()
		return
	if _profile_ready and not _closing and not _sleeping and player.enabled and event.is_action_pressed("use_object"):
		_use_object()
		get_viewport().set_input_as_handled()


func _open_environment() -> void:
	if _changing_view:
		return
	_opened_from_menu = menu.visible
	menu.visible = false
	controls.refresh()
	controls.visible = true
	overlay.visible = false
	player.enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _close_environment() -> void:
	controls.visible = false
	if _opened_from_menu:
		_open_menu()
	else:
		player.enabled = true
		overlay.visible = _show_hud
		_restore_mouse()


func _open_desktop() -> void:
	desktop.open_app("home" if desktop._active.is_empty() else desktop._active)
	desktop.show()
	computer.open(player.camera)
	player.enabled = false
	overlay.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _close_desktop() -> void:
	desktop.hide()
	computer.close(player.camera)
	player.enabled = true
	overlay.visible = _show_hud
	_restore_mouse()
	_save(snapshot())


func _open_menu() -> void:
	if _changing_view:
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.enabled = false
	overlay.visible = false
	menu.show_start(store.generation, store.writable)
	_menu_camera.make_current()


func _enter_room() -> void:
	if _changing_view:
		return
	menu.visible = false
	_changing_view = true
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(_menu_camera, "fov", player.camera.fov, 0.57)
	tween.parallel().tween_property(_menu_camera, "global_transform", player.camera.global_transform, 0.57)
	await tween.finished
	player.camera.make_current()
	_menu_camera.fov = 51.0
	player.enabled = true
	_changing_view = false
	overlay.visible = _show_hud
	_restore_mouse()


func _settings() -> Dictionary:
	return {"music_level": _music_level, "city_level": _city_level, "fov": player.camera.fov,
		"sensitivity": player.sensitivity, "bob": player.bob_amount, "skip_intro": _skip_intro}


func _apply_settings(values: Dictionary) -> void:
	_music_level = clampf(float(values.get("music_level", 0.82)), 0.0, 1.0)
	_city_level = clampf(float(values.get("city_level", 0.73)), 0.0, 1.0)
	player.camera.fov = clampf(float(values.get("fov", 72.0)), 56.0, 94.0)
	player.sensitivity = clampf(float(values.get("sensitivity", 1.0)), 0.3, 2.4)
	player.bob_amount = clampf(float(values.get("bob", 0.35)), 0.0, 1.0)
	_skip_intro = values.get("skip_intro", false)
	sound.set_mix(_music_level, _city_level)


func _manual_save() -> void:
	var success := _save(snapshot())
	menu.status("已保存，当前存档 %d。" % store.generation if success else "未保存，请检查资料目录。")


func _restore_previous() -> void:
	if climate.transitioning:
		menu.status("请等景观切换完成。")
		return
	var state := store.previous_snapshot()
	if state.is_empty():
		menu.status("还没有上一份可恢复的存档。")
		return
	_restore(state, false)
	menu.sync_settings(_settings())
	var success := _save(snapshot())
	menu.status("已恢复上一份有效存档。历史版本仍保留。" if success else "已在当前会话加载，写入新存档失败。")


func _pick_music() -> void:
	if not store.writable:
		_set_status("资料处于只读状态。")
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.enabled = false
	_picker.popup_centered_ratio(0.58)


func _import_music(path: String) -> void:
	var issue := sound.import_record(store.root, path)
	if issue.is_empty():
		desktop.remember_track()
		room.set_record_playing(true)
		_save(snapshot())
		_set_status("正在播放「%s」" % sound.track_label)
	else:
		_set_status(issue)
	_restore_mouse()


func _play_collection_music(path: String, title: String) -> void:
	var issue := sound.import_record(store.root, path)
	if issue.is_empty():
		sound.track_label = title
		room.set_record_playing(true)
		_save(snapshot())
		_set_status("正在播放「%s」" % title)
	else:
		_set_status(issue)


func _collection_dialog_visibility() -> void:
	if layout.visible:
		return
	if layout._media_dialog.visible:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		player.enabled = false
	else:
		_restore_mouse()


func _restore_mouse() -> void:
	if not menu.visible and not desktop.visible and not arguments.has("evidence-dir") and DisplayServer.get_name() != "headless":
		player.enabled = true
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	if not _profile_ready:
		return
	if overlay.visible:
		interaction_label.text = _interaction_prompt()
	_check_in -= delta
	if _check_in > 0.0:
		return
	_check_in = CHECK_INTERVAL
	var current := _without_playhead(snapshot())
	if current != _last_observed:
		_last_observed = current
		_stable_for = 0.0
		return
	_stable_for += CHECK_INTERVAL
	if _stable_for >= AUTOSAVE_INTERVAL and current != _without_playhead(_last_committed):
		_save(snapshot())
		_stable_for = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if not _profile_ready or _closing or _sleeping:
		return
	if event.is_action_pressed("toggle_window") and DisplayServer.get_name() != "headless":
		var window := get_window()
		window.mode = Window.MODE_WINDOWED if window.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	elif event.is_action_pressed("close_haven"):
		_finish()
	elif desktop.visible:
		return
	elif event.is_action_pressed("computer") and player.enabled and player.seat_id == "DeskChair" and room.desk.visible:
		_open_desktop()
	elif event.is_action_pressed("sleep") and player.enabled and layout.stock_source(player.seat_id, layout._layout) in ["Bed","ArcBed"]:
		_sleep_in_bed()
	elif layout.visible:
		if event.is_action_pressed("edit_layout") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
			if layout._library.visible:
				layout._library.hide()
			elif not layout._pending_id.is_empty() or not layout.keepsakes.pending.is_empty() or layout._region_mode:
				layout.cancel_placement()
			else:
				layout.close()
		else:
			layout.handle_input(event)
	elif event.is_action_pressed("edit_layout") and player.enabled and not climate.transitioning:
		if player.seated:
			_set_status("请先起身，再按 G 布置房间。")
		else:
			layout.open()
	elif controls.visible and (event.is_action_pressed("environment") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE)):
		_close_environment()
	elif event.is_action_pressed("environment"):
		_open_environment()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if menu.visible:
			_enter_room()
		else:
			_open_menu()
	elif player.enabled:
		if event.is_action_pressed("toggle_hud"):
			_show_hud = not _show_hud
			overlay.visible = _show_hud
		elif event.is_action_pressed("switch_record"):
			_toggle_music()
		elif event.is_action_pressed("music_output") and not event.is_echo():
			sound.set_floor_speakers(not sound.use_floor_speakers)
			_set_status("唱片输出 · 落地音响" if sound.use_floor_speakers else "唱片输出 · 唱片机")
		elif event.is_action_pressed("switch_curtains") and not climate.transitioning:
			room.set_curtains(not room.curtains_closed)
		elif event.is_action_pressed("choose_track"):
			_pick_music()


func _target() -> Object:
	var camera := player.camera
	var start := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(start, start - camera.global_basis.z * USE_DISTANCE, 3, [player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query).get("collider")


func _use_object() -> void:
	if not player.enabled:
		return
	if player.seated:
		player.stand()
		return
	var target := _target()
	var media := _room_media()
	if not media.is_empty():
		layout.open_media(media)
		return
	var photo := _room_photo(target)
	if not photo.is_empty():
		layout.view_photo(photo)
		return
	if target != null and target.has_meta("play_id"):
		session.begin(target.get_meta("play_id"),target)
	elif target != null and target.has_meta("seat_id"):
		_sit_at(target.get_meta("seat_id"))
	elif target != null and target.has_meta("espresso"):
		room.reading_corner.brew(target)
	elif target != null and target.has_meta("light_id"):
		room.toggle_light(target.get_meta("light_id"))
	elif target == room.window_handle:
		room.set_window(not room.window_open, true)
		sound.set_window(room.window_open, true)
	elif target == room.curtain_handle and not climate.transitioning:
		room.set_curtains(not room.curtains_closed)
	elif target == room.record_handle:
		_toggle_music()


func _toggle_music() -> void:
	if sound.source_missing:
		_set_status("找不到原音乐文件。按 M 重新选择。")
		return
	sound.toggle_record()
	room.set_record_playing(sound.playing())


func _interaction_prompt() -> String:
	if not player.enabled:
		return ""
	if player.seated:
		if player.seat_id in ["MixChair","StudioBench"] or layout.stock_source(player.seat_id,layout._layout)=="DrumKit":
			return "Tab  演奏    E  起身"
		if layout.stock_source(player.seat_id, layout._layout) in ["Bed","ArcBed"]:
			return "E 起身    N 小憩" if climate.time_mode == "real" else "E 起身    N 睡到早上"
		if player.seat_id == "DeskChair" and room.desk.visible:
			return "E 起身    Tab 打开电脑"
		return "E  起身"
	var target := _target()
	if not _room_media().is_empty():
		return "E 打开收藏"
	if not _room_photo(target).is_empty():
		return "E 查看照片"
	if target != null and target.has_meta("play_id"):
		return "E  演奏"+session.LABEL[session.TYPES[target.get_meta("play_id")]]
	if target != null and target.has_meta("seat_id"):
		return "E  躺下" if layout.stock_source(target.get_meta("seat_id"), layout._layout) in ["Bed","ArcBed"] else "E  坐下"
	if target != null and target.has_meta("espresso"):
		return "正在萃取…" if target.get_meta("brewing", false) else "E 冲一杯咖啡"
	if target != null and target.has_meta("light_id"):
		return "E  关灯" if room.lights[target.get_meta("light_id")]["enabled"] else "E  开灯"
	if target == room.window_handle:
		return "E  关窗" if room.window_open else "E  开窗"
	if target == room.curtain_handle:
		return "E  拉开窗帘" if room.curtains_closed else "E  合上窗帘"
	if target == room.record_handle:
		var action := "E 暂停唱片" if sound.playing() else "E 播放唱片"
		return action + ("  ·  B 切至唱片机" if sound.use_floor_speakers else "  ·  B 切至落地音响")
	return ""


func snapshot() -> Dictionary:
	var point := player.position
	var state := {
		"room": "main_room",
		"position": [snappedf(point.x, 0.001), snappedf(point.y, 0.001), snappedf(point.z, 0.001)],
		"yaw": snappedf(player.yaw, 0.001), "pitch": snappedf(player.pitch, 0.001),
		"seated": player.seated, "seat_id": player.seat_id, "lamp_on": room.lamp.visible,
		"window_open": room.window_open, "curtains_closed": climate.saved_curtains(),
		"environment": climate.capture_state(), "lights": room.lights.duplicate(true), "floor_speakers": sound.use_floor_speakers,
		"schedules": room.schedules.duplicate(true), "saved_lighting": room.saved_lighting.duplicate(true),
		"furniture_layout": layout.snapshot(), "furniture_revision": 2, "window_bays": 6,
		"surface_decor": layout.decorations(),
		"photo_library": layout.photos.snapshot(), "surface_photos": layout.photo_slots(),
		"surface_moves": layout.surface_moves(),
		"surface_locations": layout.surface_locations(),
		"furniture_finishes": layout.finishes(),
		"personal_collection": layout.keepsakes.library.entries.duplicate(true),
		"keepsakes": layout.keepsakes.items.duplicate(true),
		"haven_desktop": desktop.snapshot(),
		"record_file": sound.track_file, "record_label": sound.track_label,
		"record_playing": sound.playing(), "record_position": snappedf(sound.record_position(), 0.1),
	}
	state.merge(_settings())
	return state


func _without_playhead(state: Dictionary) -> Dictionary:
	var stable := state.duplicate(true)
	stable.erase("record_position")
	if stable.has("environment"):
		if stable["environment"].get("time_mode") in ["running", "real"]:
			stable["environment"].erase("minute")
		stable["environment"].erase("saved_at")
	return stable


func _restore(state: Dictionary, apply_offline := true, restore_view := true) -> void:
	if player.seated:
		player.stand()
	layout.photos.restore(state.get("photo_library", {}))
	desktop.restore(state.get("haven_desktop", {}))
	layout.keepsakes.clear_cache()
	layout.keepsakes.library.restore(state.get("personal_collection", {}))
	var poses: Dictionary = state.get("furniture_layout", {}).duplicate(true)
	var locations: Dictionary = state.get("surface_locations",{}).duplicate(true)
	var keepsakes: Dictionary = state.get("keepsakes",{}).duplicate(true)
	if state.get("window_bays",5)==5:
		for collection in [locations,keepsakes]:
			for item in collection.values():
				if item is Dictionary and item.get("host")==HavenKeepsakes.FLOOR and typeof(item.get("x")) in [TYPE_INT,TYPE_FLOAT] and item.x>=5.0:
					item.x += PrototypeRoom.BAY
		for id in poses:
			var pose: Variant = poses[id]
			if pose is Array and pose.size()>=3 and (pose[0] is int or pose[0] is float) and pose[0]>=5.0:
				pose[0] += PrototypeRoom.BAY
		if room.seats.has("CafeSofa"):
			var old: Variant = poses.get("CornerCoffeeBar")
			if old is Array and old.size()==3 and is_equal_approx(float(old[0]),4.55) and is_equal_approx(float(old[1]),-1.0):
				poses["CornerCoffeeBar"] = false
	layout.restore(poses, state.get("surface_decor", {}), state.get("surface_photos", {}), state.get("surface_moves", {}), state.get("furniture_finishes", {}), locations)
	layout.upgrade_reading_wall(state)
	layout.upgrade_arcs(state)
	layout.keepsakes.restore(keepsakes)
	layout.keepsakes.rebuild()
	layout._sync_collection()
	if restore_view:
		_restore_view(state)
	room.set_lamp(state["lamp_on"])
	room.restore_lighting(state)
	climate.restore_state(state.get("environment", {}), apply_offline)
	room.evaluate_light_schedule(climate.minute)
	room.set_window(state.get("window_open", false))
	sound.set_window(room.window_open)
	room.set_curtains(state.get("curtains_closed", false), false)
	sound.set_floor_speakers(state.get("floor_speakers", false) == true)
	sound.restore_record(store.root, state.get("record_file", ""), state.get("record_label", ""), float(state.get("record_position", 0.0)), state.get("record_playing", false))
	room.set_record_playing(sound.playing())
	_apply_settings(state)


func _restore_view(state: Dictionary) -> void:
	var coordinates: Array = state["position"]
	var point := Vector3(float(coordinates[0]), float(coordinates[1]), float(coordinates[2]))
	if state.get("window_bays",5)==5 and point.x>=4.95:
		point.x += PrototypeRoom.BAY
	var standing_space := _safe_position(point) and not layout.occupied(point)
	if standing_space:
		player.position = point + Vector3.UP * 0.012
	player.yaw = wrapf(float(state["yaw"]), -PI, PI)
	player.pitch = clampf(float(state["pitch"]), -1.36, 1.36)
	if standing_space and state.get("seated", false):
		var id: Variant = state.get("seat_id", "Sofa")
		if (id in room.music_room.SEATS or id=="CafeSofa") and room.seats.has(id) and room.seats[id].global_position.distance_to(point) < USE_DISTANCE+0.7:
			player.sit(id,room.seats[id].global_position,player.yaw,player.pitch)
		elif id is String and layout._layout.has(id) and room.seats.has(id):
			# A bed can be used from the foot, far from its headrest marker.
			for region in layout._regions(id,layout._layout[id]):
				var exit_point := Vector2(point.x,point.z)
				if exit_point.distance_to(exit_point.clamp(region.position,region.end)) <= USE_DISTANCE:
					player.position = point
					player.sit(id,room.seats[id].global_position,player.yaw,player.pitch)
					break


func _save_furniture_layout() -> void:
	sound._sync_speakers()
	_save(snapshot())


func _sit_at(id: String) -> void:
	var marker := room.seats[id]
	var facing := marker.global_rotation.y
	if id == "DeskChair":
		var toward := room.desk.global_position - marker.global_position
		if Vector2(toward.x, toward.z).length_squared() > 0.04:
			facing = atan2(-toward.x, -toward.z)
	player.sit(id, marker.global_position, facing, marker.rotation.x)


func _safe_position(point: Vector3) -> bool:
	var main := Rect2(-6.97, PrototypeRoom.FRONT_Z + 0.33, 13.94, PrototypeRoom.DEPTH - 0.66)
	var bedroom := Rect2(7.67, PrototypeRoom.FRONT_Z + 0.33, HavenBedroom.RIGHT - 8.00, HavenBedroom.REAR - PrototypeRoom.FRONT_Z - 0.66)
	var doorway := Rect2(6.97, HavenBedroom.DOOR_NEAR + 0.32, 0.71, HavenBedroom.DOOR_FAR - HavenBedroom.DOOR_NEAR - 0.64)
	var horizontal := Vector2(point.x, point.z)
	if not (main.has_point(horizontal) or bedroom.has_point(horizontal) or doorway.has_point(horizontal) or room.music_room.contains(horizontal)) or point.y < -0.08 or point.y > 0.29:
		return false
	var shape := CapsuleShape3D.new()
	shape.height = 1.66
	shape.radius = 0.265
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform.origin = point + Vector3.UP * 0.855
	query.exclude = [player.get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _sleep_in_bed() -> void:
	if _sleeping or layout.stock_source(player.seat_id, layout._layout) not in ["Bed","ArcBed"]:
		return
	_sleeping = true
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var darkness := ColorRect.new()
	layer.add_child(darkness)
	darkness.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	darkness.color = Color(0, 0, 0, 0)
	var fade := create_tween()
	fade.tween_property(darkness, "color:a", 1.0, 1.1)
	await fade.finished
	if climate.time_mode != "real":
		climate.minute = 420.0
		climate.apply_weather()
		room.evaluate_light_schedule(climate.minute)
	await get_tree().create_timer(0.7).timeout
	var wake := create_tween()
	wake.tween_property(darkness, "color:a", 0.0, 1.2)
	await wake.finished
	layer.queue_free()
	_sleeping = false
	_save(snapshot())


func _room_photo(obstacle: Object) -> String:
	var eye := player.camera.global_position
	var direction := -player.camera.global_basis.z
	var hit := layout.hit_surface(eye, direction, USE_DISTANCE)
	var photo := hit.get("collider") as Area3D
	if photo == null or not photo.has_meta("photo_id"):
		return ""
	if obstacle != null and obstacle != photo.get_parent():
		var ray := PhysicsRayQueryParameters3D.create(eye, hit["position"], 3, [player.get_rid()])
		if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			return ""
	return photo.get_meta("photo_id")


func _room_media() -> String:
	var eye := player.camera.global_position
	var hit := layout.hit_surface(eye, -player.camera.global_basis.z, USE_DISTANCE)
	var item := hit.get("collider") as Area3D
	if item == null or item.get_meta("kind", "") not in ["book", "video", "music"]:
		return ""
	var ray := PhysicsRayQueryParameters3D.create(eye, hit["position"], 1, [player.get_rid()])
	var obstruction := get_world_3d().direct_space_state.intersect_ray(ray)
	if not obstruction.is_empty() and obstruction.get("collider") != item.get_parent():
		return ""
	return item.get_meta("asset", "")


func _set_status(message: String) -> void:
	status_label.text = message
	if menu != null:
		menu.status(message)


func _save(current: Dictionary, refresh_offline_clock := false) -> bool:
	if not store.writable:
		return false
	var previous := _last_committed.duplicate(true)
	if previous.has("environment"):
		previous["environment"]["saved_at"] = current["environment"]["saved_at"]
	if not refresh_offline_clock and current == previous:
		return true
	var result := store.commit(current)
	if result == OK:
		_last_committed = current
		return true
	_set_status("存档写入失败，上一份有效存档已保留。")
	push_warning("Haven snapshot write failed: %s" % error_string(result))
	return false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and store != null:
		_finish()


func _exit_tree() -> void:
	if store != null:
		store.close()


func _finish() -> void:
	if _closing:
		return
	_closing = true
	if _profile_ready:
		_save(snapshot(), climate.offline_mode == "advance")
	store.close()
	get_tree().quit()

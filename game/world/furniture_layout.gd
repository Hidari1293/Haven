class_name FurnitureLayout
extends CanvasLayer

const ITEMS := {
	"ArcMaple":"卧室高枝枫", "EntryMaple":"玄关高枝枫",
	"ArcBed":"云弧大床", "ArcNook":"弧木阅读壁龛", "ArcBench":"弯木床尾凳", "ArcChair":"苔绿扶手椅",
	"ArcTea":"蘑菇灯茶几", "ArcEntry":"流线展柜", "ArcSeat":"玄关镜与换鞋凳", "EntryMat":"玄关毯", "CloudMat":"云纹地毯",
	"ChristmasTree": "圣诞树与礼物", "FloorSpeaker0": "左落地音箱", "FloorSpeaker1": "右落地音箱",
	"DrumKit": "架子鼓", "MarcusMillerStyleBass": "黑白四弦贝斯",
	"DisplayCabinet00": "展示柜 1", "DisplayCabinet01": "展示柜 2", "DisplayCabinet02": "展示柜 3", "DisplayCabinet03": "展示柜 4",
	"Sofa": "云弧 · 奶油贵妃沙发", "CoffeeTable": "原装茶几", "RecordCabinet": "唱片柜", "OriginalBookcase": "原装书架",
	"ComputerDesk": "电脑桌及设备", "DeskChair": "电脑椅", "FloorLamp": "原装落地灯",
	"Bed": "卧室双人床", "BedroomNightstand": "卧室床头柜及灯", "BedroomBench": "卧室长凳", "BedroomRug": "卧室地毯",
	"BedroomDesk": "卧室梳妆台", "BedroomChair": "卧室羊羔绒椅", "BedroomBookcase": "卧室藤编矮柜", "BedroomWardrobe": "卧室衣柜", "BedroomPlant": "卧室绿植",
	"BedroomReadingLamp": "卧室阅读灯",
	"CornerCoffeeBar": "咖啡边柜", "CornerLibrary": "原款 · 阅读区书柜", "CornerChair": "焦糖阅读椅", "CornerLamp": "黄铜阅读灯",
	"LivingRoomRug": "客厅大地毯",
	"ClassicSofa": "原款 · 客厅沙发", "WalnutWall": "胡桃木 L 形书墙",
}
const STORED := ["ArcMaple","EntryMaple","ArcBed","ArcNook","ArcBench","ArcChair","ArcTea","ArcEntry","ArcSeat","EntryMat","CloudMat","ClassicSofa", "WalnutWall"]
const WALL := preload("res://world/walnut_library.gd")
const WALL_PREDECESSORS := ["CornerLibrary", "DisplayCabinet00", "DisplayCabinet01", "DisplayCabinet02", "DisplayCabinet03"]
const FOOTPRINTS := {
	"ArcBed":Vector2(3.12,2.37),
	"ChristmasTree": Vector2(2.10, 2.10), "DrumKit": Vector2(2.02, 1.80), "MarcusMillerStyleBass": Vector2(0.47, 0.34),
	"Bed": Vector2(1.94, 2.40),
}
const FINISHES := {"original": "原始材质", "walnut": "深胡桃", "sage": "灰绿", "sand": "浅砂色"}
const FINISH_COLORS := {"walnut": Color("634839"), "sage": Color("65745c"), "sand": Color("c1a987")}
const EDIT_STEPS := [0.05, 0.01, 0.0]
const MAX_ADDED := 36
const MAX_LIGHTS := 12

var _bodies: Dictionary[String, StaticBody3D] = {}
var _initial: Dictionary = {}
var _curved_parts := {}
var _layout: Dictionary = {}
var _obstacles: Array[Rect2] = []
var _group: Array[String] = []
var _batch: Dictionary = {}
var _copying := false
var _copy_finishes: Dictionary = {}
var _region_mode := false
var _region_start := Vector2.INF
var _region_outline: ColorRect
var _library: FurnitureBrowser
var _past: Array[Dictionary] = []
var _future: Array[Dictionary] = []
var _room: PrototypeRoom
var _player: HavenPlayer
var _camera: Camera3D
var _selection: OptionButton
var _message: Label
var _marker: MeshInstance3D
var _ceiling: StaticBody3D
var _undo: Button
var _redo: Button
var _catalog: OptionButton
var _catalog_preview: Button
var _selection_preview: Button
var _catalog_query := ""
var _add_furniture: Button
var _move_furniture: Button
var _tools_tabs: TabContainer
var _remove: Button
var _view: Button
var _panel: PanelContainer
var _surface: OptionButton
var _surface_action: Button
var photos := PhotoLibrary.new()
var _photo_slots: Dictionary = {}
var _surface_moves: Dictionary = {}
var _finishes: Dictionary = {}
var _finish_menu: OptionButton
var _surface_drag: Area3D
var _surface_grab := Vector2.ZERO
var _photo_row: HBoxContainer
var _photo_choice: OptionButton
var _photo_action: Button
var _photo_picker: FileDialog
var _photo_preview: AcceptDialog
var _photo_picture: TextureRect
var _decor: Dictionary = {}
var _decor_nodes: Array[Node3D] = []
var _pending_id := ""
var _pending_type := ""
var _pending_angle := 0.0
var _next_id := 1
var _light_history: Dictionary = {}
var _save_callback: Callable
var _capture_mouse: bool
var _grid := 0.05
var _dragging := false
var _grab := Vector2.ZERO
var _press := Vector2.ZERO
var keepsakes := HavenKeepsakes.new()
var music_from_collection: Callable
var _collection_choice: OptionButton
var _collection_picker: FileDialog
var _media_dialog: AcceptDialog
var _video: VideoStreamPlayer
var _reading: TextEdit
var _object_controls: HBoxContainer
var _camera_center := Vector3(4.8, 0, PrototypeRoom.CENTER_Z)
var _orbit_yaw := 0.0
var _orbit_pitch := PI * 0.5
var _keepsake_press := Vector2.ZERO
var _keepsake_dragging := false
var _as_relief := false
var _surface_locations: Dictionary = {}
var _legacy_selection: Area3D
var _surface_drop: Dictionary = {}
var _original_props: Dictionary[String, Area3D] = {}


func initialize(room: PrototypeRoom, player: HavenPlayer, style: Theme, save_callback: Callable, capture_mouse: bool) -> void:
	_room = room
	keepsakes.layout = self
	_player = player
	_save_callback = save_callback
	_capture_mouse = capture_mouse
	for id: String in ITEMS:
		var body := room.find_child(id, true, false) as StaticBody3D
		_bodies[id] = body
		if id not in STORED:
			_initial[id] = [body.position.x, body.position.z, body.rotation.y]
		HavenGeometry.refine_furniture(body)
	_apply(_initial.duplicate(true))
	for pair in [["Sofa","Daybed"],["Sofa","Chaise"],["Sofa","Crescent_left"],["Sofa","Crescent_right"],["CoffeeTable","oval_coffee_table"]]:
		var host := _bodies[pair[0]]
		var part := host.find_child(pair[1],true,false) as MeshInstance3D
		if part == null:
			continue
		var points := PackedVector2Array()
		var local := host.global_transform.affine_inverse()*part.global_transform
		for v: Vector3 in part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var p := local*v
			points.append(Vector2(p.x,p.z))
		var outline := Geometry2D.convex_hull(points)
		if outline.size() > 3:
			outline.resize(outline.size()-1)
			if not _curved_parts.has(pair[0]):
				_curved_parts[pair[0]] = []
			_curved_parts[pair[0]].append(outline)
	for node in room.find_children("*", "CollisionShape3D", true, false):
		var shape := node as CollisionShape3D
		var owner_body := shape.get_parent() as StaticBody3D
		if owner_body == null or (owner_body.collision_layer & 1) == 0 or not shape.shape is BoxShape3D:
			continue
		if room.props.is_ancestor_of(shape) or not _furniture_id(shape).is_empty():
			continue
		var size := (shape.shape as BoxShape3D).size
		if shape.global_position.y - size.y * 0.5 > 1.4 or shape.global_position.y + size.y * 0.5 < 0.06:
			continue
		_obstacles.append(_rectangle(Vector2(shape.global_position.x, shape.global_position.z), Vector2(size.x, size.z), shape.global_rotation.y))
	_obstacles.append(_rectangle(Vector2(PrototypeRoom.SPAWN.x, PrototypeRoom.SPAWN.z), Vector2(0.54, 0.54), 0.0))
	var available := _initial.duplicate(true)
	for id in ReadingCorner.FURNITURE:
		available.erase(id)
	_add_corner(available, {})
	_apply(available)
	_ceiling = room.get_node("Ceiling") as StaticBody3D
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = 12.8
	room.add_child(_camera)
	_camera.position = Vector3(4.8, 13, PrototypeRoom.CENTER_Z)
	_camera.look_at(Vector3(4.8, 0, PrototypeRoom.CENTER_Z), Vector3.FORWARD)
	_marker = MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.44, 0.74, 0.96, 0.36)
	_marker.material_override = material
	room.add_child(_marker)
	_build_interface(style)
	_library = FurnitureBrowser.new()
	add_child(_library)
	_library.initialize(self, style)
	_register_original_props()
	_update_decorations()
	_marker.hide()
	hide()


func _build_interface(style: Theme) -> void:
	layer = 8
	_panel = PanelContainer.new()
	var panel := _panel
	add_child(panel)
	panel.theme = style.duplicate() as Theme
	panel.theme.default_font_size = 22
	var panel_fill := StyleBoxFlat.new()
	panel_fill.bg_color = Color(0.086, 0.072, 0.062, 0.96)
	panel_fill.set_corner_radius_all(10)
	panel.add_theme_stylebox_override("panel", panel_fill)
	panel.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	panel.offset_left = -483
	panel.offset_right = -14
	panel.offset_top = 15
	panel.offset_bottom = -15
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var margin := MarginContainer.new()
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	panel.add_child(margin)
	var stack := VBoxContainer.new()
	margin.add_child(stack)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 8)
	scroll.add_child(column)
	var title := Label.new()
	title.text = "布置房间"
	title.add_theme_font_size_override("font_size", 26)
	column.add_child(title)
	_view = _button(column, "切换到第一人称", _toggle_view)
	var camera_help := Label.new()
	camera_help.text = "右键旋转 · 中键平移 · 滚轮缩放"
	column.add_child(camera_help)
	_button(column, "镜头对准所选物件", _focus_selection)
	_button(column, "可视化家具库", func(): _library.open())
	_tools_tabs = TabContainer.new()
	column.add_child(_tools_tabs)
	var furniture_tools := VBoxContainer.new()
	furniture_tools.name = "家具"
	furniture_tools.add_theme_constant_override("separation", 8)
	_tools_tabs.add_child(furniture_tools)
	var filter := LineEdit.new()
	filter.placeholder_text = "搜索新家具或已收起的家具"
	furniture_tools.add_child(filter)
	_catalog = OptionButton.new()
	_catalog.clip_text = true
	_catalog_preview = _preview_row(furniture_tools, _catalog)
	filter.text_changed.connect(_filter_catalog)
	_filter_catalog("")
	_add_furniture = _button(furniture_tools, "选择位置并添加", func():
		if _catalog.selected >= 0:
			begin_add(_catalog.get_item_metadata(_catalog.selected)))
	var selected_heading := Label.new()
	selected_heading.text = "房间内 · 也可直接点选家具"
	furniture_tools.add_child(selected_heading)
	_selection = OptionButton.new()
	_selection.clip_text = true
	_selection_preview = _preview_row(furniture_tools, _selection)
	_sync_selection()
	_selection.item_selected.connect(func(_index: int):
		_group.clear()
		keepsakes.selection = ""
		_legacy_selection = null
		cancel_placement())
	_finish_menu = OptionButton.new()
	furniture_tools.add_child(_finish_menu)
	for label in FINISHES.values():
		_finish_menu.add_item(label)
	_finish_menu.item_selected.connect(func(index: int): set_finish(FINISHES.keys()[index]))
	var actions := HBoxContainer.new()
	furniture_tools.add_child(actions)
	_move_furniture = _button(actions, "重新摆放", _begin_move)
	_remove = _button(actions, "收起家具", remove_selected)
	var grouping := HBoxContainer.new()
	furniture_tools.add_child(grouping)
	_button(grouping, "框选区域", _begin_region)
	_button(grouping, "复制所选", _begin_copy)
	_region_outline = ColorRect.new()
	_region_outline.color = Color(0.29, 0.57, 0.71, 0.2)
	_region_outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_region_outline)
	_region_outline.hide()
	var small_tools := VBoxContainer.new()
	small_tools.name = "小物件与收藏"
	small_tools.add_theme_constant_override("separation", 8)
	_tools_tabs.add_child(small_tools)
	var collection_actions := HBoxContainer.new()
	small_tools.add_child(collection_actions)
	_button(collection_actions, "图片浮雕", _pick_relief)
	_button(collection_actions, "导入收藏", func(): _collection_picker.popup_centered_ratio(0.65))
	_collection_choice = OptionButton.new()
	_collection_choice.clip_text = true
	small_tools.add_child(_collection_choice)
	var collection_placement := HBoxContainer.new()
	small_tools.add_child(collection_placement)
	_button(collection_placement, "摆放收藏", _place_collection)
	_button(collection_placement, "打开收藏", _open_collection)
	_button(collection_placement, "添加陶瓷", func(): keepsakes.begin("ceramic"))
	_object_controls = HBoxContainer.new()
	small_tools.add_child(_object_controls)
	_button(_object_controls, "移动", keepsakes.start_move)
	_button(_object_controls, "缩小", func(): _scale_keepsake(-0.10))
	_button(_object_controls, "放大", func(): _scale_keepsake(0.10))
	_button(_object_controls, "移除", _remove_keepsake)
	var surfaces := HBoxContainer.new()
	small_tools.add_child(surfaces)
	_surface = OptionButton.new()
	surfaces.add_child(_surface)
	_surface.item_selected.connect(func(_slot: int): _refresh_surface())
	_surface_action = _button(surfaces, "摆放陶瓷", _toggle_decoration)
	_photo_row = HBoxContainer.new()
	small_tools.add_child(_photo_row)
	_photo_choice = OptionButton.new()
	_photo_choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_photo_choice.clip_text = true
	_photo_row.add_child(_photo_choice)
	_photo_choice.item_selected.connect(func(_index: int): _refresh_surface())
	_button(_photo_row, "导入照片", func():
		_as_relief = false
		_photo_picker.popup_centered_ratio(0.65))
	var photo_actions := HBoxContainer.new()
	small_tools.add_child(photo_actions)
	_photo_action = _button(photo_actions, "摆放照片", _toggle_photo)
	_button(photo_actions, "查看照片", _view_photo)
	_photo_picker = FileDialog.new()
	_photo_picker.title = "导入照片"
	_photo_picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_photo_picker.access = FileDialog.ACCESS_FILESYSTEM
	_photo_picker.use_native_dialog = true
	_photo_picker.filters = PackedStringArray(["*.png, *.jpg, *.jpeg ; PNG / JPEG"])
	_photo_picker.file_selected.connect(import_photo)
	add_child(_photo_picker)
	_photo_preview = AcceptDialog.new()
	_photo_preview.initial_position = Window.WINDOW_INITIAL_POSITION_CENTER_PRIMARY_SCREEN
	_photo_picture = TextureRect.new()
	_photo_picture.custom_minimum_size = Vector2(520, 365)
	_photo_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_photo_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_photo_preview.add_child(_photo_picture)
	add_child(_photo_preview)
	_build_collection_dialogs()
	_section(column, "定位与微调")
	var grid := OptionButton.new()
	for label in ["吸附 5 cm", "吸附 1 cm", "自由拖动 · 微调 1 cm"]:
		grid.add_item(label)
	grid.item_selected.connect(func(index: int): _grid = EDIT_STEPS[index])
	column.add_child(grid)
	var moves := HBoxContainer.new()
	column.add_child(moves)
	_button(moves, "←", func(): nudge(Vector2(-maxf(_grid, 0.01), 0), 0.0))
	_button(moves, "↑", func(): nudge(Vector2(0, -maxf(_grid, 0.01)), 0.0))
	_button(moves, "↓", func(): nudge(Vector2(0, maxf(_grid, 0.01)), 0.0))
	_button(moves, "→", func(): nudge(Vector2(maxf(_grid, 0.01), 0), 0.0))
	var rotation := HBoxContainer.new()
	column.add_child(rotation)
	_button(rotation, "左转 5°", func(): nudge(Vector2.ZERO, PI / 36.0))
	_button(rotation, "右转 5°", func(): nudge(Vector2.ZERO, -PI / 36.0))
	var history := HBoxContainer.new()
	stack.add_child(history)
	_undo = _button(history, "撤销", undo)
	_redo = _button(history, "重做", redo)
	_message = Label.new()
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.custom_minimum_size = Vector2(280, 48)
	stack.add_child(_message)
	var footer := HBoxContainer.new()
	stack.add_child(footer)
	_button(footer, "保存并返回", close)
	_button(footer, "取消摆放", cancel_placement)
	_panel.hide()


func _preview_row(parent: Control, selector: OptionButton) -> Button:
	var row := HBoxContainer.new()
	parent.add_child(row)
	selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(selector)
	var preview := Button.new()
	preview.text = "看图"
	preview.custom_minimum_size = Vector2(76, 48)
	preview.tooltip_text = "查看这件家具的缩略图和旋转预览"
	preview.pressed.connect(func():
		if selector.selected >= 0:
			_library.open(selector.get_item_metadata(selector.selected)))
	row.add_child(preview)
	return preview


func _button(parent: Control, label: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = label
	button.clip_text = true
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _section(parent: VBoxContainer, label: String) -> void:
	parent.add_child(HSeparator.new())
	var heading := Label.new()
	heading.text = label
	heading.modulate = Color("cdbb9a")
	parent.add_child(heading)


func _build_collection_dialogs() -> void:
	_collection_picker = FileDialog.new()
	_collection_picker.title = "导入个人收藏"
	_collection_picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_collection_picker.access = FileDialog.ACCESS_FILESYSTEM
	_collection_picker.use_native_dialog = true
	_collection_picker.filters = PackedStringArray(["*.txt, *.ogv, *.glb, *.mp3, *.ogg, *.wav ; 支持的收藏文件"])
	_collection_picker.file_selected.connect(import_collection)
	add_child(_collection_picker)
	_media_dialog = AcceptDialog.new()
	_media_dialog.initial_position = Window.WINDOW_INITIAL_POSITION_CENTER_PRIMARY_SCREEN
	var stack := VBoxContainer.new()
	stack.custom_minimum_size = Vector2(640, 400)
	_media_dialog.add_child(stack)
	_reading = TextEdit.new()
	_reading.editable = false
	_reading.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_reading.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(_reading)
	_video = VideoStreamPlayer.new()
	_video.expand = true
	_video.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(_video)
	_button(stack, "播放 / 暂停", _pause_video).name = "VideoPlayback"
	_media_dialog.visibility_changed.connect(func():
		if not _media_dialog.visible:
			_video.stop())
	add_child(_media_dialog)


func _pause_video() -> void:
	if _video.is_playing():
		_video.paused = not _video.paused
	elif _video.stream != null:
		_video.paused = false
		_video.play()


func _pick_relief() -> void:
	_as_relief = true
	_photo_picker.popup_centered_ratio(0.65)


func import_collection(path: String) -> bool:
	var result := keepsakes.library.import_file(path)
	if result.has("error"):
		_message.text = result.error
		return false
	_sync_collection(result.id)
	_message.text = "已存入本地收藏。可摆放，或直接打开书籍、影片和唱片。"
	return true


func _sync_collection(preferred := "") -> void:
	if preferred.is_empty() and _collection_choice.selected >= 0:
		preferred = _collection_choice.get_item_metadata(_collection_choice.selected)
	_collection_choice.clear()
	for id: String in keepsakes.library.entries:
		var item: Dictionary = keepsakes.library.entries[id]
		_collection_choice.add_item(HavenKeepsakes.TYPES[keepsakes.library.kind(id)] + " · " + item.name)
		_collection_choice.set_item_metadata(_collection_choice.item_count - 1, id)
		if id == preferred:
			_collection_choice.select(_collection_choice.item_count - 1)
	var pictures := photos.snapshot()
	for id: String in pictures:
		var key := "relief:" + id
		_collection_choice.add_item("图片浮雕 · " + pictures[id].name)
		_collection_choice.set_item_metadata(_collection_choice.item_count - 1, key)
		if key == preferred:
			_collection_choice.select(_collection_choice.item_count - 1)


func _place_collection() -> void:
	if _collection_choice.selected < 0:
		return
	var key: String = _collection_choice.get_item_metadata(_collection_choice.selected)
	if key.begins_with("relief:"):
		var id := key.trim_prefix("relief:")
		var model := keepsakes._visual("relief", id)
		if model == null:
			_message.text = "图片没有可成形的主体，或源文件已损坏。"
			return
		model.free()
		keepsakes.begin("relief", id)
	else:
		keepsakes.begin(keepsakes.library.kind(key), key)


func _open_collection() -> void:
	if _collection_choice.selected < 0:
		return
	var key: String = _collection_choice.get_item_metadata(_collection_choice.selected)
	if key.begins_with("relief:"):
		view_photo(key.trim_prefix("relief:"))
	elif keepsakes.library.kind(key) == "model":
		_message.text = "选择「摆放收藏」在房间里查看模型。"
	else:
		open_media(key)


func open_media(id: String) -> void:
	var path := keepsakes.library.file_path(id)
	if path.is_empty():
		if visible:
			_message.text = "收藏文件缺失或已损坏。"
		return
	var kind := keepsakes.library.kind(id)
	if kind == "music":
		music_from_collection.call(path, keepsakes.library.entries[id].name)
		return
	var is_video := kind == "video"
	_video.visible = is_video
	_video.get_parent().get_node("VideoPlayback").visible = is_video
	_reading.visible = not is_video
	_media_dialog.title = keepsakes.library.entries[id].name
	if is_video:
		var stream := VideoStreamTheora.new()
		stream.file = path
		_video.stream = stream
		_video.paused = false
	else:
		_reading.text = keepsakes.library.book(id)
		_reading.set_caret_line(0)
	_media_dialog.popup_centered()
	if is_video:
		_video.play()


func _edit_camera(event: InputEvent) -> bool:
	if not _camera.current:
		return false
	if event is InputEventMouseMotion:
		if (event.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0:
			_orbit_yaw = wrapf(_orbit_yaw - event.relative.x * 0.008, -PI, PI)
			_orbit_pitch = clampf(_orbit_pitch + event.relative.y * 0.008, 0.16, PI * 0.5)
		elif (event.button_mask & MOUSE_BUTTON_MASK_MIDDLE) != 0:
			var pan := Vector3(-event.relative.x, 0, -event.relative.y).rotated(Vector3.UP, _orbit_yaw)
			_camera_center += pan * _camera.size / get_viewport().get_visible_rect().size.y
			_camera_center = _camera_center.clamp(Vector3(-13.7, 0, -4.0), Vector3(11, 2, 8))
		else:
			return false
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_camera.size = clampf(_camera.size * (0.87 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.15), 0.52, 19.0)
	elif event is InputEventKey and event.pressed and event.keycode in [KEY_W, KEY_A, KEY_S, KEY_D]:
		var direction: Vector3 = {KEY_W: Vector3.FORWARD, KEY_A: Vector3.LEFT, KEY_S: Vector3.BACK, KEY_D: Vector3.RIGHT}[event.keycode]
		_camera_center += direction.rotated(Vector3.UP, _orbit_yaw) * clampf(_camera.size * 0.045, 0.035, 0.65)
		_camera_center = _camera_center.clamp(Vector3(-13.7, 0, -4.0), Vector3(11, 2, 8))
	else:
		return false
	_update_orbit()
	return true


func _update_orbit() -> void:
	var arm := Vector3(0, sin(_orbit_pitch), cos(_orbit_pitch)).rotated(Vector3.UP, _orbit_yaw)
	_camera.position = _camera_center + arm * maxf(1.05, _camera.size)
	_camera.rotation = Vector3(-_orbit_pitch, _orbit_yaw, 0)


func _focus_selection() -> void:
	var holder: Node3D = keepsakes.nodes.get(keepsakes.selection, _bodies.get(_selected()))
	if holder == null:
		return
	if not _camera.current:
		_toggle_view()
	_camera_center = holder.global_position + Vector3.UP * 0.35
	_camera.size = 1.2 if holder is Area3D else 3.2
	if holder is StaticBody3D and stock_source(_selected(), _layout) == "WalnutWall":
		_camera_center = holder.to_global(Vector3(0,0.9,-0.865))
		_camera.size = 7.1
	_orbit_pitch = 0.94
	_update_orbit()


func _place_keepsake(screen: Vector2) -> bool:
	var target := keepsakes.point_at(screen)
	if not target.is_empty() and keepsakes.place(keepsakes.pending.merged(target, true)):
		return true
	_message.text = "这里放不下。请点桌面、层板或空地。"
	return false


func _preview_keepsake(screen: Vector2) -> void:
	var target := keepsakes.point_at(screen)
	if target.is_empty():
		_marker.hide()
		return
	var item := keepsakes.pending.merged(target, true)
	var center := Vector3(item.x, keepsakes._height(item) + 0.004, item.z)
	if item.host != HavenKeepsakes.FLOOR:
		center = _bodies[item.host].to_global(center)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.20, 0.009, 0.20) * float(item.size)
	_marker.mesh = mesh
	_marker.global_position = center
	_marker.rotation.y = item.angle
	(_marker.material_override as StandardMaterial3D).albedo_color = Color(0.40, 0.88, 0.64, 0.63) if keepsakes.placement_ok(item) else Color(0.98, 0.36, 0.31, 0.63)
	_marker.show()


func _scale_keepsake(delta: float) -> void:
	if keepsakes.items.has(keepsakes.selection):
		var item: Dictionary = keepsakes.items[keepsakes.selection].duplicate()
		item.size = clampf(item.size + delta, 0.40, 2.0)
		keepsakes.place(item)


func _remove_keepsake() -> void:
	if not keepsakes.items.has(keepsakes.selection):
		return
	cancel_placement()
	_past.append(_revision())
	_future.clear()
	keepsakes.items.erase(keepsakes.selection)
	keepsakes.selection = ""
	keepsakes.rebuild()
	_refresh("已移除摆件。")


func open() -> void:
	_past.clear()
	_future.clear()
	_light_history.clear()
	_player.enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_ceiling.hide()
	_room.bedroom.ceiling.hide()
	_room.music_room.ceiling.hide()
	_camera.make_current()
	_view.text = "切换到第一人称"
	_panel.show()
	show()
	_marker.show()
	_refresh()


func close() -> void:
	_library.hide()
	cancel_placement()
	_ceiling.show()
	_room.bedroom.ceiling.show()
	_room.music_room.ceiling.show()
	_marker.hide()
	_panel.hide()
	hide()
	_player.camera.make_current()
	_player.enabled = true
	if _capture_mouse:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_save_callback.call()
	keepsakes.selection = ""
	_legacy_selection = null


func _exit_tree() -> void:
	keepsakes.clear_cache()


func _selected() -> String:
	return _selection.get_item_metadata(_selection.selected) if _selection.selected >= 0 else ""


func _sync_selection(preferred := "") -> void:
	_group.assign(_group.filter(func(id: String): return _layout.has(id)))
	var previous := preferred
	if previous.is_empty() and _selection.selected >= 0:
		previous = _selected()
	_selection.clear()
	_selection_preview.disabled = _layout.is_empty()
	for id in _layout:
		var entry: Array = _layout[id]
		var label := furniture_label(id)
		_selection.add_item(label)
		var index := _selection.item_count - 1
		_selection.set_item_metadata(index, id)
		if id == previous:
			_selection.select(index)


func _filter_catalog(query: String) -> void:
	_catalog_query = query
	var previous: Variant = _catalog.get_item_metadata(_catalog.selected) if _catalog.selected >= 0 else ""
	_catalog.clear()
	var search := query.strip_edges().to_lower()
	for type in FurnitureCatalog.ITEMS:
		var label: String = FurnitureCatalog.ITEMS[type]["label"]
		if search.is_empty() or label.contains(search) or type.contains(search):
			_catalog.add_item(label)
			_catalog.set_item_metadata(_catalog.item_count - 1, type)
	for id: String in ITEMS:
		if not _layout.has(id) and (search.is_empty() or ITEMS[id].contains(search) or id.to_lower().contains(search)):
			_catalog.add_item("已收起 · " + ITEMS[id])
			_catalog.set_item_metadata(_catalog.item_count - 1, id)
	for index in range(_catalog.item_count):
		if _catalog.get_item_metadata(index) == previous:
			_catalog.select(index)
			break
	_catalog.disabled = _catalog.item_count == 0
	_catalog_preview.disabled = _catalog.disabled
	if _add_furniture != null:
		_add_furniture.disabled = _catalog.disabled


func _toggle_view() -> void:
	if _camera.current:
		_ceiling.show()
		_room.bedroom.ceiling.show()
		_room.music_room.ceiling.show()
		_player.camera.make_current()
		_view.text = "切换到自由视角"
		_message.text = "按住鼠标右键转动视角，左键点地面。"
	else:
		_ceiling.hide()
		_room.bedroom.ceiling.hide()
		_room.music_room.ceiling.hide()
		_camera.make_current()
		_view.text = "切换到第一人称"
		_message.text = "右键旋转 · 中键平移 · 滚轮缩放"
	if not _pending_id.is_empty():
		_preview(get_viewport().get_mouse_position())


func begin_add(type: String) -> void:
	if ITEMS.has(type) and not _layout.has(type):
		cancel_placement()
		_pending_id = type
		_pending_angle = _bodies[type].rotation.y
		_preview(get_viewport().get_mouse_position())
		return
	if not FurnitureCatalog.ITEMS.has(type):
		return
	if _added_count(_layout) >= MAX_ADDED or (_is_light(type) and _light_count(_layout) >= MAX_LIGHTS):
		_message.text = "已达当前房间的物件或灯具数量上限。"
		return
	cancel_placement()
	_pending_id = "placed_%d" % _next_id
	_pending_type = type
	_pending_angle = 0.0
	_preview(get_viewport().get_mouse_position())


func _begin_move() -> void:
	if not _group.is_empty():
		_plan_operation(false)
		return
	var id := _selected()
	if id.is_empty():
		return
	cancel_placement()
	_pending_id = id
	_pending_type = ""
	_pending_angle = _layout[_pending_id][2]
	_preview(get_viewport().get_mouse_position())


func cancel_placement() -> void:
	_batch.clear()
	_copying = false
	_copy_finishes.clear()
	_region_mode = false
	_region_start = Vector2.INF
	_region_outline.hide()
	keepsakes.pending.clear()
	_keepsake_dragging = false
	if is_instance_valid(_surface_drag):
		_apply_surface_location(_surface_drag)
		_surface_drag = null
	_surface_drop.clear()
	if _dragging:
		_set_pose(_pending_id, _layout[_pending_id])
		_dragging = false
	_pending_id = ""
	_pending_type = ""
	_refresh()


func remove_selected() -> void:
	var id := _selected()
	if id.is_empty():
		return
	cancel_placement()
	var state := _layout.duplicate(true)
	state.erase(id)
	_commit(state, "")
	_refresh("已收起，可从目录重新摆放。" if ITEMS.has(id) else "已移除，可从目录再次添加。")


func handle_input(event: InputEvent) -> void:
	if _library.visible:
		return
	if _edit_camera(event):
		return
	if _region_mode:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_region_start = event.position
		elif event is InputEventMouseMotion and _region_start != Vector2.INF:
			var rect := Rect2(_region_start, event.position - _region_start).abs()
			_region_outline.position = rect.position
			_region_outline.size = rect.size
			_region_outline.show()
		return
	if not keepsakes.pending.is_empty():
		if event is InputEventMouseMotion:
			_preview_keepsake(event.position)
		elif not _keepsake_dragging and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_place_keepsake(event.position)
		return
	if is_instance_valid(_surface_drag):
		if event is InputEventMouseMotion:
			_preview_surface(event.position)
		return
	if event is InputEventMouseMotion and not _camera.current and (event.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0:
		_player.yaw = wrapf(_player.yaw - event.relative.x * 0.003, -PI, PI)
		_player.pitch = clampf(_player.pitch - event.relative.y * 0.003, -1.36, 1.36)
	if _pending_id.is_empty():
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if event.shift_pressed:
				_group_pick(event.position)
			elif not _start_surface_drag(event.position):
				_start_drag(event.position)
		return
	if event is InputEventMouseMotion:
		if not _dragging or event.position.distance_to(_press) >= 5.0:
			_preview(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var point: Variant = _floor_point(event.position)
		if point is Vector2:
			place_pending(point)


func _input(event: InputEvent) -> void:
	if _region_mode and _region_start != Vector2.INF and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_select_region(Rect2(_region_start, event.position - _region_start).abs())
		return
	if _keepsake_dragging and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_keepsake_dragging = false
		if not _panel.get_global_rect().has_point(event.position) and event.position.distance_to(_keepsake_press) >= 4.0:
			if _place_keepsake(event.position):
				return
		keepsakes.pending.clear()
		_refresh()
		return
	if is_instance_valid(_surface_drag) and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		if _panel.get_global_rect().has_point(event.position):
			cancel_placement()
		else:
			_preview_surface(event.position)
			_commit_surface()
		return
	if not _dragging or not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT or event.pressed:
		return
	var point: Variant = _floor_point(event.position)
	if event.position.distance_to(_press) >= 5.0 and point is Vector2 and not _panel.get_global_rect().has_point(event.position):
		_set_pose(_pending_id, _layout[_pending_id])
		if place_pending(point):
			_dragging = false
			return
	cancel_placement()


func _start_drag(screen: Vector2) -> void:
	keepsakes.selection = ""
	_legacy_selection = null
	_group.clear()
	var id := _pick_furniture(screen)
	if id.is_empty():
		return
	_tools_tabs.current_tab = 0
	_sync_selection(id)
	_refresh()
	var point: Variant = _floor_point(screen)
	if point is Vector2:
		_begin_move()
		_press = screen
		_grab = Vector2(_layout[id][0], _layout[id][1]) - Vector2(point)
		_dragging = true


func _pick_furniture(screen: Vector2) -> String:
	var camera := get_viewport().get_camera_3d()
	var origin := camera.project_ray_origin(screen)
	var ray := PhysicsRayQueryParameters3D.create(origin, origin + camera.project_ray_normal(screen) * 30.0, 3, [_player.get_rid(), _ceiling.get_rid(), _room.bedroom.ceiling.get_rid(), _room.music_room.ceiling.get_rid()])
	var hit := _room.get_world_3d().direct_space_state.intersect_ray(ray)
	return _furniture_id(hit.get("collider") as Node)


func _group_pick(screen: Vector2) -> void:
	var id := _pick_furniture(screen)
	if id.is_empty():
		return
	if _group.is_empty() and _selected() != id and not _selected().is_empty():
		_group.append(_selected())
	if _group.has(id):
		_group.erase(id)
	else:
		_group.append(id)
	_sync_selection(id)
	_refresh("已选 %d 件。可整体移动或复制。" % _group.size())


func _begin_region() -> void:
	cancel_placement()
	_region_mode = true
	_message.text = "在场景中按住左键拖出选择框。"


func _select_region(rect: Rect2) -> void:
	_region_mode = false
	_region_start = Vector2.INF
	_region_outline.hide()
	_group.clear()
	var camera := get_viewport().get_camera_3d()
	for id: String in _layout:
		var center := _bodies[id].global_position + Vector3.UP * (_bodies[id].get_child(0) as CollisionShape3D).position.y
		if not camera.is_position_behind(center) and rect.has_point(camera.unproject_position(center)):
			_group.append(id)
	if not _group.is_empty():
		_sync_selection(_group[0])
	_refresh("已框选 %d 件。可整体移动或复制。" % _group.size())


func _begin_copy() -> void:
	_plan_operation(true)


func _plan_operation(copying: bool) -> void:
	var sources: Array[String] = _group.duplicate()
	if sources.is_empty() and not _selected().is_empty():
		sources.append(_selected())
	if sources.is_empty():
		return
	if copying and _added_count(_layout) + sources.size() > MAX_ADDED:
		_refresh("家具复制数量超过当前房间上限。")
		return
	cancel_placement()
	for index in range(sources.size()):
		var id := sources[index]
		var entry: Array = _layout[id].duplicate()
		var destination := "placed_%d" % (_next_id + index) if copying else id
		if copying and entry.size() == 3:
			entry.append("stock/" + id)
		_batch[destination] = entry
		if copying and _finishes.has(id):
			_copy_finishes[destination] = _finishes[id]
	_pending_id = _batch.keys()[0]
	_pending_angle = _batch[_pending_id][2]
	_copying = copying
	_preview(get_viewport().get_mouse_position())


func _furniture_id(node: Node) -> String:
	while node != null and node != _room:
		var id := String(node.name)
		if _bodies.get(id) == node:
			return id
		node = node.get_parent()
	return ""


func _floor_point(screen: Vector2) -> Variant:
	var camera := get_viewport().get_camera_3d()
	var hit: Variant = Plane(Vector3.UP, 0.0).intersects_ray(camera.project_ray_origin(screen), camera.project_ray_normal(screen))
	return Vector2(hit.x, hit.z) if hit is Vector3 else null


func _candidate_at(point: Vector2) -> Dictionary:
	var state := _layout.duplicate()
	if _dragging:
		point += _grab
	var snapped_point := point.snapped(Vector2.ONE * _grid) if _grid > 0.0 else point
	if not _batch.is_empty():
		var pivot: Array = _batch[_pending_id]
		var turn := _pending_angle - float(pivot[2])
		for id: String in _batch:
			var moved: Array = _batch[id].duplicate()
			var offset := Vector2(moved[0] - pivot[0], moved[1] - pivot[1]).rotated(-turn)
			moved[0] = snapped_point.x + offset.x
			moved[1] = snapped_point.y + offset.y
			moved[2] = wrapf(float(moved[2]) + turn, -PI, PI)
			state[id] = moved
		return state
	var entry: Array = [snapped_point.x, snapped_point.y, _pending_angle]
	if not _pending_type.is_empty():
		entry.append(_pending_type)
	elif _layout.has(_pending_id) and _layout[_pending_id].size() == 4:
		entry.append(_layout[_pending_id][3])
	state[_pending_id] = entry
	return state


func _preview(screen: Vector2) -> void:
	var point: Variant = _floor_point(screen)
	if not point is Vector2:
		_marker.hide()
		_message.text = "将鼠标指向地面。"
		return
	var state := _candidate_at(point)
	var available := _can_commit_candidate(state)
	if _dragging:
		_set_pose(_pending_id, state[_pending_id] if available else _layout[_pending_id])
	var bounds := Rect2(-14.6, PrototypeRoom.FRONT_Z - 1, HavenBedroom.RIGHT + 15.6, PrototypeRoom.DEPTH + 2)
	if bounds.has_point(point):
		var tint := Color(0.4, 0.88, 0.64, 0.63) if available else Color(0.98, 0.36, 0.31, 0.63)
		if _batch.is_empty():
			_show_marker(_pending_id, state[_pending_id], tint)
		else:
			_show_group_bounds(_batch.keys(), state, tint)
	else:
		_marker.hide()
	_message.text = "左键摆放 · 可先旋转" if available else "这里放不下，请换一个位置。"


func place_pending(point: Vector2) -> bool:
	if _pending_id.is_empty():
		return false
	var state := _candidate_at(point)
	if not _can_commit_candidate(state):
		_message.text = "这里放不下，请换一个位置。"
		return false
	var id := _pending_id
	if not _pending_type.is_empty():
		_next_id += 1
	if _copying:
		_next_id += _batch.size()
		_group.assign(_batch.keys())
	_batch.clear()
	_copying = false
	_pending_id = ""
	_pending_type = ""
	var finishes := _copy_finishes.duplicate()
	_copy_finishes.clear()
	_commit(state, id, finishes)
	return true


func _can_commit_candidate(state: Dictionary) -> bool:
	if _batch.is_empty():
		return _can_edit(_pending_id, state)
	if _light_count(state) > MAX_LIGHTS:
		return false
	for id: String in _batch:
		if not _can_edit(id, state):
			return false
	return true


func _show_group_bounds(ids: Array, state: Dictionary, tint: Color) -> void:
	if _marker.get_child_count():
		_marker.get_child(0).hide()
	var combined := _bounds(ids[0], state[ids[0]])
	for id: String in ids:
		combined = combined.merge(_bounds(id, state[id]))
	var mesh := BoxMesh.new()
	mesh.size = Vector3(combined.size.x, 0.014, combined.size.y)
	_marker.mesh = mesh
	_marker.position = Vector3(combined.get_center().x, 0.022, combined.get_center().y)
	_marker.rotation.y = 0.0
	(_marker.material_override as StandardMaterial3D).albedo_color = tint
	_marker.show()


func _commit(state: Dictionary, id: String, copied_finishes := {}) -> void:
	_past.append(_revision())
	_future.clear()
	_apply(state)
	_decor = _valid_decor(_decor)
	_photo_slots = _valid_photos(_photo_slots)
	_surface_moves = _valid_surface_moves(_surface_moves)
	_surface_locations = _valid_surface_locations(_surface_locations)
	keepsakes.restore(keepsakes.items.duplicate(true))
	_finishes = _valid_finishes(_finishes.merged(copied_finishes))
	_apply_finishes()
	_update_decorations()
	_sync_selection(id)
	_refresh()


func _show_marker(id: String, entry: Array, tint: Color) -> void:
	var bounds := _footprint(id, entry)
	var mesh := _marker.mesh as BoxMesh
	if mesh == null:
		mesh = BoxMesh.new()
		_marker.mesh = mesh
	mesh.size = Vector3(bounds.x, 0.014, bounds.y)
	(_marker.material_override as StandardMaterial3D).albedo_color = tint
	var center := _regions(id, entry)[0].get_center()
	if _marker.get_child_count() == 0:
		var wing := MeshInstance3D.new()
		wing.mesh = BoxMesh.new()
		wing.material_override = _marker.material_override
		_marker.add_child(wing)
	var extra := _marker.get_child(0) as MeshInstance3D
	var wall := _is_wall(id, entry)
	extra.visible = wall or _is_cloud(id,entry)
	if extra.visible:
		var runs := WALL.RUNS if wall else PrototypeRoom.CLOUD_RUNS
		var run: Rect2 = runs[1]
		(extra.mesh as BoxMesh).size = Vector3(run.size.x,0.014,run.size.y)
		var relative: Vector2 = run.get_center()-runs[0].get_center()
		extra.position = Vector3(relative.x,0,relative.y)
	_marker.position = Vector3(center.x, 0.021, center.y)
	_marker.rotation.y = entry[2]
	_marker.show()


func _light_count(state: Dictionary) -> int:
	var count := 0
	for entry: Array in state.values():
		if entry.size() == 4 and _is_light(entry[3]):
			count += 1
	return count


func _is_light(type: String) -> bool:
	# Preserve the saved lamp budget for existing layouts. Integrated shelf
	# lighting travels with its cabinet and wasn't a standalone lamp in dev.3.
	if type.begins_with("stock/DisplayCabinet") or type in ["stock/CornerLibrary", "stock/CornerCoffeeBar", "stock/WalnutWall"]:
		return false
	return FurnitureCatalog.ITEMS.get(type, {}).get("light", false) or not _stock_fixture(type.trim_prefix("stock/")).is_empty()


func _stock_fixture(stock: String) -> String:
	if not ITEMS.has(stock):
		return ""
	var body := _bodies[stock]
	for key: String in _room._fixtures:
		var fixture: Node3D = _room._fixtures[key]["target"]
		if fixture == body or body.is_ancestor_of(fixture):
			return key
	return ""


func _valid_type(type: String) -> bool:
	return FurnitureCatalog.ITEMS.has(type) or (type.begins_with("stock/") and ITEMS.has(type.trim_prefix("stock/")))


func stock_source(id: String, state: Dictionary) -> String:
	if ITEMS.has(id):
		return id
	var entry: Array = state.get(id, [])
	var type: String = entry[3] if entry.size() == 4 else ""
	return type.trim_prefix("stock/") if type.begins_with("stock/") else ""


func furniture_label(id: String) -> String:
	if ITEMS.has(id):
		return ITEMS[id]
	var entry: Array = _layout[id]
	var stock := stock_source(id, _layout)
	var name: String = ITEMS[stock] if ITEMS.has(stock) else FurnitureCatalog.ITEMS[entry[3]]["label"]
	return name + " " + id.trim_prefix("placed_")


func is_rug(id: String, state: Dictionary) -> bool:
	return stock_source(id, state) in ["CloudMat","EntryMat","BedroomRug", "LivingRoomRug"]


func on_rug(point: Vector3) -> bool:
	for id: String in _layout:
		var stock := stock_source(id, _layout)
		if stock == "DrumKit":
			var kit := _bodies[id].to_local(point)
			if absf(kit.x)<1.39 and absf(kit.z)<1.17:
				return true
		if stock not in ["CloudMat","EntryMat","BedroomRug", "LivingRoomRug", "CornerChair"]:
			continue
		var local := _bodies[id].to_local(point)
		if stock == "LivingRoomRug" and absf(local.x) < 3.06 and absf(local.z) < 2.06:
			return true
		if stock == "CornerChair" and Vector2(local.x / 0.656, (local.z + 0.095) / 0.79).length_squared() <= 1.0:
			return true
		if stock in ["CloudMat","EntryMat"]:
			var half_size := Vector2(1.685,1.79) if stock == "CloudMat" else Vector2(1.185,0.67)
			if (Vector2(local.x,local.z)/half_size).length() < 0.94:
				return true
		if stock == "BedroomRug":
			var p := Vector2(local.x / 1.38, local.z / 1.50)
			var angle := p.angle()
			if p.length() < 0.885 + 0.054 * sin(angle * 3.0 + 0.6) + 0.029 * cos(angle * 5.0 - 0.8):
				return true
	return false


func _can_edit(id: String, state: Dictionary) -> bool:
	var player_point := Vector2(_player.position.x, _player.position.z)
	var passage := Rect2(4.34, HavenBedroom.DOOR_NEAR + 0.12, 1.56, HavenBedroom.DOOR_FAR - HavenBedroom.DOOR_NEAR - 0.24)
	if not _can_place(id,state):
		return false
	if not is_rug(id,state):
		for bounds in _regions(id,state[id]):
			if bounds.grow(0.26).has_point(player_point) or bounds.intersects(passage):
				return false
	return true


func _refresh(status := "点家具选中，按住左键拖动。") -> void:
	var id := _selected()
	if id.is_empty():
		_marker.hide()
	elif _group.size() > 1:
		_show_group_bounds(_group, _layout, Color(0.44, 0.74, 0.96, 0.33))
	else:
		_show_marker(id, _layout[id], Color(0.44, 0.74, 0.96, 0.46))
	_message.text = status
	_undo.disabled = _past.is_empty()
	_redo.disabled = _future.is_empty()
	_remove.disabled = id.is_empty()
	_move_furniture.disabled = id.is_empty()
	_remove.text = "收起家具" if ITEMS.has(id) else "移除家具"
	_filter_catalog(_catalog_query)
	_finish_menu.visible = not _finish_meshes(id).is_empty()
	_finish_menu.select(FINISHES.keys().find(_finishes.get(id, "original")))
	_refresh_surface()
	if _object_controls != null:
		_object_controls.visible = keepsakes.items.has(keepsakes.selection)
		if _object_controls.visible:
			_marker.hide()


func nudge(delta: Vector2, angle: float) -> bool:
	if not keepsakes.pending.is_empty():
		keepsakes.pending.angle += angle
		_preview_keepsake(get_viewport().get_mouse_position())
		return false
	if keepsakes.items.has(keepsakes.selection):
		var item: Dictionary = keepsakes.items[keepsakes.selection].duplicate()
		item.x += delta.x
		item.z += delta.y
		item.angle = wrapf(item.angle + angle, -PI, PI)
		return keepsakes.place(item)
	if is_instance_valid(_legacy_selection):
		var location := _surface_location(_legacy_selection)
		location.x += delta.x
		location.z += delta.y
		location.angle = wrapf(location.angle + angle, -PI, PI)
		return _save_surface_location(_legacy_selection, location)
	if not _pending_id.is_empty():
		_pending_angle = wrapf(_pending_angle + angle, -PI, PI)
		_preview(get_viewport().get_mouse_position())
		return false
	if _group.size() > 1:
		_plan_operation(false)
		var origin: Array = _batch[_pending_id]
		_pending_angle = wrapf(_pending_angle + angle, -PI, PI)
		if place_pending(Vector2(origin[0], origin[1]) + delta):
			return true
		cancel_placement()
		_refresh("已阻止整组重叠或越界。")
		return false
	var id := _selected()
	if id.is_empty():
		return false
	var old: Array = _layout[id]
	var candidate := _layout.duplicate(true)
	candidate[id][0] += delta.x
	candidate[id][1] += delta.y
	candidate[id][2] = wrapf(old[2] + angle, -PI, PI)
	if not _can_edit(id, candidate):
		_refresh("这里放不下。请给家具、墙或站立位置留出空间。")
		return false
	_commit(candidate, id)
	return true


func undo() -> void:
	cancel_placement()
	if not _past.is_empty():
		_future.append(_revision())
		_restore_revision(_past.pop_back())
		_refresh()


func redo() -> void:
	cancel_placement()
	if not _future.is_empty():
		_past.append(_revision())
		_restore_revision(_future.pop_back())
		_refresh()


func arrange_reading_corner() -> void:
	# Apply only to a new home. Older layouts store deltas relative to _initial.
	var arrangement := _layout.duplicate(true)
	var changes := {
		"ChristmasTree": [3.69, 3.53, 0.0],
		"CornerChair": [2.92, 5.57, 0.95],
		"CornerLamp": [2.04, 6.09, 0.0],
		"CornerCoffeeBar": [-6.93, -0.56, -PI/2],
		"OriginalBookcase": [-6.91, 1.29, 0.0],
		"WalnutWall": [1.585, 6.70, 0.0],
	}
	for id in WALL_PREDECESSORS:
		arrangement.erase(id)
	if _room.seats.has("CafeSofa"):
		arrangement.erase("CornerCoffeeBar")
		changes.erase("CornerCoffeeBar")
	arrangement.merge(changes, true)
	for id: String in changes:
		if not _can_place(id, arrangement):
			push_warning("The reading arrangement conflicts with %s. Keeping the original positions." % id)
			return
	_apply(arrangement)


func upgrade_arcs(profile: Dictionary, fresh := false) -> void:
	if profile.get("furniture_revision",0) >= 2:
		return
	var old := {"Bed":[9.2,-1.9,PI/2],"BedroomBench":[7.45,-1.5,-PI/2],"BedroomNightstand":[9.9,-0.4,0.0],"BedroomRug":[8.85,-1.45,-PI/2]}
	for pose in old.values():
		pose[0] += PrototypeRoom.BAY
	if not fresh:
		old.merge({"DisplayCabinet01":[-4.9,6.65,0.0],"DisplayCabinet02":[-6.7,6.65,0.0],
			"placed_1":[-6.8,5.4,0.0,"tripod_lamp"],"placed_4":[-5.8,6.65,0.0,"stock/DisplayCabinet00"]})
		if _layout.get("BedroomPlant") != _initial["BedroomPlant"]:
			return
		for id in old:
			var pose: Array = _layout.get(id,[])
			if pose.size() != old[id].size() or (pose.size()==4 and pose[3]!=old[id][3]):
				return
			for i in 3:
				if absf(pose[i]-old[id][i])>0.001:
					return
			if _decor.has(id) or _photo_slots.has(id) or _surface_moves.has(id) or (_finishes.has(id) and not (id=="placed_4" and _finishes[id]=="sand")):
				return
		for collection in ["surface_locations","keepsakes"]:
			for item in profile.get(collection,{}).values():
				if item is Dictionary and item.get("host") in old:
					return
	var candidate := _layout.duplicate(true)
	candidate.erase("BedroomPlant")
	for id in old:
		candidate.erase(id)
	var changes := {
		"ArcBed":[9.19,-1.21,-PI/2],"ArcNook":[10.20,1.545,-PI/2],"ArcBench":[7.65,-1.21,-PI/2],
		"ArcChair":[9.432,1.46,1.37],"ArcTea":[8.61,1.02,0.0],"ArcMaple":[9.66,2.421,0.0],
		"CloudMat":[8.52,-1.155,-PI/2],"ArcEntry":[-5.44,6.64,-PI],"ArcSeat":[-6.91,5.526,PI/2],
		"EntryMat":[-2.99,5.96,0.0],"EntryMaple":[-1.94,6.53,0.0]}
	for id in changes:
		if changes[id][0] > 5:
			changes[id][0] += PrototypeRoom.BAY
	candidate.merge(changes,true)
	for id in changes:
		if not _can_place(id,candidate,true):
			push_warning("Keeping original layout due to conflict at "+id)
			return
	_apply(candidate)
	_finishes = _valid_finishes(_finishes)
	_update_decorations()


func upgrade_reading_wall(profile: Dictionary) -> void:
	# Only replace the complete, unmodified rear run and its perpendicular
	# return. Standalone copies elsewhere (including display cases) stay put.
	if profile.has("furniture_revision") or _layout.has("WalnutWall"):
		return
	for id in WALL_PREDECESSORS:
		if not _layout.has(id) or (id != "CornerLibrary" and _layout[id] != _initial[id]):
			return
	var main: Array = _layout["CornerLibrary"]
	if Vector2(main[0], main[1]).distance_to(Vector2(3.45,6.70)) > 0.09 or absf(main[2]) > 0.01:
		return
	var replaced := WALL_PREDECESSORS.duplicate()
	for id in _layout:
		var pose: Array = _layout[id]
		if pose.size() == 4 and pose[3] == "stock/CornerLibrary" and Vector2(pose[0],pose[1]).distance_to(Vector2(4.55,5.65)) < 0.10 and absf(pose[2]-PI/2) < 0.01:
			replaced.append(id)
			break
	if replaced.size() != WALL_PREDECESSORS.size()+1:
		return
	for id in replaced:
		if _decor.has(id) or _photo_slots.has(id) or _surface_moves.has(id) or _finishes.has(id):
			return
	for collection in ["surface_locations","keepsakes"]:
		for item in profile.get(collection,{}).values():
			if item is Dictionary and item.get("host") in replaced:
				return
	var upgraded := _layout.duplicate(true)
	for id in replaced:
		upgraded.erase(id)
	upgraded["WalnutWall"] = [1.585,6.70,0.0]
	if _can_place("WalnutWall",upgraded):
		_apply(upgraded)
		_update_decorations()


func snapshot() -> Dictionary:
	var state := {}
	for id: String in ITEMS:
		if not _layout.has(id) and id not in STORED:
			state[id] = false
	for id in _layout:
		if _layout[id] != _initial.get(id):
			state[id] = _layout[id].duplicate()
	return state


func restore(state: Dictionary, decorations: Dictionary = {}, photo_slots: Dictionary = {}, surface_moves: Dictionary = {}, finishes: Dictionary = {}, surface_locations: Dictionary = {}) -> void:
	var candidate := _initial.duplicate(true)
	for id in STORED:
		var pose: Variant = state.get(id)
		if pose is Array and pose.size() == 3 and pose.all(func(v): return (v is int or v is float) and is_finite(v)):
			candidate[id] = pose.duplicate()
	for id in ReadingCorner.FURNITURE:
		candidate.erase(id)
	for id: String in ITEMS:
		if state.get(id) is bool and not state[id]:
			candidate.erase(id)
	_next_id = 1
	_light_history.clear()
	for id in candidate:
		var values: Variant = state.get(id)
		if values is Array and values.size() == 3 and values.all(func(v: Variant): return (v is float or v is int) and is_finite(float(v))):
			candidate[id] = [float(values[0]), float(values[1]), wrapf(float(values[2]), -PI, PI)]
	for id in candidate:
		if candidate[id] != _initial.get(id) and not _can_place(id, candidate, true):
			candidate = _initial.duplicate(true)
			for item_id: String in ITEMS:
				if ReadingCorner.FURNITURE.has(item_id) or (state.get(item_id) is bool and not state[item_id]):
					candidate.erase(item_id)
			break
	for id in state:
		if not id is String or not id.begins_with("placed_") or _added_count(candidate) >= MAX_ADDED:
			continue
		var suffix: String = id.trim_prefix("placed_")
		if not suffix.is_valid_int() or int(suffix) < 1 or int(suffix) > 100000000 or str(int(suffix)) != suffix:
			continue
		_next_id = maxi(_next_id, int(suffix) + 1)
		var entry: Variant = state[id]
		if not entry is Array or entry.size() != 4 or not entry[3] is String or not _valid_type(entry[3]):
			continue
		if not entry.slice(0, 3).all(func(value: Variant): return (value is float or value is int) and is_finite(float(value))):
			continue
		if _is_light(entry[3]) and _light_count(candidate) >= MAX_LIGHTS:
			continue
		candidate[id] = [float(entry[0]), float(entry[1]), wrapf(float(entry[2]), -PI, PI), entry[3]]
		if not _can_place(id, candidate, true):
			candidate.erase(id)
	_add_corner(candidate, state)
	_past.clear()
	_future.clear()
	_apply(candidate, false)
	_decor = _valid_decor(decorations)
	_photo_slots = _valid_photos(photo_slots)
	_surface_moves = _valid_surface_moves(surface_moves)
	_surface_locations = _valid_surface_locations(surface_locations)
	_finishes = _valid_finishes(finishes)
	_apply_finishes()
	_sync_photos()
	_update_decorations()


func _add_corner(candidate: Dictionary, saved: Dictionary) -> void:
	for id in ReadingCorner.FURNITURE:
		var point: Variant = saved.get(id, _initial[id])
		if point is bool and not point:
			continue
		if not point is Array or point.size() != 3 or not point.all(func(v: Variant): return (v is float or v is int) and is_finite(float(v))):
			point = _initial[id]
		candidate[id] = [float(point[0]), float(point[1]), wrapf(float(point[2]), -PI, PI)]
		if not _can_place(id, candidate, true):
			candidate.erase(id)


func _added_count(state: Dictionary) -> int:
	var count := 0
	for id: String in state:
		if id.begins_with("placed_"):
			count += 1
	return count


func decorations() -> Dictionary:
	return _decor.duplicate(true)


func photo_slots() -> Dictionary:
	return _photo_slots.duplicate(true)


func surface_moves() -> Dictionary:
	return _surface_moves.duplicate(true)


func surface_locations() -> Dictionary:
	return _surface_locations.duplicate(true)


func finishes() -> Dictionary:
	return _finishes.duplicate()


func set_finish(finish: String) -> void:
	var id := _selected()
	if not FINISHES.has(finish) or _finish_meshes(id).is_empty() or finish == _finishes.get(id, "original"):
		return
	cancel_placement()
	_past.append(_revision())
	_future.clear()
	if finish == "original":
		_finishes.erase(id)
	else:
		_finishes[id] = finish
	_apply_finishes()
	_refresh("材质已更新。")


func _finish_meshes(id: String) -> Array[Node]:
	if not _bodies.has(id):
		return []
	return _bodies[id].find_children("*", "MeshInstance3D", true, false).filter(func(node: Node): return node.has_meta("finish_base"))


func _valid_finishes(state: Dictionary) -> Dictionary:
	var result := {}
	for id in state:
		if _bodies.has(id) and state[id] is String and FINISH_COLORS.has(state[id]) and not _finish_meshes(id).is_empty():
			result[id] = state[id]
	return result


func _apply_finishes() -> void:
	for id in _bodies:
		var finish: String = _finishes.get(id, "original")
		for mesh: MeshInstance3D in _finish_meshes(id):
			var original := mesh.get_meta("finish_base") as Material
			if finish == "original":
				mesh.material_override = original
				continue
			var material := original.duplicate() as Material
			if material is ShaderMaterial:
				var color_key := "cloth" if material.shader == preload("res://assets/materials/bedding.gdshader") else "color"
				material.set_shader_parameter(color_key, FINISH_COLORS[finish])
			elif material is StandardMaterial3D:
				material.albedo_color = FINISH_COLORS[finish]
			mesh.material_override = material


func _revision() -> Dictionary:
	return {"layout": _layout, "decor": _decor.duplicate(true), "photos": _photo_slots.duplicate(true), "surface_moves": _surface_moves.duplicate(true), "surface_locations": _surface_locations.duplicate(true), "finishes": _finishes.duplicate(), "keepsakes": keepsakes.items.duplicate(true)}


func _restore_revision(revision: Dictionary) -> void:
	_apply(revision["layout"])
	_decor = revision["decor"]
	_photo_slots = revision["photos"]
	_surface_moves = revision["surface_moves"]
	_surface_locations = revision["surface_locations"]
	_finishes = revision["finishes"]
	keepsakes.restore(revision["keepsakes"])
	_apply_finishes()
	_update_decorations()


func _surface_slots(id: String) -> Array[Vector3]:
	if not _layout.has(id) and not ITEMS.has(id):
		return []
	if id.begins_with("DisplayCabinet"):
		return [Vector3(0, 0.584, 0), Vector3(0, 1.084, 0), Vector3(0, 1.484, 0)]
	if id == "CoffeeTable":
		return [Vector3(0.10, 0.4565, 0.17), Vector3(0.08, 0.4565, -0.15)]
	if id == "RecordCabinet":
		return [Vector3(0.36, 0.835, 0.14)]
	if id == "ComputerDesk":
		return [Vector3(-0.40, 0.7775, 0.17)]
	if id == "BedroomDesk":
		return [Vector3(0.36, 0.77, 0.02)]
	if id == "BedroomNightstand":
		return [Vector3(0, 0.28, 0)]
	if id == "BedroomBookcase":
		return [Vector3(0, 0.141, 0.02), Vector3(0, 0.97, 0), Vector3(0, 0.45, 0.02)]
	if id == "CornerCoffeeBar":
		return [Vector3(0.24, 0.870, -0.11)]
	if id == "WalnutWall":
		var slots: Array[Vector3] = []
		slots.assign(WALL.SLOTS)
		return slots
	if id == "CornerLibrary":
		return [Vector3(0.57, 0.59, 0), Vector3(0.57, 1.09, 0), Vector3(0.57, 1.56, 0)]
	if _layout.has(id) and _layout[id].size() == 4:
		var stock := stock_source(id, _layout)
		if not stock.is_empty():
			return _surface_slots(stock)
		var slots: Array[Vector3] = []
		slots.assign(FurnitureCatalog.ITEMS[_layout[id][3]].get("surfaces", []))
		if not slots.is_empty():
			return slots
		match _layout[id][3]:
			"table": return [Vector3(0, 0.5905, 0)]
			"sideboard": return [Vector3(0, 0.7445, 0)]
			"shelf": return [Vector3(0, 0.5535, 0), Vector3(0, 0.9605, 0), Vector3(0, 1.3675, 0)]
	return []


func _refresh_surface() -> void:
	var id := _selected()
	var slots := _surface_slots(id)
	var selected := _surface.selected
	if _surface.get_meta("furniture", "") != id or _surface.item_count != slots.size():
		_surface.set_meta("furniture", id)
		_surface.clear()
		for index in range(slots.size()):
			var label := "桌面 %d" % (index + 1) if id in ["CoffeeTable", "ComputerDesk", "RecordCabinet"] or slots.size() == 1 else "层板 %d" % (index + 1)
			_surface.add_item(label)
		_surface.select(0 if not slots.is_empty() else -1)
		selected = _surface.selected
	_surface.get_parent().visible = not slots.is_empty()
	_surface_action.text = "取下陶瓷" if _decor.get(id, []).has(selected) else "摆放陶瓷"
	_photo_row.visible = not slots.is_empty()
	_photo_action.get_parent().visible = not slots.is_empty()
	var photo := _selected_photo()
	_photo_action.disabled = photo.is_empty()
	_photo_action.text = "取下照片" if not photo.is_empty() and _photo_slots.get(id, {}).get(str(selected)) == photo else "摆放照片"


func _toggle_decoration() -> void:
	var id := _selected()
	var slot := _surface.selected
	if slot < 0 or slot >= _surface_slots(id).size():
		return
	cancel_placement()
	_past.append(_revision())
	_future.clear()
	var occupied_slots: Array = _decor.get(id, [])
	if occupied_slots.has(slot):
		occupied_slots.erase(slot)
	else:
		occupied_slots.append(slot)
		_remove_photo(id, str(slot))
	if occupied_slots.is_empty():
		_decor.erase(id)
	else:
		_decor[id] = occupied_slots
	_update_decorations()
	_refresh()


func _valid_decor(state: Dictionary) -> Dictionary:
	var valid := {}
	for id in state:
		if not id is String or not state[id] is Array:
			continue
		var slots := _surface_slots(id)
		for index in range(slots.size()):
			if state[id].has(index) or state[id].has(float(index)):
				if not valid.has(id):
					valid[id] = []
				valid[id].append(index)
	return valid


func _update_decorations() -> void:
	for item in _decor_nodes:
		if is_instance_valid(item):
			item.free()
	_decor_nodes.clear()
	var glaze := HavenGeometry.surface(Color("73a294"), 0.29)
	for id in _decor:
		for index: int in _decor[id]:
			var mesh := SphereMesh.new()
			mesh.radius = 0.062
			mesh.height = 0.117
			var model := MeshInstance3D.new()
			model.mesh = mesh
			model.material_override = glaze
			var holder := _surface_handle(id, index, Vector3(0.15, 0.15, 0.15))
			var base := HavenGeometry.mount(holder, "Ceramic keepsake", Vector3.UP * 0.055, model, Vector3.ZERO)
			var lip := TorusMesh.new()
			lip.inner_radius = 0.019
			lip.outer_radius = 0.032
			var rim := MeshInstance3D.new()
			rim.mesh = lip
			rim.material_override = glaze
			HavenGeometry.mount(base, "Glazed rim", Vector3.UP * 0.051, rim, Vector3.ZERO)
			_decor_nodes.append(holder)
	for id: String in _photo_slots:
		for slot: String in _photo_slots[id]:
			_decor_nodes.append(_photo_frame(id, int(slot), _photo_slots[id][slot]))
	for id: String in ["CoffeeTable", "RecordCabinet", "DisplayCabinet03"]:
		var index := 1 if id == "CoffeeTable" else 0
		if not _decor.get(id, []).has(index) and not _photo_slots.get(id, {}).has(str(index)):
			_decor_nodes.append(_room_detail(id, index))
	for holder: Area3D in _decor_nodes:
		_apply_surface_location(holder)
	for holder in _original_props.values():
		_apply_surface_location(holder)
	keepsakes.rebuild()


func import_photo(path: String) -> bool:
	var relief := _as_relief
	_as_relief = false
	var result := photos.import_photo(path)
	if result.has("error"):
		_message.text = result["error"]
		return false
	_sync_photos(result["id"])
	_sync_collection("relief:" + result["id"])
	if relief:
		var model := keepsakes._visual("relief", result["id"])
		if model == null:
			_message.text = "图片里没有可成形的主体。"
			return false
		model.free()
		keepsakes.begin("relief", result["id"])
		return true
	_refresh_surface()
	_message.text = "照片已导入。选择层板或桌面，再点摆放照片。"
	return true


func _selected_photo() -> String:
	return _photo_choice.get_item_metadata(_photo_choice.selected) if _photo_choice.selected >= 0 else ""


func _sync_photos(preferred := "") -> void:
	var selected := _selected_photo() if preferred.is_empty() else preferred
	_photo_choice.clear()
	var entries := photos.snapshot()
	for id: String in entries:
		_photo_choice.add_item(entries[id]["name"])
		var index := _photo_choice.item_count - 1
		_photo_choice.set_item_metadata(index, id)
		if id == selected:
			_photo_choice.select(index)


func _toggle_photo() -> void:
	var photo := _selected_photo()
	var id := _selected()
	var index := _surface.selected
	if photo.is_empty() or index < 0 or index >= _surface_slots(id).size():
		return
	cancel_placement()
	_past.append(_revision())
	_future.clear()
	var slot := str(index)
	if _photo_slots.get(id, {}).get(slot) == photo:
		_remove_photo(id, slot)
	else:
		if not _photo_slots.has(id):
			_photo_slots[id] = {}
		_photo_slots[id][slot] = photo
		if _decor.has(id):
			_decor[id].erase(index)
			if _decor[id].is_empty():
				_decor.erase(id)
	_update_decorations()
	_refresh()


func _remove_photo(id: String, slot: String) -> void:
	if _photo_slots.has(id):
		_photo_slots[id].erase(slot)
		if _photo_slots[id].is_empty():
			_photo_slots.erase(id)


func _valid_photos(state: Dictionary) -> Dictionary:
	var valid := {}
	for id in state:
		if typeof(id) != TYPE_STRING or not state[id] is Dictionary:
			continue
		for index in range(_surface_slots(id).size()):
			var slot := str(index)
			var photo: Variant = state[id].get(slot)
			if photo is String and photos.contains(photo) and not _decor.get(id, []).has(index):
				if not valid.has(id):
					valid[id] = {}
				valid[id][slot] = photo
	return valid


func _view_photo() -> void:
	view_photo(_selected_photo())


func view_photo(id: String) -> void:
	var picture := photos.texture(id)
	if picture == null:
		_message.text = "请先导入照片，或检查本地照片文件。"
		return
	_photo_preview.title = photos.snapshot()[id]["name"]
	_photo_picture.texture = picture
	_photo_preview.popup_centered()


func _photo_frame(id: String, index: int, photo: String) -> Node3D:
	var picture := photos.texture(photo)
	var image_size := Vector2(0.21, 0.15)
	if picture != null:
		var proportion := Vector2(picture.get_size())
		image_size = proportion * minf(0.21 / proportion.x, 0.18 / proportion.y)
	var size := image_size + Vector2.ONE * 0.033
	var frame := _surface_handle(id, index, Vector3(size.x + 0.02, size.y + 0.04, 0.10))
	frame.name = "PhotoFrame"
	frame.set_meta("photo_id", photo)
	frame.rotation.y = 0.0 if id in ["CoffeeTable", "ComputerDesk"] else PI
	frame.set_meta("base_rotation", frame.rotation.y)
	var height := size.y * 0.5 + 0.012
	var wood := HavenGeometry.surface(Color("68442e"), 0.56)
	HavenGeometry.box(frame, "Walnut frame", Vector3(0, height, 0), Vector3(size.x, size.y, 0.024), wood)
	HavenGeometry.box(frame, "Frame stand", Vector3(0, 0.014, -0.024), Vector3(0.085, 0.026, 0.082), wood)
	HavenGeometry.box(frame, "Linen mat", Vector3(0, height, 0.014), Vector3(size.x - 0.012, size.y - 0.012, 0.004), HavenGeometry.surface(Color("ede0c6")))
	var quad := QuadMesh.new()
	quad.size = image_size
	var material := HavenGeometry.surface(Color.WHITE if picture != null else Color("776b5b"), 0.88)
	material.albedo_texture = picture
	if picture != null:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var panel := MeshInstance3D.new()
	panel.mesh = quad
	panel.material_override = material
	HavenGeometry.mount(frame, "Photograph", Vector3(0, height, 0.018), panel, Vector3.ZERO)
	return frame


func hit_surface(origin: Vector3, direction: Vector3, reach: float) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(origin, origin + direction * reach, 4)
	ray.collide_with_areas = true
	ray.collide_with_bodies = false
	return _room.get_world_3d().direct_space_state.intersect_ray(ray)


func _start_surface_drag(screen: Vector2) -> bool:
	var camera := get_viewport().get_camera_3d()
	var hit := hit_surface(camera.project_ray_origin(screen), camera.project_ray_normal(screen), 25.0)
	var item := hit.get("collider") as Area3D
	if item == null:
		return false
	_tools_tabs.current_tab = 1
	if item.has_meta("keepsake"):
		_legacy_selection = null
		keepsakes.selection = item.get_meta("keepsake")
		keepsakes.start_move()
		_keepsake_press = screen
		_keepsake_dragging = true
		return true
	keepsakes.selection = ""
	var local: Variant = _on_surface(screen, item)
	if local == null:
		return false
	_surface_drag = item
	_legacy_selection = item
	_surface_grab = Vector2(item.position.x, item.position.z) - Vector2(local)
	_sync_selection(item.get_meta("host"))
	_refresh("拖到桌面、层板或地面。可用方向和旋转按钮微调。")
	return true


func _on_surface(screen: Vector2, item: Area3D) -> Variant:
	var camera := get_viewport().get_camera_3d()
	var world: Variant = Plane(Vector3.UP, item.global_position.y).intersects_ray(camera.project_ray_origin(screen), camera.project_ray_normal(screen))
	if world == null:
		return null
	var local := (item.get_parent() as Node3D).to_local(Vector3(world))
	return Vector2(local.x, local.z)


func _preview_surface(screen: Vector2) -> void:
	var target := keepsakes.point_at(screen)
	var original := _surface_location(_surface_drag)
	_surface_drop.clear()
	if not target.is_empty() and (target.host != original.host or target.slot != original.slot):
		var destination := target.merged({"angle": original.angle})
		if _can_relocate(_surface_drag, destination):
			_surface_drop = destination
			_apply_surface_location(_surface_drag, destination)
			return
	_apply_surface_location(_surface_drag)
	var local: Variant = _on_surface(screen, _surface_drag)
	if local == null:
		return
	if original.host == HavenKeepsakes.FLOOR:
		if not target.is_empty() and target.host == HavenKeepsakes.FLOOR:
			_surface_drop = target.merged({"angle": original.angle})
			_apply_surface_location(_surface_drag, _surface_drop)
		return
	var id: String = original.host
	var index := int(original.slot)
	var base := _surface_slots(id)[index]
	var delta := Vector2(local) + _surface_grab - Vector2(base.x, base.z)
	var offset := _clamp_surface(id, delta.snapped(Vector2.ONE * _grid) if _grid > 0 else delta, index)
	_surface_drag.position = base + Vector3(offset.x, 0, offset.y)
	_surface_drop = {"host": id, "slot": original.slot, "x": _surface_drag.position.x, "z": _surface_drag.position.z, "angle": original.angle}


func _commit_surface() -> void:
	var item := _surface_drag
	_surface_drag = null
	if _surface_drop.is_empty() or not _save_surface_location(item, _surface_drop):
		_apply_surface_location(item)
	_surface_drop.clear()


func _surface_key(item: Area3D) -> String:
	return item.get_meta("stable_key", "%s:%s" % [item.get_meta("host"), item.get_meta("slot")])


func _surface_location(item: Area3D) -> Dictionary:
	var id: String = item.get_meta("host")
	var index: int = item.get_meta("slot")
	var baseline: Vector3 = item.get_meta("home", _surface_position(id, index))
	if item.has_meta("headphones") and not _surface_moves.get(id, {}).has(str(index)):
		# Only the untouched headphones use the clear spot in front of the left speaker.
		baseline = Vector3(-0.47, 0.835, 0.15)
	return _surface_locations.get(_surface_key(item), {"host": id, "slot": str(index), "x": baseline.x, "z": baseline.z, "angle": 0.0}).duplicate()


func _apply_surface_location(item: Area3D, target := {}) -> void:
	var position := _surface_location(item) if target.is_empty() else target
	var host: Node3D = _room if position.host == HavenKeepsakes.FLOOR else _bodies[position.host]
	if item.get_parent() != host:
		item.reparent(host, false)
	var height := 0.003 if position.host == HavenKeepsakes.FLOOR else _surface_slots(position.host)[int(position.slot)].y
	if item.has_meta("home") and position.host == item.get_meta("host"):
		height += (item.get_meta("home") as Vector3).y - _surface_slots(position.host)[int(item.get_meta("slot"))].y
	item.position = Vector3(position.x, height, position.z)
	item.rotation.y = item.get_meta("base_rotation", 0.0) + position.angle


func _can_relocate(item: Area3D, target: Dictionary) -> bool:
	return keepsakes.placement_ok(target.merged({"kind": "ceramic", "size": 1.10}), item)


func _save_surface_location(item: Area3D, target: Dictionary) -> bool:
	var original := _surface_location(item)
	if not _can_relocate(item, target) or original == target:
		return false
	_past.append(_revision())
	_future.clear()
	var source_host: String = item.get_meta("host")
	var source_slot: int = item.get_meta("slot")
	if not item.has_meta("stable_key") and target.host == source_host and int(target.slot) == source_slot and is_zero_approx(target.angle):
		var base := _surface_slots(source_host)[source_slot]
		if not _surface_moves.has(source_host):
			_surface_moves[source_host] = {}
		_surface_moves[source_host][target.slot] = [target.x - base.x, target.z - base.z]
		_surface_locations.erase(_surface_key(item))
	else:
		_surface_locations[_surface_key(item)] = target.duplicate()
	_apply_surface_location(item)
	sync_cabinet_displays()
	_refresh("摆件位置已更新。")
	return true


func sync_cabinet_displays() -> void:
	# A shelf with personal objects always takes precedence over its decorative insert.
	for id: String in _layout:
		if not stock_source(id, _layout).begins_with("DisplayCabinet"):
			continue
		var cab := _bodies[id]
		var occupied_rows := {}
		for piece in cab.get_children():
			if piece is Area3D:
				for row in range(3):
					if absf(piece.position.y - _surface_slots(id)[row].y) < 0.03:
						occupied_rows[row] = true
		for row in range(3):
			var insert := cab.get_node("Collection%d" % row) as Node3D
			insert.visible = not occupied_rows.has(row)


func _valid_surface_locations(saved: Dictionary) -> Dictionary:
	var valid := {}
	for key in saved:
		var item: Variant = saved[key]
		if not key is String or not item is Dictionary or not item.get("host") is String or not item.get("slot") is String:
			continue
		if not [item.get("x"), item.get("z"), item.get("angle")].all(func(v: Variant): return (v is int or v is float) and is_finite(float(v))):
			continue
		if absf(item.x) > 20 or absf(item.z) > 20:
			continue
		if not _original_props.has(key):
			var source: PackedStringArray = key.rsplit(":", true, 1)
			if source.size() != 2 or not source[1].is_valid_int() or int(source[1]) not in range(_surface_slots(source[0]).size()):
				continue
		if item.host != HavenKeepsakes.FLOOR and (not item.slot.is_valid_int() or int(item.slot) not in range(_surface_slots(item.host).size())):
			continue
		valid[key] = {"host": item.host, "slot": item.slot, "x": item.x, "z": item.z, "angle": item.angle}
	return valid


func _register_original_props() -> void:
	var pieces: Array[Node] = []
	for node in _bodies["ComputerDesk"].get_children():
		var label := String(node.name)
		if node is MeshInstance3D and (label.begins_with("botanical_foliage") or label.begins_with("plant_stem") or label.begins_with("ceramic_planter") or label.begins_with("planter_")):
			pieces.append(node)
	_register_prop("DeskPlant", "ComputerDesk", Vector3(0.54, 0.788, -0.18), Vector3(0.21, 0.26, 0.20), pieces)
	var desk := _bodies["BedroomDesk"]
	var notebook: Array[Node] = [desk.get_node("Closed notebook"), desk.get_node("Paper edges")]
	_register_prop("BedroomNotebook", "BedroomDesk", Vector3(-0.25, 0.756, 0.014), Vector3(0.27, 0.04, 0.19), notebook)
	var table := _bodies["CoffeeTable"]
	var books := table.find_children("coffee_table_book*", "MeshInstance3D", false, false)
	_register_prop("CoffeeTableBooks", "CoffeeTable", Vector3(-0.31, 0.4565, 0.08), Vector3(0.34, 0.09, 0.26), books)
	var tea: Array[Node] = []
	var vase: Array[Node] = []
	for mesh in table.get_children():
		var label := String(mesh.name)
		if mesh is MeshInstance3D and (label in ["saucer", "tea_cup", "tea", "cup_handle"] or label.begins_with("tea_cup_")):
			tea.append(mesh)
		elif mesh is MeshInstance3D and (label.begins_with("ceramic_vase") or label.begins_with("dried_stem") or label.begins_with("dried_bud")):
			vase.append(mesh)
	_register_prop("CoffeeTableTea", "CoffeeTable", Vector3(0.46, 0.464, -0.05), Vector3(0.23, 0.13, 0.22), tea)
	_register_prop("CoffeeTableVase", "CoffeeTable", Vector3(0.62, 0.4565, -0.24), Vector3(0.27, 0.48, 0.17), vase)


func _register_prop(key: String, host: String, position: Vector3, size: Vector3, pieces: Array[Node]) -> void:
	if pieces.is_empty():
		return
	var holder := _surface_handle(host, 0, size)
	holder.name = key
	holder.position = position
	var rest := position
	if key in ["CoffeeTableTea", "DeskPlant"]:
		rest.y = _surface_slots(host)[0].y
	holder.set_meta("home", rest)
	holder.set_meta("stable_key", key)
	for mesh in pieces:
		mesh.reparent(holder)
	_original_props[key] = holder


func _surface_position(id: String, index: int) -> Vector3:
	var offset: Array = _surface_moves.get(id, {}).get(str(index), [0, 0])
	return _surface_slots(id)[index] + Vector3(offset[0], 0, offset[1])


func _clamp_surface(id: String, offset: Vector2, index: int) -> Vector2:
	var slot := _surface_slots(id)[index]
	var center := Vector2(slot.x, slot.z)
	var safe := keepsakes._surface_region(id, index).grow(-0.08)
	if safe.has_point(center + offset):
		return offset
	return (center + offset).clamp(safe.position, safe.end) - center


func _valid_surface_moves(state: Dictionary) -> Dictionary:
	var valid := {}
	for id in state:
		if not id is String or not state[id] is Dictionary:
			continue
		for index in range(_surface_slots(id).size()):
			var slot := str(index)
			var pair: Variant = state[id].get(slot)
			if pair is Array and pair.size() == 2 and pair.all(func(value: Variant): return (value is int or value is float) and is_finite(float(value))):
				var offset := _clamp_surface(id, Vector2(pair[0], pair[1]), index)
				if not valid.has(id):
					valid[id] = {}
				valid[id][slot] = [offset.x, offset.y]
	return valid


func _surface_handle(id: String, index: int, size: Vector3) -> Area3D:
	var body := Area3D.new()
	body.collision_layer = 4
	body.collision_mask = 0
	body.monitoring = false
	body.monitorable = false
	body.set_meta("host", id)
	body.set_meta("slot", index)
	body.set_meta("base_rotation", 0.0)
	body.position = _surface_position(id, index)
	_bodies[id].add_child(body)
	var shape := CollisionShape3D.new()
	var bounds := BoxShape3D.new()
	bounds.size = size
	shape.shape = bounds
	shape.position.y = size.y * 0.5
	body.add_child(shape)
	return body


func _room_detail(id: String, slot: int) -> Node3D:
	var holder := _surface_handle(id, slot, Vector3(0.22, 0.24, 0.15))
	var dark := HavenGeometry.surface(Color("322e2b"), 0.46)
	if id == "CoffeeTable":
		var bronze := HavenGeometry.surface(Color("b68048"), 0.30, 0.64)
		FurnitureCatalog._round(holder, "Candle coaster", Vector3.UP * 0.009, 0.074, 0.076, 0.018, dark)
		FurnitureCatalog._round(holder, "Rolled brass lip", Vector3.UP * 0.020, 0.068, 0.069, 0.008, bronze)
		var frosted := ShaderMaterial.new()
		frosted.shader = preload("res://assets/materials/diffuser.gdshader")
		frosted.set_shader_parameter("tint", Color("ffab58"))
		frosted.set_shader_parameter("power", 0.59)
		var glass := FurnitureCatalog._round(holder, "Frosted candle", Vector3.UP * 0.089, 0.063, 0.062, 0.133, frosted)
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var lip := TorusMesh.new()
		lip.inner_radius = 0.060
		lip.outer_radius = 0.064
		var rim := MeshInstance3D.new()
		rim.mesh = lip
		rim.material_override = dark
		HavenGeometry.mount(holder, "Candle rim", Vector3.UP * 0.156, rim, Vector3.ZERO)
		var candle := OmniLight3D.new()
		candle.position = Vector3.UP * 0.128
		candle.light_energy = 0.12
		candle.omni_range = 1.35
		candle.light_color = Color("ffac60")
		candle.light_size = 0.084
		candle.light_specular = 0.48
		holder.add_child(candle)
	elif id == "RecordCabinet":
		holder.set_meta("headphones", true)
		var band := TorusMesh.new()
		band.inner_radius = 0.071
		band.outer_radius = 0.090
		var arc := MeshInstance3D.new()
		arc.mesh = band
		arc.rotation.x = PI * 0.5
		arc.material_override = dark
		HavenGeometry.mount(holder, "Headphone band", Vector3.UP * 0.108, arc, Vector3.ZERO)
		for side: float in [-1.0, 1.0]:
			HavenGeometry.box(holder, "Ear cushion", Vector3(side * 0.076, 0.062, 0), Vector3(0.035, 0.076, 0.052), dark)
	else:
		HavenGeometry.box(holder, "Camera body", Vector3.UP * 0.062, Vector3(0.173, 0.11, 0.074), dark)
		HavenGeometry.box(holder, "Top plate", Vector3.UP * 0.113, Vector3(0.169, 0.019, 0.073), HavenGeometry.surface(Color("b4a69a"), 0.26, 0.70))
		var lens := CylinderMesh.new()
		lens.top_radius = 0.043
		lens.bottom_radius = 0.044
		lens.height = 0.054
		var barrel := MeshInstance3D.new()
		barrel.mesh = lens
		barrel.rotation.x = PI * 0.5
		barrel.material_override = dark
		HavenGeometry.mount(holder, "Lens barrel", Vector3(0.02, 0.061, -0.059), barrel, Vector3.ZERO)
	return holder


func occupied(point: Vector3) -> bool:
	var horizontal := Vector2(point.x, point.z)
	for id in _layout:
		if not is_rug(id, _layout) and _layout[id] != _initial.get(id):
			for bounds in _regions(id,_layout[id]):
				if bounds.grow(0.26).has_point(horizontal):
					return true
	return false


func _apply(state: Dictionary, keep_removed_lights := true) -> void:
	for picture in _room.get_tree().get_nodes_in_group(&"bedroom_prints"):
		picture.visible = not state.has("ArcBed")
	for id in _bodies.keys():
		if ITEMS.has(id) or (state.has(id) and _layout[id][3] == state[id][3]):
			continue
		if _room.lights.has(id):
			if keep_removed_lights:
				_light_history[id] = [_room.lights[id], _room.schedules.get(id), _room.saved_lighting.get(id)]
			_room.unregister_placed_light(id)
		var body := _bodies[id]
		_room.speaker_removed.emit(body)
		_room.seats.erase(id)
		for holder in _original_props.values():
			if holder.get_parent() == body:
				holder.reparent(_bodies[holder.get_meta("host")], false)
		body.free()
		_bodies.erase(id)
	_layout = state
	for id: String in ITEMS:
		var built_in := _bodies[id]
		built_in.visible = state.has(id)
		built_in.process_mode = Node.PROCESS_MODE_INHERIT if built_in.visible else Node.PROCESS_MODE_DISABLED
	for id: String in state:
		var entry: Array = state[id]
		if not _bodies.has(id):
			_bodies[id] = _make_placed(id, entry[3])
			if _room.lights.has(id) and _light_history.has(id):
				var old: Array = _light_history[id]
				_room.apply_lights({id: old[0]})
				if old[1] is Dictionary:
					_room.schedule_light(id, old[1]["enabled"], old[1]["on"], old[1]["off"])
				if old[2] is Dictionary:
					_room.saved_lighting[id] = old[2]
		_set_pose(id, entry)
	if _selection != null:
		_sync_selection()


func _set_pose(id: String, entry: Array) -> void:
	_bodies[id].position.x = entry[0]
	_bodies[id].position.z = entry[1]
	_bodies[id].rotation.y = entry[2]


func _can_place(id: String, state: Dictionary, restoring := false) -> bool:
	var fit := Rect2(-7.22, PrototypeRoom.FRONT_Z + 0.18, 14.44, PrototypeRoom.DEPTH - 0.36)
	var bedroom := Rect2(7.48, PrototypeRoom.FRONT_Z + 0.18, HavenBedroom.RIGHT - 7.61, HavenBedroom.REAR - PrototypeRoom.FRONT_Z - 0.31)
	for bounds in _regions(id,state[id],restoring):
		if not (fit.encloses(bounds) or bedroom.encloses(bounds) or _room.music_room.FLOOR.encloses(bounds)):
			return false
		if is_rug(id, state):
			continue
		for obstacle in _obstacles:
			if obstacle.intersects(bounds):
				return false
		for other in state:
			if other == id or is_rug(other, state):
				continue
			for occupied_area in _regions(other,state[other],restoring):
				if occupied_area.intersects(bounds):
					if not restoring and _curves_clear(id,other,state):
						continue
					return false
	return true


func _curves_clear(id: String, other: String, state: Dictionary) -> bool:
	# Test the projected cushion rims against the oval top, not the empty
	# corners of their bounding boxes. Copies use the same local profiles.
	var first := stock_source(id,state)
	var second := stock_source(other,state)
	if not _curved_parts.has(first) or not _curved_parts.has(second):
		return false
	var a: Array = state[id]
	var b: Array = state[other]
	var ta := Transform2D(-a[2],Vector2(a[0],a[1]))
	var tb := Transform2D(-b[2],Vector2(b[0],b[1]))
	for rim: PackedVector2Array in _curved_parts[first]:
		for edge: PackedVector2Array in _curved_parts[second]:
			if not Geometry2D.intersect_polygons(ta*rim,tb*edge).is_empty():
				return false
	return true


func _is_cloud(id: String, values: Array) -> bool:
	return id == "Sofa" or (values.size() == 4 and values[3] == "stock/Sofa")


func _is_wall(id: String, values: Array) -> bool:
	return id == "WalnutWall" or (values.size() == 4 and values[3] == "stock/WalnutWall")


func _regions(id: String, values: Array, restoring := false) -> Array[Rect2]:
	var regions: Array[Rect2] = []
	var center := Vector2(values[0],values[1])
	if _is_wall(id,values):
		for run: Rect2 in WALL.RUNS:
			regions.append(_rectangle(center+run.get_center().rotated(-values[2]),run.size,values[2]))
	elif _is_cloud(id,values):
		# Expanding a legacy couch must never evict a saved neighbour or reset the entire room.
		if restoring:
			regions.append(_rectangle(center,Vector2(2.72,1.06),values[2]))
		else:
			for run: Rect2 in PrototypeRoom.CLOUD_RUNS:
				regions.append(_rectangle(center+run.get_center().rotated(-values[2]),run.size,values[2]))
	else:
		regions.append(_rectangle(center,_footprint(id,values),values[2]))
	return regions


func _footprint(id: String, values: Array) -> Vector2:
	if values.size() == 4:
		if values[3].begins_with("stock/"):
			var stock: String = values[3].trim_prefix("stock/")
			return _footprint(stock, [])
		var size: Vector3 = FurnitureCatalog.ITEMS[values[3]]["size"]
		return Vector2(size.x, size.z)
	if id == "Sofa":
		return PrototypeRoom.CLOUD_RUNS[0].size
	if FOOTPRINTS.has(id):
		return FOOTPRINTS[id]
	var shape := _bodies[id].get_child(0) as CollisionShape3D
	var size := (shape.shape as BoxShape3D).size
	return Vector2(size.x, size.z)


func _make_placed(id: String, type: String) -> StaticBody3D:
	if not type.begins_with("stock/"):
		return FurnitureCatalog.build(id, type, _room)
	var stock := type.trim_prefix("stock/")
	var source := _bodies[stock]
	var body := source.duplicate(0) as StaticBody3D
	body.name = id
	body.show()
	body.process_mode = Node.PROCESS_MODE_INHERIT
	for node in body.find_children("*", "AudioStreamPlayer3D", true, false):
		node.free()
	for node in body.find_children("*", "Area3D", true, false):
		if not node.has_meta("stable_key"):
			node.free()
	_room.add_child(body)
	if stock == "CornerCoffeeBar":
		_room.reading_corner.reset_machine(body.get_node("EspressoMachine"))
	if stock in ["FloorSpeaker0", "FloorSpeaker1"]:
		_room.speaker_added.emit(body)
	if _room.seats.has(stock):
		var marker := body.get_node(source.get_path_to(_room.seats[stock])) as Marker3D
		body.set_meta("seat_id", id)
		_room.seats[id] = marker
	var light_key := _stock_fixture(stock)
	if not light_key.is_empty():
		var fixture: Dictionary = _room._fixtures[light_key]
		var light := body.get_node(source.get_path_to(fixture["light"])) as OmniLight3D
		var lens := body.get_node(source.get_path_to(fixture["lens"])) as MeshInstance3D
		var trigger := body.get_node(source.get_path_to(fixture["target"])) as StaticBody3D
		light.light_energy = fixture["energy"]
		_room.register_placed_light(id, light, lens, trigger, ITEMS[stock])
		_room.apply_lights({id: _room.lights[light_key]})
	return body


func _bounds(id: String, values: Array) -> Rect2:
	var regions := _regions(id,values)
	return regions[0] if regions.size() == 1 else regions[0].merge(regions[1])


func _rectangle(point: Vector2, size: Vector2, angle: float) -> Rect2:
	var sine := absf(sin(angle))
	var cosine := absf(cos(angle))
	var projected := Vector2(cosine * size.x + sine * size.y, sine * size.x + cosine * size.y)
	return Rect2(point - projected * 0.5, projected)

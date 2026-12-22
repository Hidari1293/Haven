class_name FurnitureBrowser
extends PanelContainer

var _layout: FurnitureLayout
var _scope: OptionButton
var _search: LineEdit
var _items: ItemList
var _status: Label
var _place: Button
var _copy: Button
var _viewport: SubViewport
var _stage: Node3D
var _camera: Camera3D
var _model: Node3D
var _size := Vector3.ONE
var _angle := -0.46
var _thumbnail_view: SubViewport
var _thumbnail_stage: Node3D
var _thumbnail_camera: Camera3D
var _render_id := 0
var _icons := {}
var _caption: Label
var _empty_icon: ImageTexture


func initialize(layout: FurnitureLayout, palette: Theme) -> void:
	_layout = layout
	theme = palette.duplicate() as Theme
	theme.default_font_size = 25
	position = Vector2(24, 24)
	custom_minimum_size = Vector2(963, 790)
	var tone := StyleBoxFlat.new()
	tone.bg_color = Color("242823f9")
	tone.border_color = Color("8e7a59")
	tone.set_corner_radius_all(11)
	tone.set_border_width_all(1)
	for side in [SIDE_TOP, SIDE_BOTTOM, SIDE_LEFT, SIDE_RIGHT]:
		tone.set_content_margin(side, 19)
	add_theme_stylebox_override("panel", tone)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	add_child(column)
	var title := HBoxContainer.new()
	column.add_child(title)
	var caption := Label.new()
	caption.text = "家具库"
	caption.add_theme_font_size_override("font_size", 32)
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_child(caption)
	_button(title, "关闭", hide)
	var filters := HBoxContainer.new()
	column.add_child(filters)
	_scope = OptionButton.new()
	for label in ["房间内", "已收起", "可添加"]:
		_scope.add_item(label)
	_scope.select(0)
	_scope.item_selected.connect(func(_index): _populate())
	filters.add_child(_scope)
	_search = LineEdit.new()
	_search.placeholder_text = "搜索家具名称"
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search.text_changed.connect(func(_text): _populate())
	filters.add_child(_search)
	var content := HBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(content)
	_items = ItemList.new()
	_items.select_mode = ItemList.SELECT_MULTI
	_items.custom_minimum_size = Vector2(415, 549)
	_items.fixed_icon_size = Vector2i(92, 72)
	_empty_icon = ImageTexture.create_from_image(Image.create(92,72,false,Image.FORMAT_RGBA8))
	_items.add_theme_constant_override("icon_margin", 16)
	_items.add_theme_constant_override("v_separation", 8)
	_items.add_theme_font_size_override("font_size", 23)
	_items.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_items.multi_selected.connect(func(index, selected): _choose(index) if selected else _update_selection())
	_items.item_activated.connect(func(_index): _use(false))
	content.add_child(_items)
	_build_preview(content)
	_status = Label.new()
	column.add_child(_status)
	var footer := HBoxContainer.new()
	column.add_child(footer)
	_place = _button(footer, "定位到所选", _use.bind(false))
	_copy = _button(footer, "复制所选", _use.bind(true))
	hide()


func _button(parent: Control, text: String, action: Callable) -> Button:
	var result := Button.new()
	result.text = text
	result.pressed.connect(action)
	parent.add_child(result)
	return result


func _build_preview(parent: Control) -> void:
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(720, 600)
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.world_3d = World3D.new()
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	_stage = Node3D.new()
	_viewport.add_child(_stage)
	var background := WorldEnvironment.new()
	background.environment = Environment.new()
	background.environment.background_mode = Environment.BG_COLOR
	background.environment.background_color = Color("514b40")
	background.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	background.environment.ambient_light_color = Color("f4e4cf")
	background.environment.ambient_light_energy = 0.58
	_stage.add_child(background)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-44, 145, 0)
	key.light_energy = 0.90
	_stage.add_child(key)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.name = "PreviewCamera"
	_stage.add_child(_camera)
	_thumbnail_view = _viewport.duplicate(0) as SubViewport
	_thumbnail_view.world_3d = World3D.new()
	_thumbnail_view.size = Vector2i(184,144)
	add_child(_thumbnail_view)
	_thumbnail_stage = _thumbnail_view.get_child(0)
	_thumbnail_camera = _thumbnail_stage.get_node("PreviewCamera")
	var detail := VBoxContainer.new()
	detail.alignment = BoxContainer.ALIGNMENT_CENTER
	detail.add_theme_constant_override("separation", 22)
	parent.add_child(detail)
	var canvas := TextureRect.new()
	canvas.custom_minimum_size = Vector2(480, 400)
	canvas.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	canvas.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	canvas.texture = _viewport.get_texture()
	canvas.gui_input.connect(func(event):
		if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_angle -= event.relative.x * 0.014
			_position_camera())
	detail.add_child(canvas)
	_caption = Label.new()
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.add_theme_color_override("font_color", Color("f2d7ac"))
	detail.add_child(_caption)
	visibility_changed.connect(func():
		if not visible:
			_render_id += 1
			_icons.clear())


func open(id := "") -> void:
	_layout.cancel_placement()
	if not id.is_empty():
		_search.clear()
		_scope.select(2 if FurnitureCatalog.ITEMS.has(id) else (0 if _layout._layout.has(id) else 1))
	show()
	_populate(id)


func _populate(preferred := "") -> void:
	_render_id += 1
	var focus := 0
	_caption.text = ""
	_items.clear()
	if is_instance_valid(_model):
		_model.free()
	var ids: Array = FurnitureCatalog.ITEMS.keys() if _scope.selected == 2 else FurnitureLayout.ITEMS.keys() + _layout._layout.keys()
	var seen := {}
	var query := _search.text.strip_edges().to_lower()
	for id: String in ids:
		if seen.has(id):
			continue
		seen[id] = true
		var active := _layout._layout.has(id)
		if _scope.selected != 2 and active != (_scope.selected == 0):
			continue
		var label: String = FurnitureCatalog.ITEMS[id]["label"] if _scope.selected == 2 else (_layout.furniture_label(id) if active else FurnitureLayout.ITEMS[id])
		if not query.is_empty() and not label.to_lower().contains(query) and not id.to_lower().contains(query):
			continue
		var index := _items.add_item(label, _icons.get(id,_empty_icon))
		_items.set_item_metadata(index, id)
		if id == preferred:
			focus = index
	if _items.item_count > 0:
		_items.select(focus)
		_choose(focus)
		_render_icons(_render_id, focus)
	else:
		_update_selection()
		_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func _choose(index: int) -> void:
	_update_selection()
	var id: String = _items.get_item_metadata(index)
	_caption.text = _items.get_item_text(index)
	if is_instance_valid(_model):
		_model.free()
	_model = Node3D.new()
	_stage.add_child(_model)
	_size = _copy_model(id, _model)
	_angle = -0.46
	_position_camera()


func _render_icons(ticket: int, first: int) -> void:
	# Only one pending readback. A filter change, close or reopen cancels
	# the old list before its result can be applied to a different row.
	await get_tree().process_frame
	if ticket != _render_id:
		return
	_items.get_v_scroll_bar().value = maxf(0.0,_items.get_item_rect(first).position.y - 90.0)
	for offset in range(_items.item_count):
		var index := (first + offset) % _items.item_count
		var id: String = _items.get_item_metadata(index)
		if _icons.has(id):
			continue
		var copy := Node3D.new()
		_thumbnail_stage.add_child(copy)
		var extent := _copy_model(id, copy)
		_frame(_thumbnail_camera, extent, -0.46)
		_thumbnail_view.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		copy.free()
		if ticket != _render_id:
			return
		var image := _thumbnail_view.get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		image.resize(92, 72, Image.INTERPOLATE_LANCZOS)
		_icons[id] = ImageTexture.create_from_image(image)
		_items.set_item_icon(index, _icons[id])
		if offset == 0:
			_items.get_v_scroll_bar().value = maxf(0.0,_items.get_item_rect(first).position.y - 90.0)


func _copy_model(id: String, model: Node3D) -> Vector3:
	var temporary := FurnitureCatalog.ITEMS.has(id)
	var subject := FurnitureCatalog.build("BrowserPreview", id, _layout._room, true) if temporary else _layout._bodies[id]
	var box := AABB()
	var count := 0
	for mesh: GeometryInstance3D in subject.find_children("*", "GeometryInstance3D", true, false):
		if not mesh.visible or mesh.name == &"Contact shade":
			continue
		var parent := mesh.get_parent()
		while parent != subject and parent is Node3D and parent.visible:
			parent = parent.get_parent()
		if parent != subject:
			continue
		var piece: GeometryInstance3D
		if mesh is MeshInstance3D and mesh.mesh != null:
			piece = MeshInstance3D.new()
			piece.mesh = mesh.mesh
		elif mesh is MultiMeshInstance3D and mesh.multimesh != null:
			piece = MultiMeshInstance3D.new()
			piece.multimesh = mesh.multimesh
		else:
			continue
		piece.material_override = mesh.material_override
		piece.transform = subject.global_transform.affine_inverse() * mesh.global_transform
		model.add_child(piece)
		var bound := piece.transform * piece.get_aabb()
		box = bound if count == 0 else box.merge(bound)
		count += 1
	if temporary:
		subject.free()
	model.position = -box.get_center()
	return box.size


func _position_camera() -> void:
	_frame(_camera, _size, _angle)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func _frame(camera: Camera3D, extent: Vector3, angle: float) -> void:
	camera.position = Vector3(sin(angle), 0.43, -cos(angle)) * (extent.length() + 1.0)
	camera.look_at(Vector3.ZERO)
	var projected := camera.basis
	var width := projected.x.abs().dot(extent)
	var height := projected.y.abs().dot(extent)
	camera.size = maxf(0.17, maxf(height, width / 1.2)) * 1.10


func _update_selection() -> void:
	var count := _items.get_selected_items().size()
	_status.text = "已选择 %d 件 · Ctrl 多选 · 拖动预览可旋转" % count if count > 0 else "没有匹配的家具。"
	_place.text = "定位到所选" if _scope.selected == 0 else "选位置添加"
	_place.disabled = count == 0 or (_scope.selected != 0 and count != 1)
	_copy.disabled = count == 0 or _scope.selected != 0


func _use(copying: bool) -> void:
	var rows := _items.get_selected_items()
	if rows.is_empty():
		return
	hide()
	var first: String = _items.get_item_metadata(rows[0])
	if _scope.selected != 0:
		_layout.begin_add(first)
		return
	_layout._group.clear()
	for index in rows:
		_layout._group.append(_items.get_item_metadata(index))
	_layout._sync_selection(first)
	_layout._refresh("已选 %d 件。可移动或复制。" % rows.size())
	_layout._focus_selection()
	if copying:
		_layout._begin_copy()

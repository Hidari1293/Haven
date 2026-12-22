class_name HavenDesktop
extends CanvasLayer

signal exit_requested

const APPS := {"home": "环境和灯光", "music": "唱片机", "notes": "随手记", "calendar": "日历", "photos": "相册"}

var home: HavenHome
var notes := ""
var events: Dictionary = {}
var track_names: Dictionary = {}
var _body: VBoxContainer
var _heading: Label
var _task_time: Label
var _active := ""
var _month := Vector2i.ZERO
var _day := 0
var _window: PanelContainer
var _photos: OptionButton
var _picture: TextureRect
var _music: Label
var _tracks: OptionButton
var _track_ids: Array[String] = []
var _music_signature := ""
var _app_controls: EnvironmentPanel


func initialize(host: HavenHome, palette: Theme) -> void:
	home = host
	layer = 11
	var root := Control.new()
	add_child(root)
	root.theme = palette.duplicate() as Theme
	root.theme.default_font_size = 25
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := TextureRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wash := Gradient.new()
	wash.colors = PackedColorArray([Color("222c29"), Color("343f38"), Color("836951")])
	wash.offsets = PackedFloat32Array([0, 0.6, 1])
	var wallpaper := GradientTexture2D.new()
	wallpaper.gradient = wash
	wallpaper.fill_to = Vector2(1, 1)
	background.texture = wallpaper
	root.add_child(background)

	var margins := MarginContainer.new()
	margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left", "right", "top", "bottom"]:
		margins.add_theme_constant_override("margin_" + edge, 28)
	root.add_child(margins)
	var desktop := VBoxContainer.new()
	desktop.add_theme_constant_override("separation", 14)
	margins.add_child(desktop)
	var top := HBoxContainer.new()
	desktop.add_child(top)
	var brand := _label(top, "Haven OS", 35)
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_task_time = _label(top, "", 31)
	_button(top, "离开电脑", func(): exit_requested.emit())
	var workspace := HBoxContainer.new()
	workspace.size_flags_vertical = Control.SIZE_EXPAND_FILL
	workspace.add_theme_constant_override("separation", 20)
	desktop.add_child(workspace)
	var dock := VBoxContainer.new()
	dock.custom_minimum_size.x = 227
	dock.add_theme_constant_override("separation", 15)
	workspace.add_child(dock)
	var symbols := ["☀", "♫", "≡", "▦", "▧"]
	var index := 0
	for id: String in APPS:
		var button := _button(dock, symbols[index] + "    " + APPS[id], open_app.bind(id))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		index += 1
	_window = PanelContainer.new()
	_window.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_window.add_theme_stylebox_override("panel", _style(Color("232824"), Color("9e8b66"), 14, 20))
	workspace.add_child(_window)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	_window.add_child(column)
	var titlebar := HBoxContainer.new()
	column.add_child(titlebar)
	_heading = _label(titlebar, "", 32)
	_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(titlebar, "关闭应用", _close_app)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 20)
	scroll.add_child(_body)
	open_app("home")
	hide()


func _style(fill: Color, border: Color, roundness: int, margin: int) -> StyleBoxFlat:
	var result := StyleBoxFlat.new()
	result.bg_color = fill
	result.border_color = border
	result.set_border_width_all(1)
	result.set_corner_radius_all(roundness)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		result.set_content_margin(side, margin)
	return result


func _label(parent: Control, caption: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size", font_size)
	label.modulate = Color("eee0c7")
	parent.add_child(label)
	return label


func _button(parent: Control, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 49
	button.add_theme_stylebox_override("normal", _style(Color("272d27"), Color("76684d"), 8, 12))
	button.add_theme_stylebox_override("hover", _style(Color("414b3e"), Color("b49b70"), 8, 12))
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _process(_delta: float) -> void:
	if not visible:
		return
	var minute := int(home.climate.minute)
	_task_time.text = "%02d:%02d   " % [minute / 60, minute % 60]
	if _active == "music" and is_instance_valid(_music):
		_music.text = "%s\n%s · %s" % [home.sound.track_label, "播放中" if home.sound.playing() else "已暂停", "落地音箱" if home.sound.use_floor_speakers else "唱片机"]
		var signature := str(home.sound.track_file) + str(home.layout.keepsakes.library.entries.size())
		if _music_signature != signature:
			_refresh_tracks()


func open_app(id: String) -> void:
	_active = id
	_heading.text = APPS[id]
	_window.show()
	for node in _body.get_children():
		_body.remove_child(node)
		node.queue_free()
	match id:
		"home":
			_app_controls = EnvironmentPanel.new()
			_body.add_child(_app_controls)
			_app_controls.initialize(home.climate, home.room, _body.theme if _body.theme != null else (get_child(0) as Control).theme, _body)
		"music":
			_music = _label(_body, home.sound.track_label, 41)
			_tracks = OptionButton.new()
			_tracks.clip_text = true
			_body.add_child(_tracks)
			_tracks.item_selected.connect(func(index): _play_track(_track_ids[index]))
			_refresh_tracks()
			var transport := HBoxContainer.new()
			_body.add_child(transport)
			_button(transport, "上一首", _step_track.bind(-1))
			_button(transport, "播放 / 暂停", home._toggle_music)
			_button(transport, "下一首", _step_track.bind(1))
			_button(_body, "切换唱片机与落地音箱", func(): home.sound.set_floor_speakers(not home.sound.use_floor_speakers))
			_button(_body, "选取本地音乐", home._pick_music)
		"notes":
			var edit := _text_area(notes)
			edit.placeholder_text = "写点什么…"
			edit.text_changed.connect(func(): notes = edit.text.left(6000))
		"calendar":
			_calendar()
		"photos":
			_gallery()


func close_display_popup() -> bool:
	for control: OptionButton in find_children("*", "OptionButton", true, false):
		var popup := control.get_popup()
		if popup.visible:
			popup.hide()
			return true
	return false


func _refresh_tracks() -> void:
	remember_track()
	_music_signature = str(home.sound.track_file) + str(home.layout.keepsakes.library.entries.size())
	_tracks.clear()
	_track_ids.assign([""])
	_tracks.add_item("末班车之后")
	var library := home.layout.keepsakes.library
	var current := home.sound.track_file.get_basename()
	for id: String in library.entries:
		if library.kind(id) == "music":
			_track_ids.append(id)
			_tracks.add_item(library.entries[id]["name"])
	for file: String in track_names:
		if _track_ids.has(file.get_basename()):
			continue
		_track_ids.append(file)
		_tracks.add_item(track_names[file])
	if not current.is_empty() and not _track_ids.has(current):
		current = home.sound.track_file
	_tracks.select(_track_ids.find(current))


func _step_track(direction: int) -> void:
	if _track_ids.size() >= 2:
		_play_track(_track_ids[posmod(_tracks.selected + direction, _track_ids.size())])
		_refresh_tracks()


func _play_track(id: String) -> void:
	if id.is_empty():
		home.sound.restore_record(home.store.root, "", "", 0.0, true)
		home.room.set_record_playing(home.sound.playing())
	elif track_names.has(id):
		home.sound.restore_record(home.store.root, id, track_names[id], 0.0, true)
		home.room.set_record_playing(home.sound.playing())
	else:
		home.layout.open_media(id)


func remember_track() -> void:
	var file := home.sound.track_file
	if file.is_empty() or home.sound.source_missing or track_names.has(file) or track_names.size() >= 100:
		return
	track_names[file] = home.sound.track_label


func _close_app() -> void:
	_window.hide()
	_active = ""


func _text_area(value: String) -> TextEdit:
	var edit := TextEdit.new()
	edit.custom_minimum_size.y = 355
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	edit.text = value
	_body.add_child(edit)
	return edit


func _calendar() -> void:
	var today := Time.get_date_dict_from_system()
	if _month == Vector2i.ZERO:
		_month = Vector2i(today.year, today.month)
		_day = today.day
	var controls := HBoxContainer.new()
	_body.add_child(controls)
	_button(controls, "上个月", _shift_month.bind(-1))
	var title := _label(controls, "%d 年 %d 月" % [_month.x, _month.y], 36)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(controls, "下个月", _shift_month.bind(1))
	var days := GridContainer.new()
	days.columns = 7
	_body.add_child(days)
	for weekday in ["日", "一", "二", "三", "四", "五", "六"]:
		var heading := _label(days, weekday, 25)
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var date := "%04d-%02d" % [_month.x, _month.y]
	var first := Time.get_unix_time_from_datetime_string(date + "-01T00:00:00")
	var next_month := _next_month(1)
	var next := Time.get_unix_time_from_datetime_string("%04d-%02d-01T00:00:00" % [next_month.x, next_month.y])
	var weekday := int(Time.get_date_dict_from_unix_time(first).weekday)
	var count := int((next - first) / 86400)
	for blank in range(weekday):
		days.add_child(Control.new())
	for day in range(1, count + 1):
		var key := "%s-%02d" % [date, day]
		var button := _button(days, "%d%s" % [day, " •" if events.has(key) else ""], _select_day.bind(day))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if day == _day:
			button.add_theme_stylebox_override("normal", _style(Color("625d43"), Color("b59b70"), 8, 12))
	if _day > 0:
		var key := "%s-%02d" % [date, _day]
		var edit := _text_area(events.get(key, ""))
		edit.custom_minimum_size.y = 180
		edit.placeholder_text = key + " 的安排"
		edit.text_changed.connect(func(): _set_event(key, edit.text))


func _select_day(day: int) -> void:
	_day = day
	open_app("calendar")


func _next_month(delta: int) -> Vector2i:
	return Vector2i(_month.x + floori(float(_month.y - 1 + delta) / 12.0), posmod(_month.y - 1 + delta, 12) + 1)


func _shift_month(delta: int) -> void:
	_month = _next_month(delta)
	_day = 1
	open_app("calendar")


func _set_event(date: String, value: String) -> void:
	if value.strip_edges().is_empty():
		events.erase(date)
	elif events.has(date) or events.size() < 366:
		events[date] = value.left(800)


func _gallery() -> void:
	var entries := home.layout.photos.snapshot()
	if entries.is_empty():
		_label(_body, "在装修面板中导入照片后，可以在这里查看。", 29)
		return
	_photos = OptionButton.new()
	_body.add_child(_photos)
	for id in entries:
		_photos.add_item(entries[id]["name"])
		_photos.set_item_metadata(_photos.item_count - 1, id)
	_picture = TextureRect.new()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.custom_minimum_size.y = 480
	_body.add_child(_picture)
	_photos.item_selected.connect(_show_photo)
	_show_photo(0)


func _show_photo(index: int) -> void:
	_picture.texture = home.layout.photos.texture(_photos.get_item_metadata(index))


func snapshot() -> Dictionary:
	return {"notes": notes, "calendar": events.duplicate(), "tracks": track_names.duplicate()}


func restore(state: Dictionary) -> void:
	var saved_note: Variant = state.get("notes")
	notes = saved_note.left(6000) if saved_note is String else ""
	events.clear()
	track_names.clear()
	var tracks: Variant = state.get("tracks")
	if tracks is Dictionary:
		for file in tracks:
			if track_names.size() >= 100:
				break
			if file is String and home.sound._valid_name(file) and tracks[file] is String:
				track_names[file] = tracks[file].left(96)
	var days: Variant = state.get("calendar")
	if days is Dictionary:
		for date in days:
			if date is String and date.length() == 10 and days[date] is String:
				_set_event(date, days[date])

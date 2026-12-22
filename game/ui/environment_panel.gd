class_name EnvironmentPanel
extends CanvasLayer

signal close_requested

const LAMPS := {"floor": "落地灯", "record": "唱片区台灯", "shelf": "收藏柜灯带", "desk": "书桌台灯"}

var climate: WorldClimate
var room: PrototypeRoom
var _status: Label
var _controls: Dictionary = {}
var _estate: Dictionary = {}
var _lamp_id := "floor"
var _syncing := false


func initialize(world: WorldClimate, interior: PrototypeRoom, palette: Theme, embedded: Control = null) -> void:
	climate = world
	room = interior
	layer = 12
	var panel := PanelContainer.new()
	panel.position = Vector2(68, 75) if embedded == null else Vector2.ZERO
	panel.custom_minimum_size = Vector2(720, 1040) if embedded == null else Vector2(0, 505)
	panel.theme = palette
	var surface := StyleBoxFlat.new()
	surface.bg_color = Color("1c1915ed")
	surface.border_color = Color("977b5b")
	surface.set_border_width_all(1)
	surface.set_corner_radius_all(11)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		surface.set_content_margin(side, 28.0)
	panel.add_theme_stylebox_override("panel", surface)
	if embedded == null:
		add_child(panel)
	else:
		embedded.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	panel.add_child(column)
	var title := Label.new()
	title.text = "环境与灯光"
	title.visible = embedded == null
	title.add_theme_font_size_override("font_size", 41)
	column.add_child(title)
	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(tabs)
	var outside := _tab(tabs, "景观与天气")
	var time := _tab(tabs, "时间")
	var lights := _tab(tabs, "室内灯光")
	_controls["scene"] = _choices(outside, "窗外景观", WorldClimate.LANDSCAPES, _choose_landscape)
	_controls["weather"] = _choices(outside, "天气", WorldClimate.WEATHER, func(id):
		climate.weather_id = id
		climate.natural_weather = false
		climate.apply_weather()
		refresh())
	_controls["intensity"] = _slider(outside, "天气强度", 0, 100, 1, func(value):
		climate.intensity = value / 100.0
		climate.apply_weather())
	_controls["snow_size"] = _slider(outside, "雪花大小（%）", 45, 240, 5, func(value): climate.set_snow_size(value / 100.0))
	_controls["natural"] = _check(outside, "让天气自然变化", func(value): climate.natural_weather = value)
	_controls["mode"] = _choices(time, "时间模式", WorldClimate.MODES, func(id):
		climate.time_mode = id
		if id == "real":
			climate.minute = WorldClimate.real_minute()
		refresh())
	_controls["minute"] = _slider(time, "当前时间", 0, 1439, 1, func(value):
		climate.minute = value
		climate.apply_light()
		room.evaluate_light_schedule(value))
	_controls["rate"] = _slider(time, "流速（虚拟分钟 / 秒）", 0.05, 60, 0.05, func(value): climate.rate = value)
	_controls["offline"] = _choices(time, "离线时间", WorldClimate.OFFLINE, func(id): climate.offline_mode = id)
	_estate["fixture"] = _choices(lights, "灯具", LAMPS, func(id):
		_lamp_id = id
		refresh())
	_estate["enabled"] = _check(lights, "开启", func(_value): _change_light())
	_estate["level"] = _slider(lights, "亮度", 0, 100, 1, func(_value): _change_light())
	_estate["kelvin"] = _slider(lights, "色温（K）", 2200, 6500, 50, func(_value): _change_light())
	var presets := HBoxContainer.new()
	lights.add_child(presets)
	_button(presets, "暖居", func(): _apply_preset("warm"))
	_button(presets, "阅读", func(): _apply_preset("read"))
	_button(presets, "深夜", func(): _apply_preset("night"))
	var custom := HBoxContainer.new()
	lights.add_child(custom)
	_button(custom, "保存我的方案", func():
		room.saved_lighting = room.lights.duplicate(true)
		_status.text = "灯光方案已保存。")
	_button(custom, "应用我的方案", func():
		if room.saved_lighting.is_empty():
			_status.text = "请先保存一个灯光方案。"
		else:
			room.apply_lights(room.saved_lighting)
			refresh())
	_estate["timer"] = _check(lights, "按虚拟时间定时", func(_value): _change_schedule())
	_estate["on"] = _spin(lights, "开灯时间", 18, func(_value): _change_schedule())
	_estate["off"] = _spin(lights, "关灯时间", 6, func(_value): _change_schedule())
	_status = Label.new()
	column.add_child(_status)
	if embedded == null:
		_button(column, "返回", func(): close_requested.emit())
	climate.landscape_status.connect(func(message: String): _status.text = message)
	visible = false
	refresh()


func _tab(parent: TabContainer, label: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = label
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	var pane := VBoxContainer.new()
	pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pane.add_theme_constant_override("separation", 18)
	scroll.add_child(pane)
	return pane


func _row(parent: Control, title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = title
	label.custom_minimum_size.x = 255
	row.add_child(label)
	parent.add_child(row)
	return row


func _choices(parent: Control, title: String, options: Dictionary, selected: Callable) -> OptionButton:
	var control := OptionButton.new()
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for id in options:
		control.add_item(options[id])
		control.set_item_metadata(control.item_count - 1, id)
	control.item_selected.connect(func(index):
		if not _syncing:
			selected.call(control.get_item_metadata(index)))
	_row(parent, title).add_child(control)
	return control


func _slider(parent: Control, title: String, low: float, high: float, step: float, changed: Callable) -> HSlider:
	var row := _row(parent, title)
	var range_control := HSlider.new()
	range_control.custom_minimum_size = Vector2(236, 38)
	range_control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	range_control.min_value = low
	range_control.max_value = high
	range_control.step = step
	row.add_child(range_control)
	var hint := Label.new()
	hint.custom_minimum_size.x = 112
	row.add_child(hint)
	range_control.value_changed.connect(func(value):
		hint.text = "%02d:%02d" % [int(value) / 60, int(value) % 60] if title == "当前时间" else str(value)
		if not _syncing:
			changed.call(value))
	return range_control


func _spin(parent: Control, title: String, start: float, changed: Callable) -> SpinBox:
	var control := SpinBox.new()
	control.min_value = 0
	control.max_value = 23.75
	control.step = 0.25
	control.value = start
	control.suffix = "时"
	control.value_changed.connect(func(value):
		if not _syncing:
			changed.call(value))
	_row(parent, title).add_child(control)
	return control


func _check(parent: Control, title: String, changed: Callable) -> CheckBox:
	var control := CheckBox.new()
	control.text = title
	control.toggled.connect(func(value):
		if not _syncing:
			changed.call(value))
	parent.add_child(control)
	return control


func _button(parent: Control, title: String, callback: Callable) -> void:
	var control := Button.new()
	control.text = title
	control.custom_minimum_size.y = 47
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	control.pressed.connect(callback)
	parent.add_child(control)


func _choose_landscape(id: String) -> void:
	_controls["scene"].disabled = true
	await climate.switch_landscape(id)
	_controls["scene"].disabled = false
	refresh()


func _change_light() -> void:
	if not _lamp_id.is_empty():
		room.set_light(_lamp_id, _estate["enabled"].button_pressed, _estate["level"].value / 100.0, int(_estate["kelvin"].value))


func _change_schedule() -> void:
	if _lamp_id.is_empty():
		return
	room.schedule_light(_lamp_id, _estate["timer"].button_pressed, _estate["on"].value, _estate["off"].value)
	room.evaluate_light_schedule(climate.minute)
	refresh()


func _apply_preset(id: String) -> void:
	room.preset_lighting(id)
	refresh()


func refresh() -> void:
	_syncing = true
	_controls["scene"].select(WorldClimate.LANDSCAPES.keys().find(climate.landscape_id))
	_controls["weather"].select(WorldClimate.WEATHER.keys().find(climate.weather_id))
	_controls["mode"].select(WorldClimate.MODES.keys().find(climate.time_mode))
	_controls["offline"].select(WorldClimate.OFFLINE.keys().find(climate.offline_mode))
	_controls["intensity"].value = climate.intensity * 100.0
	_controls["snow_size"].value = climate.snow_size * 100.0
	_controls["natural"].button_pressed = climate.natural_weather
	_controls["minute"].value = int(climate.minute)
	_controls["minute"].editable = climate.time_mode == "manual"
	_controls["rate"].value = climate.rate
	_controls["rate"].editable = climate.time_mode == "running"
	var options := LAMPS.duplicate()
	options.merge(room.placed_light_labels)
	for id in options.keys():
		var target := room._fixtures.get(id, {}).get("target") as Node3D
		if target == null or not target.is_visible_in_tree():
			options.erase(id)
	if not options.has(_lamp_id):
		_lamp_id = "" if options.is_empty() else options.keys()[0]
	var choices: OptionButton = _estate["fixture"]
	choices.clear()
	for id in options:
		choices.add_item(options[id])
		choices.set_item_metadata(choices.item_count - 1, id)
	choices.select(options.keys().find(_lamp_id))
	choices.disabled = options.is_empty()
	for key in ["enabled", "timer"]:
		_estate[key].disabled = options.is_empty()
	for key in ["level", "kelvin", "on", "off"]:
		_estate[key].editable = not options.is_empty()
	if options.is_empty():
		_syncing = false
		return
	var fixture: Dictionary = room.lights[_lamp_id]
	var timer: Dictionary = room.schedules.get(_lamp_id, {"enabled": false, "on": 18, "off": 6})
	_estate["enabled"].button_pressed = fixture["enabled"]
	_estate["level"].value = fixture["level"] * 100.0
	_estate["kelvin"].value = fixture["kelvin"]
	_estate["timer"].button_pressed = timer["enabled"]
	_estate["on"].value = timer["on"]
	_estate["off"].value = timer["off"]
	_syncing = false

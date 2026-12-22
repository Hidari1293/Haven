class_name HomeMenu
extends CanvasLayer

signal enter_room
signal exit_haven
signal save_now
signal restore_previous
signal export_backup
signal import_backup
signal choose_music
signal open_environment
signal settings_changed(values: Dictionary)

const INK := Color("f3e8d8")
const DIM := Color("c9b69c")

var _main: VBoxContainer
var _settings: VBoxContainer
var _history: VBoxContainer
var _feedback: Label
var _data_info: Label
var _settings_inputs: Dictionary = {}
var _loading_settings := false
var _root: Control
var _enter: Button
var _save_button: Button
var _restore_button: Button
var _music_button: Button


func _ready() -> void:
	layer = 10
	_root = Control.new()
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.theme = _theme()
	var shade := TextureRect.new()
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.27, 0.58, 1.0])
	gradient.colors = PackedColorArray([Color("161512f2"), Color("191613dd"), Color("17151342"), Color("1816130a")])
	var backdrop := GradientTexture2D.new()
	backdrop.gradient = gradient
	backdrop.width = 512
	backdrop.height = 8
	shade.texture = backdrop
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 136)
	margin.add_theme_constant_override("margin_top", 110)
	margin.add_theme_constant_override("margin_bottom", 90)
	_root.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	margin.custom_minimum_size.x = 655
	var inner := VBoxContainer.new()
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	inner.add_theme_constant_override("separation", 18)
	margin.add_child(inner)
	var title := Label.new()
	title.text = "栖 所"
	title.add_theme_font_size_override("font_size", 102)
	title.add_theme_color_override("font_color", INK)
	inner.add_child(title)
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 23
	inner.add_child(spacer)
	_main = _section(inner)
	_enter = _button(_main, "回家", func(): enter_room.emit(), true)
	_button(_main, "环境与灯光", func(): open_environment.emit())
	_button(_main, "设置", func(): _show_section(_settings))
	_button(_main, "存档", func(): _show_section(_history))
	_button(_main, "退出", func(): exit_haven.emit())
	_settings = _section(inner)
	_slider("fov", "视野", 56.0, 94.0, 1.0)
	_slider("sensitivity", "鼠标灵敏度", 0.3, 2.4, 0.05)
	_slider("bob", "行走镜头晃动", 0.0, 1.0, 0.05)
	_slider("music_level", "唱片音量", 0.0, 1.0, 0.05)
	_slider("city_level", "窗外环境音量", 0.0, 1.0, 0.05)
	var skip := CheckBox.new()
	skip.text = "启动时直接回家"
	skip.toggled.connect(func(_on: bool): _emit_settings())
	_settings_inputs["skip_intro"] = skip
	_settings.add_child(skip)
	_music_button = _button(_settings, "选择本地音乐…", func(): choose_music.emit())
	_button(_settings, "返回", func(): _show_section(_main))
	_history = _section(inner)
	_data_info = Label.new()
	_data_info.add_theme_color_override("font_color", DIM)
	_history.add_child(_data_info)
	_save_button = _button(_history, "保存当前状态", func(): save_now.emit(), true)
	_restore_button = _button(_history, "恢复上一份有效存档", func(): restore_previous.emit())
	_button(_history, "导出备份到文件夹…", func(): export_backup.emit())
	_button(_history, "从备份文件夹恢复…", func(): import_backup.emit())
	_button(_history, "返回", func(): _show_section(_main))
	_feedback = Label.new()
	_feedback.add_theme_color_override("font_color", DIM)
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback.custom_minimum_size.x = 460
	inner.add_child(_feedback)
	_show_section(_main)


func _section(parent: Control) -> VBoxContainer:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 14)
	section.custom_minimum_size.x = 455
	parent.add_child(section)
	return section


func _button(parent: Control, label: String, callback: Callable, primary := false) -> Button:
	var button := Button.new()
	button.text = label
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(390, 67)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(callback)
	if primary:
		button.add_theme_stylebox_override("normal", _button_style(Color("4f3b2aee"), Color("ae895f")))
	parent.add_child(button)
	return button


func _slider(key: String, label: String, minimum: float, maximum: float, step: float) -> void:
	var title := Label.new()
	title.text = label
	title.add_theme_color_override("font_color", INK)
	_settings.add_child(title)
	var slider := HSlider.new()
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = step
	slider.custom_minimum_size = Vector2(410, 32)
	slider.value_changed.connect(func(_value: float): _emit_settings())
	_settings.add_child(slider)
	_settings_inputs[key] = slider


func sync_settings(settings: Dictionary) -> void:
	_loading_settings = true
	for key in _settings_inputs:
		var control: Control = _settings_inputs[key]
		if control is CheckBox:
			control.button_pressed = settings[key]
		else:
			(control as HSlider).value = float(settings[key])
	_loading_settings = false


func _emit_settings() -> void:
	if _loading_settings:
		return
	var settings := {}
	for key in _settings_inputs:
		var control: Control = _settings_inputs[key]
		settings[key] = control.button_pressed if control is CheckBox else (control as HSlider).value
	settings_changed.emit(settings)


func status(message: String) -> void:
	_feedback.text = message


func show_start(generation: int, writable: bool) -> void:
	visible = true
	_data_info.text = "当前存档  %d" % generation if generation > 0 else "当前存档尚未保存"
	_save_button.disabled = not writable
	_restore_button.disabled = not writable or generation < 2
	_music_button.disabled = not writable
	_show_section(_main)
	_enter.grab_focus()


func _show_section(active: VBoxContainer) -> void:
	for section in [_main, _settings, _history]:
		if section != null:
			section.visible = section == active


func _theme() -> Theme:
	var style := Theme.new()
	var fonts := SystemFont.new()
	fonts.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Segoe UI"])
	style.default_font = fonts
	style.default_font_size = 26
	style.set_color("font_color", "Button", INK)
	style.set_color("font_hover_color", "Button", Color("fff1dd"))
	style.set_stylebox("normal", "Button", _button_style(Color("2a2420a8"), Color("665643")))
	style.set_stylebox("hover", "Button", _button_style(Color("44372bdc"), Color("b69876")))
	style.set_stylebox("pressed", "Button", _button_style(Color("634a35ee"), Color("e4b77f")))
	style.set_stylebox("focus", "Button", _button_style(Color(0, 0, 0, 0), Color("c49561")))
	style.set_stylebox("disabled", "Button", _button_style(Color("261f1b80"), Color("4c4235")))
	return style


func _button_style(background: Color, border: Color) -> StyleBoxFlat:
	var item := StyleBoxFlat.new()
	item.bg_color = background
	item.border_color = border
	item.set_border_width_all(1)
	item.set_corner_radius_all(5)
	item.content_margin_left = 27
	item.content_margin_right = 24
	return item

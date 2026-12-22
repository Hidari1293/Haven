extends Node

# All panes lie in one plane. One reduced-resolution view can serve both rooms.
# Exterior meshes and glazing use layer 2, so this pass never samples itself.
const WINDOW_Z := -3.015
var _buffer := SubViewport.new()
var _eye := Camera3D.new()
var _interior := Environment.new()
var _source: Environment
var _panes: Array[ShaderMaterial]
var _cooldown := 0.0


func setup(source: Environment, living: ShaderMaterial, bedroom: ShaderMaterial) -> void:
	_source = source
	_panes = [living, bedroom]
	process_priority = 100
	_buffer.name = "GlazingReflection"
	_buffer.disable_3d = false
	_buffer.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_buffer.positional_shadow_atlas_size = 0
	_buffer.size = Vector2i(768, 432)
	add_child(_buffer)
	_eye.cull_mask = 1 | 4 | 8
	_eye.far = 30.0
	_eye.near = 0.04
	_interior.background_mode = Environment.BG_COLOR
	_interior.background_color = Color.BLACK
	_interior.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_eye.environment = _interior
	_buffer.add_child(_eye)
	for pane in _panes:
		pane.set_shader_parameter("room_view", _buffer.get_texture())


func _process(delta: float) -> void:
	var source := get_viewport().get_camera_3d()
	if not source or source.projection != Camera3D.PROJECTION_PERSPECTIVE or get_window().mode == Window.MODE_MINIMIZED:
		return
	var view := source.global_transform
	# The window is behind the studio partition when facing the drum wall.
	if view.origin.x < -7.45 and view.basis.z.x > 0.55:
		return
	if view.basis.z.z < -0.90 or view.origin.z < WINDOW_Z:
		return
	var bounds := get_viewport().get_visible_rect().size
	if bounds.y < 1.0:
		return
	var height := mini(448, roundi(bounds.y * 0.5))
	var size := Vector2i(clampi(roundi(height * bounds.x / bounds.y), 2, 1280), maxi(2, height))
	view.origin.z = 2.0 * WINDOW_Z - view.origin.z
	view.basis.x.z *= -1.0
	view.basis.y.z *= -1.0
	view.basis.z.z *= -1.0
	view.basis.x = -view.basis.x
	_cooldown -= delta
	if _cooldown > 0.0 and _eye.transform.is_equal_approx(view) and _eye.fov == source.fov and _buffer.size == size:
		return
	# Still shots need occasional updates only for lamps and moving objects.
	_cooldown = 0.09
	_buffer.size = size
	_interior.ambient_light_color = _source.ambient_light_color
	_interior.ambient_light_energy = _source.ambient_light_energy
	_eye.transform = view
	_eye.fov = source.fov
	_eye.keep_aspect = source.keep_aspect
	_buffer.render_target_update_mode = SubViewport.UPDATE_ONCE

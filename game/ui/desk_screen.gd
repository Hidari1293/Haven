class_name DeskScreen
extends Node

const RESOLUTION := Vector2i(1600, 840)

var viewport: SubViewport
var camera: Camera3D
var _screen: MeshInstance3D
var _screen_size: Vector2
var _wallpaper: Material
var _surface: StandardMaterial3D
var _motion: Tween
var _last_pointer := Vector2.ZERO
var _inside := false
var _buttons := 0


func initialize(screen: MeshInstance3D) -> void:
	_screen = screen
	_screen_size = (screen.mesh as QuadMesh).size
	_wallpaper = screen.material_override
	viewport = SubViewport.new()
	viewport.name = "ComputerDisplay"
	viewport.size = RESOLUTION
	viewport.disable_3d = true
	viewport.gui_embed_subwindows = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(viewport)
	_surface = StandardMaterial3D.new()
	_surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_surface.albedo_texture = viewport.get_texture()
	camera = Camera3D.new()
	camera.name = "ComputerCamera"
	camera.fov = 48.0
	camera.near = 0.025
	add_child(camera)


func open(eye: Camera3D) -> void:
	if _motion != null:
		_motion.kill()
	var basis := _screen.global_basis.orthonormalized()
	var center := _screen.global_position
	var target := Transform3D(basis, center + basis.z * 0.67)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_screen.material_override = _surface
	camera.global_transform = eye.global_transform
	camera.fov = eye.fov
	camera.make_current()
	_motion = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_motion.tween_property(camera, "global_transform", target, 0.43)
	_motion.tween_property(camera, "fov", 48.0, 0.43)


func close(eye: Camera3D) -> void:
	if _motion != null:
		_motion.kill()
	if _inside:
		viewport.notify_mouse_exited()
	_inside = false
	_buttons = 0
	var focus := viewport.gui_get_focus_owner()
	if is_instance_valid(focus):
		focus.release_focus()
	_screen.material_override = _wallpaper
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	eye.make_current()


func screen_to_viewport(position: Vector2) -> Vector2:
	var start := _screen.to_local(camera.project_ray_origin(position))
	var direction := _screen.global_basis.inverse() * camera.project_ray_normal(position)
	var point: Variant = Plane(Vector3.BACK, 0.0).intersects_ray(start, direction)
	if point == null:
		return Vector2(-1, -1)
	return Vector2(0.5 + point.x / _screen_size.x, 0.5 - point.y / _screen_size.y) * Vector2(RESOLUTION)


func forward_event(event: InputEvent) -> void:
	if event is InputEventKey:
		viewport.push_input(event.duplicate(), true)
	elif event is InputEventMouse:
		_forward_mouse(event)


func _forward_mouse(event: InputEventMouse) -> void:
	var point := screen_to_viewport(event.position)
	var on_screen := Rect2(Vector2.ZERO, Vector2(RESOLUTION)).has_point(point)
	var previously_inside := _inside
	if on_screen and not _inside:
		viewport.notify_mouse_entered()
		_inside = true
	var drag_active := _buttons != 0
	if on_screen or drag_active:
		var local := event.duplicate() as InputEventMouse
		local.position = point
		local.global_position = point
		if local is InputEventMouseMotion:
			local.relative = point - _last_pointer if previously_inside or drag_active else Vector2.ZERO
		elif local is InputEventMouseButton and local.button_index <= MOUSE_BUTTON_MIDDLE:
			var mask: int = 1 << (local.button_index - 1)
			_buttons = _buttons | mask if local.pressed else _buttons & ~mask
		viewport.push_input(local, true)
	if not on_screen and _inside and _buttons == 0:
		viewport.notify_mouse_exited()
		_inside = false
	_last_pointer = point

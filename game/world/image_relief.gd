class_name ImageRelief
extends RefCounted


static func build(image: Image) -> MeshInstance3D:
	var pic := image.duplicate() as Image
	pic.clear_mipmaps()
	var fit := 56.0 / maxi(pic.get_width(), pic.get_height())
	pic.resize(maxi(1, roundi(pic.get_width() * fit)), maxi(1, roundi(pic.get_height() * fit)), Image.INTERPOLATE_BILINEAR)
	var size := pic.get_size()
	var background := _background(pic)
	var used := Rect2i()
	var pixels := {}
	for y in range(size.y):
		for x in range(size.x):
			var point := Vector2i(x, y)
			var ink := pic.get_pixelv(point)
			if ink.a >= 0.45 and not background.has(point):
				pixels[point] = ink
				used = Rect2i(point, Vector2i.ONE) if used.size == Vector2i.ZERO else used.merge(Rect2i(point, Vector2i.ONE))
	if pixels.is_empty():
		return null
	var step := 0.20 / maxi(used.size.x, used.size.y)
	var depth := minf(0.04, maxf(0.013, used.size.x * step * 0.22))
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pixel: Vector2i in pixels:
		var left := (pixel.x - used.position.x - used.size.x * 0.5) * step
		var bottom := (used.end.y - pixel.y - 1) * step
		var a := Vector3(left, bottom, depth * 0.5)
		var b := a + Vector3.RIGHT * step
		var c := b + Vector3.UP * step
		var d := a + Vector3.UP * step
		var back := Vector3.BACK * -depth
		var ink: Color = pixels[pixel]
		_quad(mesh, a, d, c, b, Vector3.BACK, ink)
		_quad(mesh, a + back, b + back, c + back, d + back, Vector3.FORWARD, ink.darkened(0.17))
		var edge := ink.darkened(0.29)
		if not pixels.has(pixel + Vector2i.LEFT):
			_quad(mesh, a, a + back, d + back, d, Vector3.LEFT, edge)
		if not pixels.has(pixel + Vector2i.RIGHT):
			_quad(mesh, b, c, c + back, b + back, Vector3.RIGHT, edge)
		if not pixels.has(pixel + Vector2i.UP):
			_quad(mesh, d, d + back, c + back, c, Vector3.UP, edge)
		if not pixels.has(pixel + Vector2i.DOWN):
			_quad(mesh, a, b, b + back, a + back, Vector3.DOWN, edge)
	var surface := HavenGeometry.surface(Color.WHITE, 0.8)
	surface.vertex_color_use_as_albedo = true
	surface.vertex_color_is_srgb = true
	mesh.set_material(surface)
	var model := MeshInstance3D.new()
	model.mesh = mesh.commit()
	return model


static func _quad(mesh: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, tint: Color) -> void:
	for vertex: Vector3 in [a, b, c, a, c, d]:
		mesh.set_color(Color(tint, 1.0))
		mesh.set_normal(normal)
		mesh.add_vertex(vertex)


static func _background(pic: Image) -> Dictionary:
	if pic.detect_alpha() != Image.ALPHA_NONE:
		return {}
	var last := pic.get_size() - Vector2i.ONE
	var bounds := Rect2i(Vector2i.ZERO, pic.get_size())
	var tint := pic.get_pixel(0, 0)
	var queue: Array[Vector2i] = [Vector2i.ZERO, Vector2i(last.x, 0), Vector2i(0, last.y), last]
	for corner in queue:
		if not _near(pic.get_pixelv(corner), tint):
			return {}
	var removed := {}
	var index := 0
	while index < queue.size():
		var point := queue[index]
		index += 1
		if not bounds.has_point(point) or removed.has(point) or not _near(pic.get_pixelv(point), tint):
			continue
		removed[point] = true
		for direction: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			queue.append(point + direction)
	return removed if removed.size() < pic.get_width() * pic.get_height() * 0.96 else {}


static func _near(a: Color, b: Color) -> bool:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length_squared() < 0.028

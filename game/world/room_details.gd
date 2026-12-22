extends RefCounted

const Foliage := preload("res://world/indoor_foliage.gd")

var _oak: ShaderMaterial
var _brass := HavenGeometry.surface(Color("bd8f5c"), 0.33, 0.63)
var _ink := HavenGeometry.surface(Color("2d2b29"), 0.52, 0.18)


func furnish(room: PrototypeRoom) -> void:
	_oak = room._finish(Color("77513b"), 1, 0.53)
	var upper := room.get_node("Ceiling") as Node3D
	var walnut := room._finish(Color("624638"), 1, 0.69)
	# Ceiling details hide with the ceiling in the overhead layout editor.
	for x: float in [-5.79, 5.79]:
		HavenGeometry.box(upper, "Shadow gap", Vector3(x, -0.142, 0), Vector3(0.55, 0.067, 10.0), _ink)
		HavenGeometry.box(upper, "Window soffit", Vector3(x, -0.219, 0), Vector3(0.52, 0.098, 10.0), walnut)
		HavenGeometry.box(upper, "Bronze inlay", Vector3(x - signf(x) * 0.23, -0.271, 0), Vector3(0.015, 0.009, 10.0), _brass)
	for x: float in [-4.98, 4.98]:
		HavenGeometry.box(upper, "Light track", Vector3(x, -0.137, 0.1), Vector3(0.047, 0.054, 8.8), _ink)
		for z: float in [-3.68, -1.40, 0.96, 3.55]:
			FurnitureCatalog._round(upper, "Track housing", Vector3(x, -0.229, z), 0.057, 0.057, 0.137, _ink)
			FurnitureCatalog._round(upper, "Inset bezel", Vector3(x, -0.30, z), 0.052, 0.052, 0.012, _brass)
	for i in range(6):
		HavenGeometry.box(upper, "Walnut slat", Vector3(0, -0.154, -4.77 + 0.085 * i), Vector3(11.1, 0.079, 0.057), walnut)
	HavenGeometry.box(room, "Curtain pelmet", Vector3(-1.2, 3.162, -2.667), Vector3(12.07, 0.166, 0.065), _oak)
	HavenGeometry.box(room, "Pelmet reveal", Vector3(-1.2, 3.083, -2.646), Vector3(12.04, 0.012, 0.028), _ink)
	_desk_niche(room, walnut)
	_music_wall(room)
	Foliage.new(732).vine(room.bookcase, Vector3(0.054, 2.467, -0.64), 0.263, 0.89, -PI / 2.0)
	var library := room.reading_corner.get_node("CornerLibrary") as Node3D
	Foliage.new(781).vine(library, Vector3(-0.59, 2.29, -0.038), 0.20, 0.68, 0.0)
	var coffee := room.reading_corner.get_node("CornerCoffeeBar") as Node3D
	_shelf_light(room, coffee, Vector3(-0.075, ReadingCorner.COFFEE_LOWER_SHELF - 0.030, -0.046), 1.14, "bar", "咖啡角层板灯")
	_shelf_light(room, library, Vector3(0.0, 1.975, -0.175), 1.66, "library", "阅读区层板灯")
	for x: float in [-3.50, -2.46]:
		HavenGeometry.box(room, "Door surround", Vector3(x, 1.13, 6.949), Vector3(0.067, 2.26, 0.079), _oak)
	HavenGeometry.box(room, "Entry lintel", Vector3(-2.98, 2.26, 6.949), Vector3(1.11, 0.064, 0.079), _oak)
	HavenGeometry.box(room, "Lock plate", Vector3(-2.61, 1.02, 6.962), Vector3(0.055, 0.178, 0.026), _brass)
	HavenGeometry.box(room, "Door inset", Vector3(-2.98, 1.22, 6.965), Vector3(0.63, 1.57, 0.026), walnut)


func _shelf_light(room: PrototypeRoom, host: Node3D, origin: Vector3, width: float, id: String, label: String) -> void:
	var strip := HavenGeometry.box(host, "Shelf diffuser", origin, Vector3(width, 0.012, 0.021), _brass) as MeshInstance3D
	var light := OmniLight3D.new()
	light.position = origin + Vector3(0, -0.18, -0.115)
	light.light_energy = 0.26
	light.light_specular = 0.22
	light.omni_range = 1.46
	host.add_child(light)
	var button := StaticBody3D.new()
	button.position = origin + Vector3(width * 0.41, -0.028, -0.025)
	button.collision_layer = 2
	button.collision_mask = 0
	host.add_child(button)
	HavenGeometry.add_collision(button, Vector3.ZERO, Vector3(0.21, 0.15, 0.17))
	FurnitureCatalog._round(button, "Dimmer", Vector3.UP * 0.014, 0.018, 0.018, 0.034, _brass)
	room.register_placed_light(id, light, strip, button, label)
	room.placed_light_labels[id] = label


func _desk_niche(room: PrototypeRoom, walnut: Material) -> void:
	var niche := Node3D.new()
	room.add_child(niche)
	niche.name = "Study alcove"
	niche.position = Vector3(4.843, 0, -1.12)
	niche.rotation.y = PI / 2.0
	HavenGeometry.box(niche, "Veneered panel", Vector3(0, 1.61, -0.005), Vector3(3.41, 3.16, 0.021), walnut)
	for i in range(18):
		HavenGeometry.box(niche, "Oak reveal", Vector3(-1.67 + i * 0.193, 1.62, -0.02), Vector3(0.008, 3.16, 0.009), _ink)
	for i in range(2):
		var y := 2.02 + 0.52 * i
		HavenGeometry.box(niche, "Floating oak shelf", Vector3(0.12, y, -0.14), Vector3(2.56, 0.051, 0.269), _oak)
		for x: float in [-0.78, 0.99]:
			HavenGeometry.box(niche, "Shelf bracket", Vector3(x, y + 0.113, -0.047), Vector3(0.032, 0.213, 0.032), _brass)
	_shelf_light(room, niche, Vector3(0.12, 1.986, -0.25), 2.46, "study", "书桌壁灯")
	var colors := ["6a4437", "b59060", "574637", "405156", "97482e", "baab8b", "74735e"]
	for row in range(2):
		var x := -0.91 if row == 0 else 0.15
		for book in range(12):
			var height := 0.19 + 0.014 * ((book * 3 + row) % 7)
			var width := 0.027 + 0.008 * ((book * 5 + row) % 6)
			var binding := HavenGeometry.surface(Color(colors[(book + 4 * row) % colors.size()]))
			var y := 2.046 + 0.52 * row
			HavenGeometry.box(niche, "Clothbound journal", Vector3(x, y + height * 0.5, -0.138), Vector3(width, height, 0.185), binding)
			HavenGeometry.box(niche, "Spine foil", Vector3(x, y + height * 0.75, -0.231), Vector3(width * 0.70, 0.007, 0.003), _brass)
			x += width + 0.005
	for j in range(3):
		var r := 0.079 - 0.012 * j
		var x := 0.02 + j * 0.19
		FurnitureCatalog._round(niche, "Celadon vessel", Vector3(x, 2.146, -0.17), 0.036, r, 0.20, room._finish(Color("738475"), 3, 0.31))
		FurnitureCatalog._round(niche, "Celadon neck", Vector3(x, 2.262, -0.17), 0.036, 0.035, 0.056, _brass)
	Foliage.new(77).vine(niche, Vector3(-0.88, 2.566, -0.15), 0.185, 0.76, 0.0)
	Foliage.new(105).vine(niche, Vector3(1.02, 2.047, -0.15), 0.166, 0.22, 0.0)
	_print(niche, Vector3(-0.29, 2.791, -0.081), Vector2(0.56, 0.46), 0)
	_print(niche, Vector3(0.73, 2.20, -0.093), Vector2(0.24, 0.31), 1)


func _music_wall(room: PrototypeRoom) -> void:
	var wall := Node3D.new()
	room.add_child(wall)
	wall.name = "Listening gallery"
	wall.position = Vector3(-10.55, 0, 0.52)
	wall.rotation.y = PI
	for i in range(3):
		_print(wall, Vector3(-0.92 + i * 0.92, 1.87, -0.025), Vector2(0.74, 1.02), i)
	var picture_light := HavenGeometry.box(wall, "Gallery line", Vector3(0, 2.57, -0.22), Vector3(2.57, 0.017, 0.036), _brass) as MeshInstance3D
	HavenGeometry.box(wall, "Gallery hood", Vector3(0, 2.60, -0.209), Vector3(2.64, 0.046, 0.082), _ink)
	for x: float in [-0.92, 0.92]:
		HavenGeometry.box(wall, "Picture bracket", Vector3(x, 2.60, -0.103), Vector3(0.028, 0.031, 0.213), _brass)
	var key := OmniLight3D.new()
	key.position = Vector3(0, 2.27, -0.61)
	key.light_energy = 0.37
	key.omni_range = 3.15
	key.light_specular = 0.26
	wall.add_child(key)
	var switch := room._interaction("GallerySwitch", Vector3(-7.17, 1.23, 2.59), Vector3(0.16, 0.23, 0.18))
	HavenGeometry.box(switch, "Wall switch", Vector3.ZERO, Vector3(0.035, 0.12, 0.08), _brass)
	room.register_placed_light("gallery", key, picture_light, switch, "音乐室画灯")
	room.placed_light_labels["gallery"] = "音乐室画灯"


func _print(host: Node3D, point: Vector3, size: Vector2, variant: int) -> void:
	HavenGeometry.box(host, "Recessed frame", point, Vector3(size.x, size.y, 0.037), _ink)
	HavenGeometry.box(host, "Cotton mat", point + Vector3.FORWARD * 0.021, Vector3(size.x * 0.94, size.y * 0.96, 0.008), HavenGeometry.surface(Color("e1d8bd")))
	var pigment := ShaderMaterial.new()
	pigment.shader = preload("res://assets/materials/woodcut.gdshader")
	pigment.set_shader_parameter("plate", variant)
	var sheet := QuadMesh.new()
	sheet.size = size * 0.81
	sheet.material = pigment
	var print_mesh := MeshInstance3D.new()
	print_mesh.mesh = sheet
	print_mesh.rotation.y = PI
	HavenGeometry.mount(host, "Woodblock print", point + Vector3.FORWARD * 0.027, print_mesh, Vector3.ZERO)

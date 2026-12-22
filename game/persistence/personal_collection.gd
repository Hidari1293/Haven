class_name PersonalCollection
extends RefCounted

const FORMATS := {"txt": "book", "ogv": "video", "glb": "model", "mp3": "music", "ogg": "music", "wav": "music"}
const LIMITS := {"book": 1024 * 1024, "video": 64 * 1024 * 1024, "model": 12 * 1024 * 1024, "music": 32 * 1024 * 1024}
const MAX_ITEMS := 60

var profile := ""
var writable := false
var entries: Dictionary = {}


func restore(saved: Dictionary) -> void:
	entries.clear()
	for id in saved:
		if entries.size() == MAX_ITEMS:
			break
		var item: Variant = saved[id]
		if id is String and id.length() == 64 and id.is_valid_hex_number(false) and item is Dictionary:
			if item.get("format") is String and FORMATS.has(item["format"]) and item.get("name") is String:
				entries[id] = {"format": item["format"], "name": item["name"].left(96)}


func import_file(source: String) -> Dictionary:
	var format := source.get_extension().to_lower()
	var kind: String = FORMATS.get(format, "")
	if kind.is_empty():
		return {"error": "请选择 UTF-8 TXT、OGV、GLB、MP3、OGG 或 WAV。"}
	if not writable:
		return {"error": "当前存档不可写。"}
	var bytes := _read(source, LIMITS[kind])
	if bytes.is_empty() or not _valid_contents(bytes, format):
		return {"error": "文件损坏、格式不匹配或超出导入预算。"}
	var digest := HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	digest.update(bytes)
	var id := digest.finish().hex_encode()
	if entries.has(id):
		return {"id": id}
	if entries.size() >= MAX_ITEMS:
		return {"error": "收藏已达到 60 件。"}
	var directory := profile.path_join("collection")
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		return {"error": "无法创建本地收藏目录。"}
	var path := directory.path_join(id + "." + format)
	if not FileAccess.file_exists(path):
		var pending := path + ".pending"
		var file := FileAccess.open(pending, FileAccess.WRITE)
		if file == null:
			return {"error": "无法写入收藏。"}
		file.store_buffer(bytes)
		file.close()
		if FileAccess.get_sha256(pending) != id or DirAccess.rename_absolute(pending, path) != OK:
			return {"error": "未能保存收藏。"}
	if FileAccess.get_sha256(path) != id:
		return {"error": "本地收藏文件校验失败。"}
	entries[id] = {"format": format, "name": source.get_file().get_basename().left(96)}
	return {"id": id}


func kind(id: String) -> String:
	return FORMATS.get(entries.get(id, {}).get("format"), "")


func file_path(id: String) -> String:
	if not entries.has(id):
		return ""
	var path := profile.path_join("collection").path_join(id + "." + entries[id]["format"])
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > LIMITS[kind(id)] or FileAccess.get_sha256(path) != id:
		return ""
	return path


func book(id: String) -> String:
	return _read(file_path(id), LIMITS["book"]).get_string_from_utf8().trim_prefix("\ufeff")


func model(id: String) -> Node3D:
	return _model(_read(file_path(id), LIMITS["model"]))


func _read(path: String, maximum: int) -> PackedByteArray:
	var file := FileAccess.open(path, FileAccess.READ) if not path.is_empty() else null
	if file == null or file.get_length() <= 0 or file.get_length() > maximum:
		return PackedByteArray()
	return file.get_buffer(file.get_length())


func _valid_contents(bytes: PackedByteArray, format: String) -> bool:
	match FORMATS[format]:
		"book":
			return not bytes.has(0) and bytes.get_string_from_utf8().to_utf8_buffer() == bytes
		"video":
			return _video_header_ok(bytes)
		"music":
			var stream := HomeAudio.decode_record(bytes, format)
			return stream != null and stream.get_length() > 0.01
		"model":
			var scene := _model(bytes)
			if scene != null:
				scene.free()
				return true
	return false


func _video_header_ok(bytes: PackedByteArray) -> bool:
	if bytes.size() < 70 or bytes.slice(0, 4).get_string_from_ascii() != "OggS":
		return false
	var offset := 27 + int(bytes[26])
	if bytes[26] < 1 or bytes[27] < 42 or offset + 42 > bytes.size():
		return false
	if bytes.slice(offset, offset + 7).hex_encode() != "807468656f7261":
		return false
	var width := (int(bytes[offset + 10]) << 8 | int(bytes[offset + 11])) * 16
	var height := (int(bytes[offset + 12]) << 8 | int(bytes[offset + 13])) * 16
	return width > 0 and width <= 1920 and height > 0 and height <= 1088


func _model(bytes: PackedByteArray) -> Node3D:
	if bytes.size() < 28 or bytes.decode_u32(0) != 0x46546c67 or bytes.decode_u32(4) != 2 or bytes.decode_u32(8) != bytes.size():
		return null
	var end := 20 + bytes.decode_u32(12)
	if end > bytes.size() or end > 512 * 1024 or bytes.decode_u32(16) != 0x4e4f534a:
		return null
	var data: Variant = JSON.parse_string(bytes.slice(20, end).get_string_from_utf8())
	if not data is Dictionary or data.has("animations") or data.has("skins") or data.has("extensionsUsed"):
		return null
	for key in ["nodes", "buffers", "bufferViews", "accessors", "meshes", "images", "materials", "textures"]:
		var list: Variant = data.get(key, [])
		if not list is Array or list.size() > 64:
			return null
		for entry in list:
			if not entry is Dictionary or entry.has("uri") or entry.has("extensions"):
				return null
	var elements := 0
	for accessor in data.get("accessors", []):
		if accessor.has("sparse") or not accessor.get("count") is float or accessor["count"] < 0 or accessor["count"] > 75000:
			return null
		elements += int(accessor["count"])
	if elements > 150000:
		return null
	if not _nodes_ok(data) or not _embedded_images_ok(bytes, end, data):
		return null
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	if document.append_from_buffer(bytes, "", state) != OK:
		return null
	var scene := document.generate_scene(state)
	if scene == null:
		return null
	var bounds := AABB()
	var meshes := scene.find_children("*", "MeshInstance3D", true, false)
	if scene is MeshInstance3D:
		meshes.append(scene)
	for mesh: MeshInstance3D in meshes:
		var transform := Transform3D.IDENTITY
		var node: Node3D = mesh
		while node != null:
			transform = node.transform * transform
			node = node.get_parent() as Node3D
		var box := transform * mesh.get_aabb()
		bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
	var longest := bounds.size[bounds.size.max_axis_index()]
	if not bounds.position.is_finite() or not is_finite(longest) or longest <= 0.00001:
		scene.free()
		return null
	var wrapper := Node3D.new()
	var factor := 0.22 / longest
	scene.position = (scene.position - Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)) * factor
	scene.scale *= factor
	wrapper.add_child(scene)
	return wrapper


func _nodes_ok(data: Dictionary) -> bool:
	var nodes: Array = data.get("nodes", [])
	var parents := {}
	var scenes: Variant = data.get("scenes", [])
	if not scenes is Array or scenes.size() != 1 or not scenes[0] is Dictionary:
		return false
	for index in range(nodes.size()):
		var children: Variant = nodes[index].get("children", [])
		if not children is Array or children.size() > nodes.size():
			return false
		for child in children:
			if not child is float or int(child) not in range(nodes.size()) or parents.has(int(child)):
				return false
			parents[int(child)] = index
	var roots: Variant = scenes[0].get("nodes", [])
	if not roots is Array or roots.size() > nodes.size():
		return false
	var seen := {}
	for root in roots:
		if not root is float or int(root) not in range(nodes.size()) or parents.has(int(root)) or seen.has(int(root)):
			return false
		seen[int(root)] = true
	for index in range(nodes.size()):
		var current := index
		for hop in range(nodes.size()):
			if not parents.has(current):
				break
			current = parents[current]
		if not seen.has(current):
			return false
	return true


func _embedded_images_ok(bytes: PackedByteArray, header_end: int, data: Dictionary) -> bool:
	var images: Array = data.get("images", [])
	if images.size() > 8:
		return false
	var views: Array = data.get("bufferViews", [])
	var headers := PhotoLibrary.new()
	for image in images:
		var index: Variant = image.get("bufferView")
		if not index is float or int(index) not in range(views.size()):
			return false
		var view: Dictionary = views[int(index)]
		var length: Variant = view.get("byteLength")
		var offset: Variant = view.get("byteOffset", 0)
		var format: String = {"image/png": "png", "image/jpeg": "jpg"}.get(image.get("mimeType"), "")
		if not (length is int or length is float) or not (offset is int or offset is float) or format.is_empty():
			return false
		if length < 12 or length > bytes.size() or offset < 0 or offset > bytes.size():
			return false
		var start := header_end + 8 + int(offset)
		var end := start + int(length)
		if end > bytes.size():
			return false
		var dimensions := headers._dimensions(bytes.slice(start, end), format)
		if dimensions.x < 1 or dimensions.y < 1 or dimensions.x > 1024 or dimensions.y > 1024:
			return false
	return true

class_name PhotoLibrary
extends RefCounted

const MAX_BYTES := 12 * 1024 * 1024
const MAX_PHOTOS := 60

var _folder := ""
var _writable := false
var _entries: Dictionary = {}
var _textures: Dictionary[String, Texture2D] = {}


func initialize(profile: String, writable: bool) -> void:
	_folder = profile.path_join("photos")
	_writable = writable


func snapshot() -> Dictionary:
	return _entries.duplicate(true)


func restore(entries: Dictionary) -> void:
	_entries.clear()
	_textures.clear()
	for id in entries:
		if _entries.size() >= MAX_PHOTOS:
			break
		var item: Variant = entries[id]
		if typeof(id) == TYPE_STRING and id.length() == 64 and id.is_valid_hex_number(false) and item is Dictionary and item.get("format") in ["png", "jpg"] and item.get("name") is String and item.get("imported") is String:
			_entries[id] = {"format": item["format"], "name": item["name"].left(96), "imported": item["imported"].left(24)}


func contains(id: String) -> bool:
	return _entries.has(id)


func import_photo(path: String) -> Dictionary:
	if not _writable:
		return {"error": "当前存档不可写。"}
	var format := path.get_extension().to_lower()
	if format == "jpeg":
		format = "jpg"
	if format not in ["png", "jpg"]:
		return {"error": "请选择 PNG 或 JPEG 照片。"}
	var bytes := _read(path)
	var image := _decode(bytes, format)
	if image == null:
		return {"error": "无法读取照片。请选择不超过 12 MiB、边长不超过 4096 像素的 PNG 或 JPEG。"}
	var id := _digest(bytes)
	if not _entries.has(id) and _entries.size() >= MAX_PHOTOS:
		return {"error": "当前照片收藏已达到 60 张。"}
	if DirAccess.make_dir_recursive_absolute(_folder) != OK:
		return {"error": "无法创建本地照片目录。"}
	var target := _location(id, format)
	if not FileAccess.file_exists(target):
		var pending := target + ".pending"
		var output := FileAccess.open(pending, FileAccess.WRITE)
		if output == null:
			return {"error": "无法写入照片。"}
		output.store_buffer(bytes)
		output.close()
		if FileAccess.get_sha256(pending) != id or DirAccess.rename_absolute(pending, target) != OK:
			return {"error": "无法保存照片。"}
	elif FileAccess.get_sha256(target) != id:
		return {"error": "本地照片文件校验失败。"}
	if not _entries.has(id):
		_entries[id] = {"name": path.get_file().get_basename().left(96), "format": format, "imported": Time.get_date_string_from_system()}
	return {"id": id}


func texture(id: String) -> Texture2D:
	if _textures.has(id):
		return _textures[id]
	if not _entries.has(id):
		return null
	var format: String = _entries[id]["format"]
	var bytes := _read(_location(id, format))
	if bytes.is_empty() or _digest(bytes) != id:
		return null
	var image := _decode(bytes, format)
	if image == null:
		return null
	var longest := maxi(image.get_width(), image.get_height())
	if longest > 1024:
		image.resize(maxi(1, roundi(image.get_width() * 1024.0 / longest)), maxi(1, roundi(image.get_height() * 1024.0 / longest)), Image.INTERPOLATE_LANCZOS)
	image.generate_mipmaps()
	var view := ImageTexture.create_from_image(image)
	if _textures.size() >= 12:
		_textures.erase(_textures.keys()[0])
	_textures[id] = view
	return view


func _location(id: String, format: String) -> String:
	return _folder.path_join(id + "." + format)


func _read(path: String) -> PackedByteArray:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > MAX_BYTES:
		return PackedByteArray()
	return file.get_buffer(file.get_length())


func _decode(bytes: PackedByteArray, format: String) -> Image:
	var dimensions := _dimensions(bytes, format)
	if dimensions.x <= 0 or dimensions.y <= 0 or dimensions.x > 4096 or dimensions.y > 4096:
		return null
	var image := Image.new()
	var error := image.load_png_from_buffer(bytes) if format == "png" else image.load_jpg_from_buffer(bytes)
	return image if error == OK and image.get_size() == dimensions else null


func _dimensions(bytes: PackedByteArray, format: String) -> Vector2i:
	if format == "png" and bytes.size() >= 24 and bytes.slice(0, 8).hex_encode() == "89504e470d0a1a0a" and bytes.slice(12, 16).get_string_from_ascii() == "IHDR":
		return Vector2i((_word(bytes, 16) << 16) | _word(bytes, 18), (_word(bytes, 20) << 16) | _word(bytes, 22))
	if format != "jpg" or bytes.size() < 11 or _word(bytes, 0) != 0xffd8:
		return Vector2i.ZERO
	var cursor := 2
	while cursor + 4 < bytes.size() and bytes[cursor] == 0xff:
		var marker := bytes[cursor + 1]
		if marker == 0xff:
			cursor += 1
			continue
		var length := _word(bytes, cursor + 2)
		if length < 2 or cursor + 2 + length > bytes.size() or marker == 0xda or marker == 0xd9:
			break
		if marker in [0xc0, 0xc1, 0xc2] and length >= 8:
			return Vector2i(_word(bytes, cursor + 7), _word(bytes, cursor + 5))
		cursor += 2 + length
	return Vector2i.ZERO


func _word(bytes: PackedByteArray, offset: int) -> int:
	return (bytes[offset] << 8) | bytes[offset + 1]


func _digest(bytes: PackedByteArray) -> String:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(bytes)
	return hash.finish().hex_encode()

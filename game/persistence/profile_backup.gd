class_name ProfileBackup
extends RefCounted

const MANIFEST := "haven-backup.json"
const COLLECTIONS := {"photos": ["png", "jpg"], "media": ["wav", "mp3", "ogg"], "collection": ["wav", "mp3", "ogg", "ogv", "glb", "txt"]}
const MAX_FILES := 500
const MAX_MEDIA_BYTES := 80 * 1024 * 1024


static func export_to(store: WorldStore, state: Dictionary, directory: String) -> Dictionary:
	if not directory.is_absolute_path() or not DirAccess.dir_exists_absolute(directory):
		return {"error": "请选择已存在的备份目录。"}
	var label := "Haven-" + Time.get_datetime_string_from_system().replace(":", "-") + "-%06d" % (Time.get_ticks_usec() % 1000000)
	var target := directory.path_join(label)
	if DirAccess.make_dir_absolute(target) != OK:
		return {"error": "无法创建备份文件夹。"}
	var files := PackedStringArray()
	for collection: String in COLLECTIONS:
		var folder := store.root.path_join(collection)
		if not DirAccess.dir_exists_absolute(folder):
			continue
		for filename: String in DirAccess.get_files_at(folder):
			var relative := collection.path_join(filename)
			if not _valid_media(relative):
				continue
			if files.size() == MAX_FILES or not _copy_media(store.root, target, relative):
				return {"error": "备份中断。请检查磁盘空间与媒体完整性。"}
			files.append(relative)
	var body := JSON.stringify(state)
	var data := {"schema": WorldStore.SCHEMA, "generation": 1, "body": body, "sha256": body.sha256_text(), "media": files}
	var output := FileAccess.open(target.path_join(MANIFEST + ".pending"), FileAccess.WRITE)
	if output == null:
		return {"error": "无法写入备份清单。"}
	output.store_string(JSON.stringify(data))
	output.close()
	if DirAccess.rename_absolute(target.path_join(MANIFEST + ".pending"), target.path_join(MANIFEST)) != OK:
		return {"error": "无法完成备份。"}
	return {"name": label, "folder": target}


static func restore_from(store: WorldStore, directory: String) -> Dictionary:
	if not store.writable:
		return {"error": "当前存档不可写。"}
	var manifest := store._read_envelope(directory.path_join(MANIFEST))
	var state := store._decode_state(manifest, 1)
	var media: Variant = manifest.get("media")
	if state.is_empty() or not state.get("environment") is Dictionary or not media is Array or media.size() > MAX_FILES:
		return {"error": "备份清单无效或版本不受支持。"}
	for path: Variant in media:
		if not path is String or not _valid_media(path) or not _check_media(directory.path_join(path)):
			return {"error": "备份中的媒体缺失或损坏。"}
	var record: String = state.get("record_file", "")
	if not record.is_empty() and not media.has("media/" + record):
		return {"error": "备份缺少当前唱片。"}
	for collection: String in ["photo_library", "personal_collection"]:
		for id in state.get(collection, {}):
			var entry: Variant = state[collection][id]
			if not id is String or not entry is Dictionary or not entry.get("format") is String:
				return {"error": "备份中的收藏索引无效。"}
			var folder := "photos/" if collection == "photo_library" else "collection/"
			if not media.has(folder + id + "." + entry.format):
				return {"error": "备份中的收藏文件不完整。"}
	for path: String in media:
		if not _copy_media(directory, store.root, path):
			return {"error": "无法恢复媒体。请检查可用空间。"}
	return {"state": state}


static func _valid_media(relative: String) -> bool:
	var parts := relative.split("/")
	if parts.size() != 2 or not COLLECTIONS.has(parts[0]):
		return false
	var file := parts[1]
	var name := file.get_basename()
	return file == file.get_file() and name.length() == 64 and name.is_valid_hex_number(false) and file.get_extension() in COLLECTIONS[parts[0]]


static func _check_media(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	return file != null and file.get_length() > 0 and file.get_length() <= MAX_MEDIA_BYTES and FileAccess.get_sha256(path) == path.get_file().get_basename()


static func _copy_media(source: String, target: String, relative: String) -> bool:
	var destination := target.path_join(relative)
	if FileAccess.file_exists(destination):
		return _check_media(destination)
	if DirAccess.make_dir_recursive_absolute(destination.get_base_dir()) != OK or not _check_media(source.path_join(relative)):
		return false
	var stage := destination + ".backup-pending"
	if DirAccess.copy_absolute(source.path_join(relative), stage) != OK:
		return false
	if FileAccess.get_sha256(stage) != destination.get_file().get_basename():
		return false
	return DirAccess.rename_absolute(stage, destination) == OK

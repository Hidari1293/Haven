class_name WorldStore
extends RefCounted

const SCHEMA := 3
const PREFIX := "world-"
const SUFFIX := ".json"
const MAX_BYTES := 512 * 1024

var root: String
var writable := false
var issue := ""
var generation := 0
var recovered := false


func _init(data_root: String) -> void:
	root = data_root.simplify_path()


func open() -> void:
	if not root.is_absolute_path() or root.begins_with("res://") or root.begins_with("user://"):
		issue = "The profile requires an absolute filesystem path."
		return
	if DirAccess.make_dir_recursive_absolute(root) != OK:
		issue = "The profile directory could not be opened."
		return
	writable = _claim_writer()
	if not writable:
		issue = "This profile cannot be opened for writing."


func close() -> void:
	if writable:
		DirAccess.remove_absolute(_lock_path().path_join("pid.txt"))
		DirAccess.remove_absolute(_lock_path())
		writable = false


func _lock_path() -> String:
	return root.path_join("writer.lock")


func _claim_writer() -> bool:
	if DirAccess.make_dir_absolute(_lock_path()) == OK:
		return _record_owner()
	var recovery_lock := root.path_join("recovery.lock")
	if DirAccess.make_dir_absolute(recovery_lock) != OK:
		return false
	var owner := FileAccess.get_file_as_string(_lock_path().path_join("pid.txt")).strip_edges()
	if owner.is_valid_int() and owner.to_int() > 0 and not OS.is_process_running(owner.to_int()):
		var abandoned := root.path_join("writer-stale-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()])
		DirAccess.rename_absolute(_lock_path(), abandoned)
	DirAccess.remove_absolute(recovery_lock)
	return DirAccess.make_dir_absolute(_lock_path()) == OK and _record_owner()


func _record_owner() -> bool:
	var owner_path := _lock_path().path_join("pid.txt")
	var owner := FileAccess.open(owner_path, FileAccess.WRITE)
	if owner == null:
		DirAccess.remove_absolute(_lock_path())
		return false
	owner.store_string(str(OS.get_process_id()))
	owner.flush()
	var error := owner.get_error()
	owner.close()
	if error != OK:
		DirAccess.remove_absolute(owner_path)
		DirAccess.remove_absolute(_lock_path())
	return error == OK


func load_latest() -> Dictionary:
	var versions := _generations()
	if not versions.is_empty():
		generation = versions[0]
	for number in versions:
		var envelope := _read_envelope(_snapshot_path(number))
		var schema: Variant = envelope.get("schema")
		if number == envelope.get("generation") and _finite_number(schema) and schema > SCHEMA:
			close()
			issue = "This profile was saved by a newer version of Haven."
			return {}
		var state := _decode_state(envelope, number)
		if not state.is_empty():
			recovered = number != generation
			return state
	recovered = not versions.is_empty()
	return {}


func commit(state: Dictionary) -> Error:
	if not writable:
		return ERR_UNAUTHORIZED
	if not _valid_state(state):
		return ERR_INVALID_DATA
	var number := generation + 1
	var final_path := _snapshot_path(number)
	if FileAccess.file_exists(final_path):
		return ERR_ALREADY_EXISTS
	var pending_path := final_path + ".pending"
	var contents := JSON.stringify(state)
	var envelope := {"schema": SCHEMA, "generation": number, "sha256": contents.sha256_text(), "body": contents}
	var file := FileAccess.open(pending_path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(envelope))
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK:
		return error
	if _decode_state(_read_envelope(pending_path), number).is_empty():
		return ERR_FILE_CORRUPT
	error = DirAccess.rename_absolute(pending_path, final_path)
	if error == OK:
		generation = number
	return error


func previous_snapshot() -> Dictionary:
	var found_current := false
	for number in _generations():
		var state := _decode_state(_read_envelope(_snapshot_path(number)), number)
		if state.is_empty():
			continue
		if found_current:
			return state
		found_current = true
	return {}


func _snapshot_path(number: int) -> String:
	return root.path_join("%s%010d%s" % [PREFIX, number, SUFFIX])


func _generations() -> Array[int]:
	var versions: Array[int] = []
	for filename in DirAccess.get_files_at(root):
		if filename.begins_with(PREFIX) and filename.ends_with(SUFFIX):
			var digits := filename.trim_prefix(PREFIX).trim_suffix(SUFFIX)
			if digits.length() == 10 and digits.is_valid_int() and digits.to_int() > 0:
				versions.append(digits.to_int())
	versions.sort()
	versions.reverse()
	return versions


func _read_envelope(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > MAX_BYTES:
		return {}
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK or not parser.data is Dictionary:
		return {}
	return parser.data


func _decode_state(envelope: Dictionary, number: int) -> Dictionary:
	var schema: Variant = envelope.get("schema")
	if not _finite_number(schema) or int(schema) != schema or schema < 1 or schema > SCHEMA or envelope.get("generation") != number:
		return {}
	var contents: Variant = envelope.get("body")
	if not contents is String or contents.sha256_text() != envelope.get("sha256"):
		return {}
	var parser := JSON.new()
	if parser.parse(contents) != OK or not parser.data is Dictionary or not _valid_state(parser.data):
		return {}
	return parser.data


func _valid_state(state: Dictionary) -> bool:
	var coordinates: Variant = state.get("position")
	if state.get("room") != "main_room" or not coordinates is Array or coordinates.size() != 3:
		return false
	for value in coordinates:
		if not _finite_number(value):
			return false
	for key in ["window_open", "curtains_closed", "record_playing", "skip_intro", "floor_speakers"]:
		if state.has(key) and not state[key] is bool:
			return false
	for key in ["record_position", "music_level", "city_level", "fov", "sensitivity", "bob"]:
		if state.has(key) and not _finite_number(state[key]):
			return false
	for key in ["record_file", "record_label"]:
		if state.has(key) and (not state[key] is String or state[key].length() > 128):
			return false
	for key in ["environment", "lights", "schedules", "saved_lighting", "furniture_layout", "surface_decor", "photo_library", "surface_photos", "surface_moves", "surface_locations", "furniture_finishes", "personal_collection", "keepsakes", "haven_desktop"]:
		if state.has(key) and not state[key] is Dictionary:
			return false
	return _finite_number(state.get("yaw")) and _finite_number(state.get("pitch")) and state.get("lamp_on") is bool


func _finite_number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))

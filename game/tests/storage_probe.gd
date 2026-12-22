extends SceneTree

const STORAGE := preload("res://persistence/world_store.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.is_empty() or not arguments[0].is_absolute_path():
		printerr("Pass an absolute isolated fixture directory after --.")
		quit(2)
		return
	var root := arguments[0]
	var command := arguments[1] if arguments.size() > 1 else "test"
	var state := {"room": "main_room", "position": [1.25, 0.01, -1.0], "yaw": 0.25, "pitch": -0.12, "lamp_on": true}
	var store := STORAGE.new(root)
	store.open()
	_check(store.writable, "open an isolated writeable profile")
	if not store.writable:
		quit(1)
		return
	if command == "recover":
		_check(store.load_latest().get("lamp_on") == true, "load committed save after the previous writer was killed")
		_check(store.commit(state) == OK, "claim writing after a dead PID and commit again")
	elif command == "hold":
		_check(store.load_latest().is_empty(), "new process fixture is empty")
		_check(store.commit(state) == OK, "commit the first generation before interruption")
		_write(root.path_join("world-0000000002.json.pending"), "interrupted staged generation")
		_write(root.path_join("interruption-ready"), "ready")
		await create_timer(90).timeout
	else:
		_test_recovery(store, state)
	store.close()
	print("Storage checks failed: ", _failures.size())
	quit(0 if _failures.is_empty() else 1)


func _test_recovery(store: WorldStore, state: Dictionary) -> void:
	_check(store.load_latest().is_empty(), "empty directory creates no save")
	var legacy := JSON.stringify(state)
	_write(store.root.path_join("world-0000000001.json"), JSON.stringify({"schema": 1, "generation": 1, "body": legacy, "sha256": legacy.sha256_text()}))
	_check(store.load_latest().get("lamp_on") == true, "read and preserve a V0.1 generation")
	var second := STORAGE.new(store.root)
	second.open()
	_check(not second.writable, "second writer is denied")
	_check(second.commit(state) == ERR_UNAUTHORIZED, "second writer cannot modify the profile")
	second.close()
	state["lamp_on"] = false
	_check(store.commit(state) == OK, "second generation committed")
	_check(store.load_latest().get("lamp_on") == false, "read the second committed state")
	var blocked := store.root.path_join("world-0000000003.json.pending")
	_check(DirAccess.make_dir_absolute(blocked) == OK, "simulate a path that cannot be written")
	_check(store.commit(state) != OK, "return write failure without replacing the prior snapshot")
	_check(store.load_latest().get("lamp_on") == false, "load the second generation after the failed write")
	DirAccess.remove_absolute(blocked)
	_write(store.root.path_join("world-0000000003.json.pending"), "partial bytes do not constitute a commit")
	_check(store.load_latest().get("lamp_on") == false, "ignore incomplete generations")
	_write(store.root.path_join("world-0000000002.json"), "corrupt newest")
	_check(store.load_latest().get("lamp_on") == true and store.recovered, "fall back to the previous checked generation")
	_check(store.commit(state) == OK and store.generation == 3, "advance without replacing the damaged generation")
	store.close()
	var reload_store := STORAGE.new(store.root)
	reload_store.open()
	_check(reload_store.writable and reload_store.load_latest().get("lamp_on") == false, "normal close and reopen restore the third state")
	_write(store.root.path_join("world-0000000004.json"), JSON.stringify({"schema": STORAGE.SCHEMA + 1, "generation": 4}))
	_check(reload_store.load_latest().is_empty() and not reload_store.writable, "protect a newer profile from writes by this version")
	reload_store.close()


func _write(path: String, content: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_check(false, "could not write a test fixture")
		return
	file.store_string(content)
	file.close()


func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASS ", message)
	else:
		_failures.append(message)
		printerr("FAIL ", message)

extends SceneTree


func _initialize() -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.size() != 1 or not arguments[0].is_absolute_path():
		quit(2)
		return
	var output := FileAccess.open(arguments[0], FileAccess.WRITE)
	if output == null:
		quit(1)
		return
	output.store_line("Godot Engine " + Engine.get_version_info().string)
	output.store_line(Engine.get_license_text())
	output.store_line("\nCopyright notices\n")
	for component in Engine.get_copyright_info():
		output.store_line(component["name"])
		for part in component["parts"]:
			for notice in part["copyright"]:
				output.store_line(notice)
			output.store_line("License: " + str(part["license"]))
		output.store_line("")
	var dependencies := Engine.get_license_info()
	for license_name in dependencies:
		output.store_line("\n" + license_name + "\n")
		output.store_line(dependencies[license_name])
	output.close()
	quit(0)

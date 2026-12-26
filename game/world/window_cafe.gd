extends RefCounted

const G := preload("res://world/geometry.gd")
const Flora := preload("res://world/indoor_foliage.gd")


func build(room: PrototypeRoom) -> void:
	var model := (load("res://assets/window_cafe.glb") as PackedScene).instantiate() as Node3D
	model.name = "WindowCafe"
	room.add_child(model)
	for part: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		for i in part.mesh.get_surface_count():
			var mat := part.mesh.surface_get_material(i) as StandardMaterial3D
			var key := mat.resource_name
			if key in ["Panel","Rib","Walnut","Oak","Feet","Basket","Recess"]:
				part.set_surface_override_material(i,room._finish(mat.albedo_color,1,.48,1.25))
			elif key in ["Tweed","Edge","Rug","Wine","Wheat","Spice","Rust","Flax"]:
				part.set_surface_override_material(i,room._finish(mat.albedo_color,5 if key in ["Rug","Tweed"] else 6,.91,1.25))
			elif key == "Marble":
				part.set_surface_override_material(i,room._finish(mat.albedo_color,3,.33,.65))
	var shell := StaticBody3D.new()
	shell.name = "Millwork"
	model.add_child(shell)
	G.add_collision(shell,Vector3(6.94,.425,-1.27),Vector3(.61,.85,2.55))
	G.add_collision(shell,Vector3(5.21,.43,.74),Vector3(1.99,.86,.57))
	G.add_collision(shell,Vector3(6.32,.43,.68),Vector3(.42,.86,.61))
	G.add_collision(shell,Vector3(6.78,.43,.36),Vector3(.76,.86,.56))
	G.add_collision(shell,Vector3(5.16,.21,-1.112),Vector3(.915,.38,.721))
	var sofa := StaticBody3D.new()
	sofa.name = "CafeSofa"
	model.add_child(sofa)
	sofa.position = Vector3(5.16,0,0)
	G.add_collision(sofa,Vector3(0,.235,0),Vector3(1.78,.47,.9))
	G.add_collision(sofa,Vector3(0,.623,.275),Vector3(1.72,.43,.30))
	for side in [-1,1]:
		G.add_collision(sofa,Vector3(.792*side,.51,0),Vector3(.2,.375,.86))
	room.register_seat(sofa,Vector3(.17,1.115,-.115),-.055)
	sofa.get_node("SeatEye").rotation.y = .034
	var machine := room.reading_corner.machine.duplicate() as StaticBody3D
	model.add_child(machine)
	machine.name = "CafeMachine"
	machine.position = Vector3(6.94,.87,-1.435)
	machine.rotation.y = PI/2
	room.reading_corner.reset_machine(machine)
	HavenGeometry.refine_furniture(machine)
	Flora.new(68).vine(model,Vector3(4.51,.87,.739),.22,.37,PI)
	Flora.new(69).vine(model,Vector3(6.96,2.14,-1.47),.235,.66,PI/2)
	Flora.new(70).vine(model,Vector3(6.94,1.605,-2.22),.212,.32,PI/2)
	var lamp := OmniLight3D.new()
	model.add_child(lamp)
	lamp.position = Vector3(6.49,1.52,-1.24)
	lamp.light_energy = .76
	lamp.omni_range = 2.45
	lamp.light_specular = .28
	for p in [Vector3(6.55,2.37,-1.75),Vector3(6.55,2.11,-.35),Vector3(5.08,.635,-1.18),Vector3(4.37,1.75,.02),Vector3(5.31,.79,1.29),Vector3(6.26,.70,1.22)]:
		var fill := OmniLight3D.new()
		lamp.add_child(fill)
		fill.global_position = p
		fill.omni_range = 1.12 if p.y<1 else 2.1
		fill.light_energy = (.24 if p.z>1 else .14) if p.y<1 else .48
		fill.set_meta("linked_fill",fill.light_energy)
		fill.light_specular = .22
	var switch := StaticBody3D.new()
	model.add_child(switch)
	switch.collision_layer = 2
	switch.position = Vector3(5.062,.527,-1.239)
	G.add_collision(switch,Vector3.ZERO,Vector3(.18,.19,.18))
	var lens := model.find_child("Cafe_Light",true,false) as MeshInstance3D
	var paper := model.find_child("Cafe_Paper",true,false) as MeshInstance3D
	paper.reparent(lens)
	paper.set_meta("linked_diffuser",true)
	room.register_placed_light("cafe",lamp,lens,switch,"观景咖啡吧")
	room.placed_light_labels["cafe"] = "观景咖啡吧"

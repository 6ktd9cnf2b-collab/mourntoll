extends RefCounted

const Village = preload("res://art/village.gd")


func run(check: Callable) -> void:
	var village := Village.new()
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(village)
	_paths(check)
	var pines := village.get_node_or_null("Pine") as MultiMeshInstance3D
	for id in ["Mill", "Churchyard"]:
		var bank := village.get_node_or_null(id + "/Pine") as MultiMeshInstance3D
		check.call(pines and bank and pines.multimesh.mesh == bank.multimesh.mesh
			and bank.multimesh.instance_count == 16, "Gleiches Baummodell an beiden Ufern und am Dorfplatz")
	check.call(village.has_node("Grass") and village.has_node("Churchyard/Bloom")
		and village.has_node("Mill/Lily"), "Gras, Blüten und Seerosen im Dorf")
	_waterfront(village, check)
	var wheel := village.find_child("Waterwheel", true, false) as Node3D
	var tree_model := village.find_child("Blackthorn", true, false) as MeshInstance3D
	check.call(wheel and tree_model and tree_model.get_aabb().size.y > 4,
		"Wasserrad und knorriger Baum kennzeichnen die Viertel")
	if wheel:
		var stand := village.get_node_or_null("Mill/MillraceFrame") as MeshInstance3D
		var rotor := wheel.get_node_or_null("Rotor") as MeshInstance3D
		check.call(rotor and stand and village.has_node("Mill/MillHouse") and village.has_node("Mill/Shed"),
			"Radkammer zwischen Fachwerk und Schuppen")
		if rotor:
			var arc := rotor.get_aabb()
			check.call(arc.position.y + wheel.position.y < Village.District.STREAM.y
				and arc.end.y > 1.65, "Die Schaufeln tauchen in den Mühlbach")
		var base := stand.transform if stand else Transform3D.IDENTITY
		var before := wheel.basis
		await tree.process_frame
		await tree.process_frame
		check.call(before != wheel.basis and stand and base == stand.transform,
			"Das Rad läuft in seinem festen Lager")
		village.hide()
		before = wheel.basis
		await tree.process_frame
		await tree.process_frame
		check.call(before == wheel.basis, "Im Gewölbe ruht das Rad")
	village.free()
	await _tour(check)


func _waterfront(village: Node3D, check: Callable) -> void:
	var glass := village.get_node_or_null("Churchyard/StainedGlass") as MeshInstance3D
	check.call(glass and glass.mesh.get_surface_count() == 1, "Kapellenfenster teilen sich ein Netz")
	if glass:
		var colors: PackedColorArray = glass.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		var amber := false
		var cobalt := false
		for color in colors:
			amber = amber or (color.r > 0.6 and color.b < 0.25)
			cobalt = cobalt or (color.b > 0.6 and color.r < 0.25)
		check.call(amber and cobalt, "Buntglas mit getrennten warmen und kalten Scheiben")
	var graves := village.get_node_or_null("Churchyard/Crosses") as MultiMeshInstance3D
	check.call(graves and graves.multimesh.instance_count == 15 and village.has_node("Churchyard/Chapel"),
		"Die feste Grabreihe mit fünfzehn Kreuzen steht vor der Kapelle")
	if graves:
		var top: Vector3 = village.get_node("Churchyard").get("_perch")
		var point := Vector3(21.2, 1.06, -1.69)
		check.call(top.distance_to(point) < 0.015, "Der gerade Seitenstein trägt die Krallen des Uhus")
	var hulls: Array[Mesh] = []
	for district in ["Mill", "Churchyard"]:
		var bank := village.get_node(district)
		var water := bank.get_node_or_null("River") as MeshInstance3D
		check.call(water != null, "Wasserfläche vor " + district)
		if water:
			var surface := water.get_active_material(0) as ShaderMaterial
			var lamps: Vector4 = surface.get_shader_parameter("reflections")
			var ferry := bank.get_node("Ferry") as Node3D
			var hull := ferry.get_node_or_null("Hull") as MeshInstance3D
			check.call(hull and bank.has_node("Bridge") and bank.has_node("Quay")
				and bank.has_node("Gangway"), "Blender-Steg mit fester Einstiegshilfe in " + district)
			if hull:
				hulls.append(hull.mesh)
				var bounds := hull.get_aabb()
				check.call(bounds.position.x < -1.95 and bounds.end.x > 1.95
					and bounds.position.y + ferry.position.y < water.position.y,
					"Der Rumpf taucht ein und reicht unter beide Bootslichter")
				var still := ferry.transform
				bank.call("_process", 0.18)
				check.call(ferry.transform != still, "Boot und Laternen schaukeln gemeinsam")
				still = ferry.transform
				village.hide()
				bank.call("_process", 0.18)
				check.call(ferry.transform == still, "Im Gewölbe ruht die Fähre")
				village.show()
			var middle := water.position.x + (lamps.y + lamps.z) / 2.0
			check.call(is_equal_approx(middle, ferry.position.x) and lamps.x < lamps.y
				and lamps.y < lamps.z and lamps.z < lamps.w, "Zwei Bootslichter zwischen den Uferlichtern")
	check.call(hulls.size() == 2 and hulls[0] == hulls[1], "Beide Fähren teilen sich ein Bootsmodell")
	var spray := village.get_node_or_null("Mill/Spray") as MultiMeshInstance3D
	check.call(spray and spray.multimesh.instance_count > 0
		and spray.multimesh.instance_count <= 128, "Ein gemeinsames Netz für die Gischt")
	if spray:
		var mill := village.get_node("Mill")
		var water := spray.material_override as ShaderMaterial
		var before: float = water.get_shader_parameter("elapsed")
		mill.call("_process", 0.1)
		var after: float = water.get_shader_parameter("elapsed")
		check.call(after > before, "Die Gischt bewegt sich mit dem Rad")
		village.hide()
		mill.call("_process", 0.1)
		check.call(after == water.get_shader_parameter("elapsed"), "Im Gewölbe pausiert die Gischt")
		village.show()


func _paths(check: Callable) -> void:
	var stops := [Village.SMITH, Village.MERCHANT, Village.RESIDENT, Village.STAIRS, Village.START,
		Village.RETURN, Village.MILLER, Village.SEXTON, Vector2.ZERO]
	for direction: int in [-1, 1]:
		var last := Vector2.ZERO
		var continuous := true
		for i in 200:
			var point := Village.Paths.EAST * i * 0.1 * direction + Village.Paths.FRONT
			var offset := Village.Paths.camera_offset(point)
			continuous = continuous and offset.distance_to(last) < 0.152 and offset.length() >= last.length()
			last = offset
		check.call(continuous and is_equal_approx(last.length(), 16.0), "Stetige Kamerafahrt über den Steg")
		for distance in [4.5, 7.0, 11.6, 12.2]:
			stops.append(Village.Paths.EAST * (distance * direction) + Village.Paths.FRONT)
	for destination: Vector2 in [Village.MILLER, Village.SEXTON]:
		check.call(destination.length() > 15.0 and Village.walkable(destination)
			and not Village.walkable(Village.landmark(destination)), "Neue Ziele mit freiem Standplatz")
	for start: Vector2 in stops:
		for finish: Vector2 in stops:
			var route: PackedVector2Array = Village.path(start, finish)
			var safe := not route.is_empty() and route[-1] == finish
			var from := start
			for turn in route:
				for i in 41:
					safe = safe and Village.walkable(from.lerp(turn, i / 40.0))
				from = turn
			check.call(safe, "Durchgehend begehbarer Weg von %s nach %s" % [start, finish])
	check.call(Village.path(Village.START, Vector2(30, 30)).is_empty(), "Kein Weg ins Abseits")


func _tour(check: Callable) -> void:
	var scene := preload("res://game/duel.tscn").instantiate()
	var tree: SceneTree = Engine.get_main_loop()
	scene.store.path = "user://test-districts-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene._begin()
	var center: Vector3 = scene.camera.position
	var hud: Control = scene.get_node("HUD")
	for destination: Vector2 in [Village.MILLER, Vector2.ZERO, Village.SEXTON, Vector2.ZERO]:
		await tree.process_frame
		await tree.process_frame
		var targets: Dictionary = hud.get("_targets")
		check.call(targets.has(destination), "Wegweiser für " + str(destination))
		if destination not in targets:
			break
		for point in targets:
			var rect: Rect2 = targets[point]
			check.call(hud.get_rect().encloses(rect) and hud.target_at(rect.get_center()) == point,
				"Ziel bleibt sichtbar und einzeln anklickbar")
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = targets[destination].get_center()
		click.pressed = true
		scene._unhandled_input(click)
		for tick in 380:
			scene._physics_process(1.0 / 60)
		check.call(scene.game.hero_pos.is_equal_approx(destination), "Ein Klick führt zum Ziel")
		if destination != Vector2.ZERO:
			check.call(scene.menu.visible and scene.camera.position.distance_to(center) > 10.0,
				"Vor Ort folgt ein Gespräch, die Kamera begleitet den Weg")
			scene.menu.close()
		else:
			check.call(scene.camera.position.is_equal_approx(center), "Rückkehr zur vertrauten Dorfansicht")
	scene.free()
	await tree.process_frame

extends RefCounted

const Village = preload("res://art/village.gd")


func run(check: Callable) -> void:
	var village := Village.new()
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(village)
	check.call(village.has_method("path"), "Die neuen Viertel brauchen Laufwege über beide Stege")
	if not village.has_method("path"):
		village.free()
		return
	_paths(village, check)
	var wheel := village.find_child("Waterwheel", true, false) as Node3D
	var tree_model := village.find_child("Blackthorn", true, false) as MeshInstance3D
	check.call(wheel and tree_model and tree_model.get_aabb().size.y > 4,
		"Wasserrad und knorriger Baum kennzeichnen die Viertel")
	if wheel:
		var before := wheel.basis
		await tree.process_frame
		await tree.process_frame
		check.call(before != wheel.basis, "Das Rad läuft")
		village.hide()
		before = wheel.basis
		await tree.process_frame
		await tree.process_frame
		check.call(before == wheel.basis, "Im Gewölbe ruht das Rad")
	village.free()
	await _tour(check)


func _paths(village, check: Callable) -> void:
	var stops := [Village.SMITH, Village.MERCHANT, Village.RESIDENT, Village.STAIRS, Village.START,
		Village.RETURN, village.MILLER, village.SEXTON, Vector2.ZERO]
	for destination: Vector2 in [village.MILLER, village.SEXTON]:
		check.call(destination.length() > 15.0 and Village.walkable(destination)
			and not Village.walkable(Village.landmark(destination)), "Neue Ziele mit freiem Standplatz")
	for start: Vector2 in stops:
		for finish: Vector2 in stops:
			var route: PackedVector2Array = village.path(start, finish)
			var safe := not route.is_empty() and route[-1] == finish
			var from := start
			for turn in route:
				for i in 41:
					safe = safe and Village.walkable(from.lerp(turn, i / 40.0))
				from = turn
			check.call(safe, "Durchgehend begehbarer Weg von %s nach %s" % [start, finish])
	check.call(village.path(Village.START, Vector2(30, 30)).is_empty(), "Kein Weg ins Abseits")


func _tour(check: Callable) -> void:
	var scene = preload("res://game/duel.tscn").instantiate()
	var tree: SceneTree = Engine.get_main_loop()
	scene.store.path = "user://test-districts-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene._begin()
	var center: Vector3 = scene.camera.position
	var hud: Control = scene.get_node("HUD")
	for destination: Vector2 in [scene.village.MILLER, Vector2.ZERO, scene.village.SEXTON, Vector2.ZERO]:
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

extends RefCounted

const Village = preload("res://art/village.gd")


func run(check: Callable) -> void:
	var scene := preload("res://game/duel.tscn").instantiate()
	var tree: SceneTree = Engine.get_main_loop()
	scene.store.path = "user://test-districts-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene._begin()
	var hud: Control = scene.get_node("HUD")
	var original := tree.root.size
	var square := [Village.MILLER, Village.SEXTON, Village.RESIDENT, Village.STAIRS,
		Village.FROST, Village.FEN, Village.WEST_LAMP]
	for extent in [Vector2i(1280, 800), Vector2i(960, 540), Vector2i(720, 1080)]:
		tree.root.size = extent
		for late in [false, true]:
			scene.journey.completed = late
			scene.journey.returned = late
			scene.journey.shaft_cleared = 7 if late else 0
			scene._show_village()
			await tree.process_frame
			await tree.process_frame
			var targets: Dictionary = hud.get("_targets")
			check.call(targets.has_all(square) and not targets.has(Vector2.ZERO),
				"Ziele am Kirchplatz vom Start und nach der Rückkehr bei " + str(extent))
			if late:
				check.call(targets.has_all(["shaft", "shaft_log", "tablet"]), "Brett, Bericht und Namen")
			else:
				var arch := Village.landmark(Village.STAIRS) - Village.Paths.FRONT
				check.call(is_same(hud.target_at(hud._screen(arch, 2.28)), Village.STAIRS),
					"Auch der Bogen über der Treppe löst den Abstieg aus")
			for barrel: Vector2 in Village.BARRELS:
				var cursor: Vector2 = hud._screen(barrel, 0.45)
				check.call(hud.target_at(cursor) == null and scene.props.container_at(scene.camera, cursor).is_equal_approx(barrel),
					"Fass bleibt anklickbar %s bei %s" % [barrel, extent])
			for point: Vector2 in square:
				var body := Village.landmark(point)
				var height := 0.0 if point == Village.STAIRS else 1.18
				check.call(is_same(hud.target_at(hud._screen(body, height)), point),
					"Direkter Klick auf das Modell %s bei %s" % [point, extent])
				if point in [Village.STAIRS, Village.FEN, Village.FROST, Village.WEST_LAMP]:
					check.call(hud._village_action(point).is_empty(), "Das Ziel bleibt auch unter der Maus unbenannt")
				else:
					check.call(not hud._village_action(point).is_empty(), "Bewohner bleiben ansprechbar")
			var occupied: Array[Rect2] = []
			for point in targets:
				var rect: Rect2 = targets[point]
				check.call(hud.get_rect().encloses(rect) and is_same(hud.target_at(rect.get_center()), point),
					"Ziel sichtbar und einzeln anklickbar %s bei %s" % [point, extent])
				check.call(not occupied.any(func(peer: Rect2): return rect.intersects(peer)),
					"Getrenntes Klickziel %s bei %s" % [point, extent])
				occupied.append(rect)
		for trader: Vector2 in [Village.SMITH, Village.MERCHANT]:
			scene.game.hero_pos = trader
			scene._update_view(0.0)
			await tree.process_frame
			await tree.process_frame
			var rect: Rect2 = hud._targets.get(trader, Rect2())
			check.call(rect.has_area() and hud.get_rect().encloses(rect)
				and is_same(hud.target_at(hud._screen(Village.landmark(trader), 1.18)), trader),
				"Handel in der Gasse erreichbar bei " + str(extent))
	tree.root.size = original
	scene.journey = scene.Journey.new(1873)
	scene._begin()
	# Nur sichtbare Ziele anklicken. Zu den Händlern führen mehrere Klicks
	# auf den jeweils nächsten Abschnitt der Fahrspur.
	for destination: Vector2 in [Village.MILLER, Village.SEXTON, Village.RESIDENT, Village.SMITH, Village.MERCHANT]:
		if destination == Village.SMITH:
			await _walk(scene, hud, [Vector2(-7.3, 1.96), Vector2(-14.35, 1.98)], check)
		if destination == Village.MERCHANT:
			await _walk(scene, hud, [Vector2(-23.68, 0.13), Vector2(-24.4, -8.97),
				Vector2(-24.13, -4.5), Vector2(-23.68, 0.13), Vector2(-13.81, 2.26),
				Vector2(-5.87, 1.77), Vector2(0, 2.52), Vector2(8.82, 2.25),
				Vector2(12.74, 0.91), Vector2(16.43, -0.83)], check)
		await _click(scene, hud, destination, true, check)
		var panel: Control = scene.shop if destination in [Village.SMITH, Village.MERCHANT] else scene.menu
		check.call(panel.visible, "Gespräch oder Handel am Ziel")
		panel.close()
	scene.sound.stop()
	scene.free()
	await tree.process_frame


func _walk(scene, hud: Control, points: Array, check: Callable) -> void:
	for point: Vector2 in points:
		await _click(scene, hud, Village.Paths.EAST * point.x + Village.Paths.FRONT * point.y, false, check)


func _click(scene, hud: Control, destination: Vector2, person: bool, check: Callable) -> void:
	var tree: SceneTree = scene.get_tree()
	# Die manuellen Physikschritte unten laufen ohne Zwischenbilder.
	scene._update_view(0.0)
	await tree.process_frame
	await tree.process_frame
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = hud._targets.get(destination, Rect2()).get_center() if person else hud._screen(destination)
	click.pressed = true
	var hit: bool = is_same(hud.target_at(click.position), destination) if person else not hud.over_hud(click.position)
	check.call(hud.get_rect().has_point(click.position) and hit,
		"Klick im sichtbaren Spielbereich %s bei %s" % [destination, click.position])
	scene._unhandled_input(click)
	var before: Vector3 = scene.camera.position
	var continuous := true
	var grounded := true
	for tick in 380:
		scene._physics_process(1.0 / 60)
		continuous = continuous and before.distance_to(scene.camera.position) < 0.14
		grounded = grounded and is_equal_approx(scene.hero.position.y, Village.floor_height(scene.game.hero_pos))
		before = scene.camera.position
		if scene.game.route.is_empty():
			break
	check.call(grounded and not scene.halo.visible, "Bei jedem Schritt auf dem Boden ohne schwebenden Ring")
	check.call(continuous and scene.game.hero_pos.distance_to(destination) < 0.001,
		"Ein Klick führt ohne Kamerasprung zum Ziel %s, erreicht %s" % [destination, scene.game.hero_pos])

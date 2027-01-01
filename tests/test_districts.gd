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
			check.call(targets.has_all(Village.TARGETS) and not targets.has(Vector2.ZERO),
				"Alle Ziele vom Start und nach der Rückkehr bei " + str(extent))
			if late:
				check.call(targets.has_all(["shaft", "shaft_log", "tablet"]), "Brett, Bericht und Namen")
			for barrel: Vector2 in Village.BARRELS:
				var cursor: Vector2 = hud._screen(barrel, 0.45)
				check.call(hud.target_at(cursor) == null and scene.props.container_at(scene.camera, cursor).is_equal_approx(barrel),
					"Fass bleibt anklickbar %s bei %s" % [barrel, extent])
			for point: Vector2 in Village.TARGETS:
				var body := Village.landmark(point)
				var height := 0.0 if point == Village.STAIRS else 1.18
				check.call(is_same(hud.target_at(hud._screen(body, height)), point),
					"Direkter Klick auf das Modell %s bei %s" % [point, extent])
				check.call(not hud._village_action(point).is_empty(),
					"Das Modell ist am unteren Rand benannt")
			var occupied: Array[Rect2] = []
			for point in targets:
				var rect: Rect2 = targets[point]
				check.call(hud.get_rect().encloses(rect) and is_same(hud.target_at(rect.get_center()), point),
					"Ziel sichtbar und einzeln anklickbar %s bei %s" % [point, extent])
				check.call(not occupied.any(func(peer: Rect2): return rect.intersects(peer)),
					"Getrenntes Klickziel %s bei %s" % [point, extent])
				occupied.append(rect)
	tree.root.size = original
	scene.journey = scene.Journey.new(1873)
	scene._begin()
	for destination: Vector2 in [Village.MILLER, Village.SEXTON, Village.SMITH, Village.MERCHANT, Village.RESIDENT]:
		await tree.process_frame
		await tree.process_frame
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = hud._targets[destination].get_center()
		click.pressed = true
		scene._unhandled_input(click)
		var before: Vector3 = scene.camera.position
		var continuous := true
		var grounded := true
		for tick in 380:
			scene._physics_process(1.0 / 60)
			continuous = continuous and before.distance_to(scene.camera.position) < 0.02
			grounded = grounded and is_equal_approx(scene.hero.position.y, Village.floor_height(scene.game.hero_pos))
			before = scene.camera.position
			if scene.game.route.is_empty():
				break
		check.call(grounded and not scene.halo.visible, "Bei jedem Schritt auf dem Boden ohne schwebenden Ring")
		check.call(continuous and scene.game.hero_pos.is_equal_approx(destination),
			"Ein Klick führt ohne Kamerasprung zum Ziel " + str(destination))
		var panel: Control = scene.shop if destination in [Village.SMITH, Village.MERCHANT] else scene.menu
		check.call(panel.visible, "Gespräch oder Handel am Ziel")
		panel.close()
	scene.sound.stop()
	scene.free()
	await tree.process_frame

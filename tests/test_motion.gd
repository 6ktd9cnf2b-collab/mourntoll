extends RefCounted

const Duel = preload("res://game/duel.gd")


func run(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene: Duel = preload("res://game/duel.tscn").instantiate()
	scene.store.path = "user://test-motion-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene._begin()
	await tree.physics_frame
	await tree.physics_frame
	check.call(tree.is_physics_interpolation_enabled() and Engine.physics_ticks_per_second == 60,
		"Zwischenbilder bei unverändertem 60-Hz-Kampftakt")
	check.call(scene.hero.is_physics_interpolated_and_enabled()
		and scene.camera.is_physics_interpolated_and_enabled(),
		"Figur und Kamera bewegen sich im selben Takt")
	check.call(not scene.village.is_physics_interpolated() and not scene.get_node("Crypt").is_physics_interpolated(),
		"Rad, Fähre und Glocke bleiben unabhängig animiert")
	# Der erste Positionsabruf richtet den Verlauf für Zwischenbilder ein.
	# Den Wechsel im Physiktakt auch bei mehr als 60 Bildern/s prüfen.
	await tree.process_frame
	scene.halo.get_global_transform_interpolated()
	await tree.physics_frame
	scene.set_physics_process(false)
	scene.journey.explore("fen")
	scene._start()
	await tree.process_frame
	var ring := scene.halo.get_global_transform_interpolated().origin
	check.call(ring.distance_to(scene.halo.global_position) < 0.001,
		"Der Bodenring wechselt im ersten Bild mit zum neuen Eingang")
	scene.set_physics_process(true)
	for region in ["fen", "frost", ""]:
		scene.journey = scene.Journey.new(1873)
		if region.is_empty():
			scene.journey.depart()
		else:
			scene.journey.explore(region)
		scene._start()
		check.call(scene.camera.get_camera_transform().origin.is_equal_approx(scene.camera.global_position),
			"Beim Eintritt ist der neue Kameraausschnitt sofort aktiv")
		var scroll := InputEventMouseButton.new()
		scroll.pressed = true
		scroll.button_index = MOUSE_BUTTON_WHEEL_DOWN
		var before := scene.camera.get_camera_transform().origin
		scene._unhandled_input(scroll)
		check.call(not scene.camera.get_camera_transform().origin.is_equal_approx(before)
			and scene.camera.get_camera_transform().origin.is_equal_approx(scene.camera.global_position),
			"Das Mausrad stellt Position und Ausschnitt gemeinsam um")
		await tree.process_frame
		check.call(scene.warden.is_physics_interpolated_and_enabled(),
			"Neu eintreffende Wachen bewegen sich mit Zwischenbildern")
		for actor: Node3D in [scene.hero, scene.camera, scene.warden]:
			check.call(actor.get_global_transform_interpolated().origin.distance_to(actor.global_position) < 0.001,
				"Kein Bildsprung vom alten Standort bei der Ankunft in " + region)
	scene.free()

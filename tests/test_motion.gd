extends RefCounted

const Duel = preload("res://game/duel.gd")


func run(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene: Duel = preload("res://game/duel.tscn").instantiate()
	scene.store.path = "user://test-motion-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene._begin()
	check.call(tree.is_physics_interpolation_enabled() and Engine.physics_ticks_per_second == 60,
		"Zwischenbilder bei unverändertem 60-Hz-Kampftakt")
	check.call(scene.hero.is_physics_interpolated_and_enabled()
		and scene.camera.is_physics_interpolated_and_enabled(),
		"Figur und Kamera bewegen sich im selben Takt")
	check.call(not scene.village.is_physics_interpolated() and not scene.get_node("Crypt").is_physics_interpolated(),
		"Rad, Fähre und Glocke bleiben unabhängig animiert")
	for region in ["fen", "frost", ""]:
		scene.journey = scene.Journey.new(1873)
		if region.is_empty():
			scene.journey.depart()
		else:
			scene.journey.explore(region)
		scene._start()
		await tree.process_frame
		check.call(scene.warden.is_physics_interpolated_and_enabled(),
			"Neu eintreffende Wachen bewegen sich mit Zwischenbildern")
		for actor: Node3D in [scene.hero, scene.camera, scene.warden]:
			check.call(actor.get_global_transform_interpolated().origin.distance_to(actor.global_position) < 0.001,
				"Kein Bildsprung vom alten Standort bei der Ankunft in " + region)
	scene.free()

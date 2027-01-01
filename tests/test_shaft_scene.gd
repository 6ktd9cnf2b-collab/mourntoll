extends RefCounted

const Duel = preload("res://game/duel.gd")
const Book = Duel.Descent.ShaftBook


func run(check: Callable) -> void:
	var scene: Duel = preload("res://game/duel.tscn").instantiate()
	var tree: SceneTree = Engine.get_main_loop()
	var file := "user://test-schacht-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = file + ".audio"
	scene.store.path = file
	tree.root.add_child(scene)
	scene.sound.muted = true
	scene.set_physics_process(false)
	var hud := scene.get_node("HUD")
	var trip := scene.journey
	trip.completed = true
	trip.returned = true
	scene._begin()
	scene._open_contracts()
	var button: Button = scene.contracts.get_node("Shaft")
	check.call(button.visible and button.text == "Zweiter Schacht", "Start am Brunnen")
	button.pressed.emit()
	check.call(scene.descent and scene.descent.shaft_floor() == 1 and not scene.contracts.visible, "In die Kellerstiege")
	scene._restart()
	check.call(scene.descent.current == 0 and scene.descent.guarded(), "Neustart am Kampfbeginn")
	trip = scene.journey
	var run := scene.descent
	# Eine schon besiegte Torhalle. Der Klick legt einen echten, ladbaren
	# Zwischenstand an und die Szene muss den nächsten Ausgang freigeben.
	run.visited.assign([0, 1, 2])
	run._enter(2, Duel.Dungeon.START, run.game.hero)
	for zoom in [0.0, 1.0]:
		scene._overview = zoom
		scene._resize()
		scene._update_view(0.0)
		await tree.process_frame
		await tree.process_frame
		for i in 3:
			var id := Duel.Descent.SHAFT_CONTROL + i
			check.call(hud._targets.has(id) and hud.target_at(hud._targets[id].get_center()) == id,
				"Jede Schlüsselkerbe in beiden Zoomstufen erreichbar")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = hud._targets[Duel.Descent.SHAFT_CONTROL].get_center()
	scene._unhandled_input(click)
	for step in 50:
		run.advance(0.1)
	check.call(4 in run.connections() and run.shaft_story.thresholds() == 1, "Erste Schwelle per Klick")
	scene._portal()
	check.call(trip.visiting and trip.shaft_cleared == 0 and not trip.shaft_open(), "Torbesuch ohne Fortschrittsgewinn")
	scene._portal()
	check.call(not trip.visiting and scene.descent.shaft_story.thresholds() == 1, "Tor zurück zum geöffneten Riegel")
	check.call(scene.store.read().run.shaft_story.thresholds() == 1, "Bedienung auf Platte gesichert")
	for level in [2, 3, 4]:
		_marks(scene, check, level)
	scene.free()
	for suffix in ["", ".bak", ".tmp", ".audio"]:
		if FileAccess.file_exists(file + suffix):
			DirAccess.remove_absolute(file + suffix)


func _marks(scene: Duel, check: Callable, level: int) -> void:
	var trip := Duel.Journey.new(1873)
	trip.returned = true
	trip.completed = true
	trip.shaft_cleared = level - 1
	trip.enter_shaft()
	var run := trip.run
	run.depth = 3
	run._enter(10, Duel.Dungeon.START, run.game.hero)
	run._wave = run._waves.size() - 1
	run.shaft_waves.mark(run._wave, run.game.room, run.game.hero_pos)
	run._setup_wave()
	run.shaft_combat.advance(0.1)
	scene.journey = trip
	scene._begin()
	var trial := run.shaft_combat.trial
	for zoom in [0.0, 1.0]:
		scene._overview = zoom
		scene._resize()
		scene._update_view(0.0)
		var crypt := scene.get_node("Crypt")
		for point in trial.anchors + [trial.tap, trial.post]:
			if point.is_finite():
				check.call(scene._world(point) in crypt._view_points, "Sicht auf Markierungen, Hahn und Pfeiler")
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = scene.camera.unproject_position(scene._world(trial.goal))
		scene._unhandled_input(click)
		check.call(not run.game.route.is_empty() and run.game.route[-1].is_equal_approx(trial.goal), "Freier Tritt anklickbar")

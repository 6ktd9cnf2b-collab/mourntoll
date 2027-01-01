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
			var grip: Vector2 = run.shaft_controls()[i].point
			var door := grip + Duel.Village.Paths.FRONT * 1.65
			check.call(hud.target_at(hud._screen(door, 1.08)) == id and hud.target_at(hud._screen(grip)) == id,
				"Türkerbe und Griff sind in beiden Zoomstufen erreichbar")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = hud._screen(run.shaft_controls()[0].point)
	scene._unhandled_input(click)
	for step in 50:
		run.advance(0.1)
	check.call(4 in run.connections() and run.shaft_story.thresholds() == 1, "Erste Schwelle per Klick")
	scene._portal()
	check.call(trip.visiting and trip.shaft_cleared == 0 and not trip.shaft_open(), "Torbesuch ohne Fortschrittsgewinn")
	scene._portal()
	check.call(not trip.visiting and scene.descent.shaft_story.thresholds() == 1, "Tor zurück zum geöffneten Riegel")
	check.call(scene.store.read().run.shaft_story.thresholds() == 1, "Bedienung auf Platte gesichert")
	_full_ground(scene, check)
	await _shortcut(scene, check)
	for level in [2, 3, 4]:
		_marks(scene, check, level)
	_supports(scene, check)
	await _ledger(scene, check)
	var trial := _last_gate(scene, 8)
	check.call(scene.shaft_props.has_node("Witnesses") and trial.game.enemies.size() == 1
		and trial.shaft_combat.threads.is_empty(), "Die Zeugen warten während des Kampfes außerhalb der Zielwahl")
	_water(scene, check)
	_shift(scene, check)
	scene.free()
	for suffix in ["", ".bak", ".tmp", ".audio"]:
		if FileAccess.file_exists(file + suffix):
			DirAccess.remove_absolute(file + suffix)


func _full_ground(scene: Duel, check: Callable) -> void:
	const Shop = preload("res://game/shop.gd")
	var run := scene.descent
	for i in 63:
		run.drop(Duel.Loot.make("tonic"))
	scene._portal()
	var merchant := Shop.new(Shop.GROCER)
	var bag := scene.journey.inventory
	for i in 2:
		check.call(merchant.buy(bag, merchant.stock[0]), "Torbesuch bei Enna")
	scene._portal()
	scene._toggle_bag()
	for item in bag.bag.keys():
		scene.panel._select(item)
		scene.panel._drop.pressed.emit()
	check.call("Boden voll" in scene.panel._notice and run.ground().size() == 64 and bag.bag.size() == 1,
		"Der zweite Kauf bleibt bei voller Ebene im Rucksack")
	scene.panel.close()
	run.visited.append_array([4, 5])
	run._enter(7, Vector2.ZERO, run.game.hero)
	var saved := scene.store.read()
	scene._restart()
	check.call(saved and saved.run.current == 7 and scene.descent.ground().size() == 1
		and scene.descent.floors[0].shaft_drops() == 64 and scene.journey.inventory.bag.size() == 1
		and scene.journey.inventory.gold == bag.gold, "R behält den Vorrat und jeden Einkauf genau einmal")


func _shortcut(scene: Duel, check: Callable) -> void:
	var run := scene.descent
	run._enter(Book.side_room(1), Vector2(-1, -1), run.game.hero)
	var hud := scene.get_node("HUD")
	for expected in [run.SHAFT_CONTROL, run.SHORTCUT]:
		scene._update_view(0.0)
		await scene.get_tree().process_frame
		await scene.get_tree().process_frame
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = hud._screen(Duel.Village.Paths.FRONT * 1.65, 0.6)
		check.call(hud.target_at(click.position) == expected, "Der Korb öffnet nach dem Keil den Rückweg")
		scene._unhandled_input(click)
		for step in 30:
			run.advance(0.1)
	check.call(run.current == 0, "Ein zweiter Klick auf den Korb führt zur Fährstufe")


func _marks(scene: Duel, check: Callable, level: int) -> void:
	var trip := Duel.Journey.new(1873)
	trip.returned = true
	trip.completed = true
	trip.shaft_cleared = level - 1
	trip.enter_shaft()
	var run := trip.run
	run.depth = 3
	run._enter(10, Duel.Dungeon.START, run.game.hero)
	_last_wave(run)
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
		var alternatives: Array[Vector2] = []
		if level == 3:
			alternatives.append(trial.tap)
		elif level == 4:
			alternatives.assign(trial.anchors)
			alternatives.append(trial.post.move_toward(trial.center, -1.0))
		for point in alternatives:
			var option := InputEventMouseButton.new()
			option.button_index = MOUSE_BUTTON_LEFT
			option.pressed = true
			option.position = scene.camera.unproject_position(scene._world(point))
			scene._unhandled_input(option)
			check.call(not run.game.route.is_empty() and run.game.route[-1].is_equal_approx(point),
				"Auch Hahn, freie Keile und Deckung hinter dem Pfeiler bleiben anklickbar")
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = scene.camera.unproject_position(scene._world(trial.goal))
		scene._unhandled_input(click)
		check.call(not run.game.route.is_empty() and run.game.route[-1].is_equal_approx(trial.goal), "Freier Tritt anklickbar")


# Baue die letzte Torhalle mit gültigen Vorarbeiten für Speicher- und R-Tests auf.
func _last_gate(scene: Duel, level: int) -> Duel.Descent:
	var trip := Duel.Journey.new(1873)
	trip.returned = true
	trip.completed = true
	trip.shaft_cleared = level - 1
	trip.enter_shaft()
	var run := trip.run
	var story := run.shaft_story
	for depth in 4:
		run.depth = depth
		run.visited.assign([0, 1, 2, 4, 5, 6, 8, 9])
		if depth < 3:
			run.visited.append(10)
		for room in [2, 6, 10]:
			if room not in run.visited:
				continue
			for i in 16:
				var slot := story.next_slot(run.shaft_floor(), room)
				if slot < 0:
					break
				story.advance(story.waiting())
				story.use(run.shaft_floor(), room, slot)
	run._enter(10, Duel.Dungeon.START, run.game.hero)
	scene.journey = trip
	scene._begin()
	scene._save()
	_last_wave(run)
	return run


func _last_wave(run: Duel.Descent) -> void:
	run._wave = run._waves.size() - 1
	run.shaft_waves.mark(run._wave, run.game.room, run.game.hero_pos)
	run._setup_wave()
	run.shaft_combat.advance(0.1)


func _lose(scene: Duel) -> void:
	scene._save()
	scene.descent.game.hero.hp = 0
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_R
	scene._input(key)


func _supports(scene: Duel, check: Callable) -> void:
	var run := _last_gate(scene, 5)
	var props := Duel.ShaftProps.new()
	props.build(run.shaft_story, 20, 10)
	var raised := props._bearer._weapon_arm.basis
	props.advance(1.5)
	check.call(props._bearer._weapon_arm.basis != raised and not props._bearer._weapon.visible,
		"Der lebende Träger senkt beide Arme und bleibt unbewaffnet")
	props.free()
	var before := run.shaft_story.save()
	for i in 4:
		run.game.hero_pos = run.shaft_combat.trial.goal
		run.shaft_combat.advance(3.0)
	check.call(run.shaft_combat.trial.secured == 2, "Zwei Stützen vor dem Querstoß")
	_lose(scene)
	var loaded := scene.store.read()
	check.call(loaded and loaded.run.current == 10 and loaded.run.guarded()
		and loaded.run.shaft_story.save() == before, "Speichern im Kampf erhält die Vorarbeiten")
	check.call(scene.descent != run and scene.descent._wave == 0 and scene.descent.shaft_story.save() == before,
		"R setzt nur den Raumkampf zurück")
	_last_wave(scene.descent)
	check.call(scene.descent.shaft_combat.trial.secured == 0 and scene.journey.shaft_cleared == 4,
		"Nach R beginnt der Endkampf ohne Stützen")


func _ledger(scene: Duel, check: Callable) -> void:
	var trip := Duel.Journey.new(1874)
	trip.returned = true
	trip.completed = true
	for item in 24:
		trip.inventory.pickup(Duel.Loot.make("tonic"))
	for chapter in [6, 7]:
		trip.shaft_cleared = chapter
		scene.journey = Duel.Checkpoint.decode(Duel.Checkpoint.encode(trip))
		scene._begin()
		await scene.get_tree().process_frame
		await scene.get_tree().process_frame
		var hud := scene.get_node("HUD")
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = hud._targets["shaft_log"].get_center()
		scene._unhandled_input(click)
		var reader := scene.reader
		check.call(reader.visible and reader._pages.size() == (1 if chapter == 6 else 5),
			"Abzüge erst nach der Heimkehr aus dem Zollhaus")
		if chapter == 7:
			for page in [3, 0, 2, 1, 3]:
				reader._select(page + 1)
				check.call(reader._body.text == Book.ledger(page)
					and reader._body.get_line_count() == 10 and reader._frame.position.y >= 0,
					"Zehn Abzüge auf jeder Seite, auch rückwärts")
			check.call(scene.journey.inventory.free_cells() == 0, "Kein Rucksackplatz für das Register nötig")
		reader.close()


func _water(scene: Duel, check: Callable) -> void:
	var trip := Duel.Journey.new(1873)
	trip.returned = true
	trip.completed = true
	trip.shaft_cleared = 8
	trip.enter_shaft()
	var stone := trip.run.shaft_combat.stone
	trip.run.game.hero_pos = stone
	trip = Duel.Checkpoint.decode(Duel.Checkpoint.encode(trip))
	check.call(trip and trip.run.game.hero_pos == stone and trip.run.shaft_combat.stone == stone,
		"Fortsetzen auf dem Hochstein")
	var run := trip.run
	var room := run.game.room
	var dry := false
	for exit in run.plan.neighbors(0):
		var door := room.door_point(run.plan.cell(exit) - run.plan.cell(0))
		dry = dry or not room.path(stone, door).is_empty()
	check.call(dry, "Vom Hochstein bleibt ein Weg zur Tür")
	run.depth = 2
	run.visited.assign([10])
	run._enter(10, Duel.Dungeon.START, run.game.hero)
	scene.journey = trip
	scene._begin()
	var water: ShaderMaterial = scene.get_node("Crypt/Glint").material_override
	for slot in 4:
		run.shaft_story.use(35, 10, slot)
		scene._show_devices()
		var dark := is_zero_approx(water.get_shader_parameter("energy"))
		check.call(dark == (slot in [1, 3]), "Schimmer folgt dem Schließen und der Ebbe")


func _shift(scene: Duel, check: Callable) -> void:
	var run := _last_gate(scene, 10)
	var before := run.shaft_story.save()
	for beat in 32:
		var trial := run.shaft_combat.trial
		if trial.secured == 3:
			break
		run.game.hero_pos = trial.goal
		run.shaft_combat.advance(3.0)
	check.call(run.shaft_combat.trial.secured == 3, "Drei Griffe vor der Wiederholung")
	_lose(scene)
	check.call(scene.descent != run and scene.descent.shaft_story.save() == before,
		"R erhält den freien Tritt und die leere Bank")
	_last_wave(scene.descent)
	check.call(scene.descent.shaft_combat.trial.secured == 0, "R setzt die Griffe zurück")
	var trip := Duel.Journey.new(1873)
	trip.returned = true
	trip.completed = true
	for cleared in [9, 10, 9]:
		trip.shaft_cleared = cleared
		var data := Duel.Checkpoint.encode(trip)
		scene.journey = Duel.Checkpoint.decode(data)
		scene._begin()
		var mill := scene.village.get_node("Mill")
		check.call(mill.get_node("LampReflection").visible
			and mill.get_node("SecondReflection").visible == (cleared < 10),
			"Nur nach der Übergabe wirft die Laterne ein einziges Spiegelbild")
		check.call(scene.village.has_node("HouseMarks/Shift") == (cleared == 10), "Schichtplan nach Fortsetzen")
		if cleared != 10:
			continue
		check.call(not scene.journey.shaft_open() and not scene.journey.enter_shaft(), "Keine elfte Schicht")
		for contract in [Duel.Journey.Contract.RECOVER, Duel.Journey.Contract.DEFEND]:
			check.call(Duel.Checkpoint.decode(data).accept(contract), "Aufträge bleiben zugänglich")
		for region in Duel.Dungeon.Expedition.IDS:
			var fresh := Duel.Checkpoint.decode(data)
			fresh.freed.assign([Duel.Dungeon.Expedition.FEN, Duel.Dungeon.Expedition.FROST])
			check.call(fresh.explore(region), "Bisherige Nebenpfade bleiben erreichbar")
		var home := Duel.Checkpoint.decode(data)
		home.freed.append(Duel.Dungeon.Expedition.FEN)
		check.call(home.explore(Duel.Dungeon.Mill.ID), "Schöpfwerk bleibt erreichbar")
		check.call(Duel.Checkpoint.decode(data).enter_arena(), "Arena bleibt erreichbar")
		scene.journey.depart()
		check.call(scene.journey.run and not scene.journey.run.shaft_story, "Freier Abstieg bleibt erreichbar")

extends RefCounted


func run(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene := preload("res://game/duel.tscn").instantiate()
	scene.store.path = "user://test-debris-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene.sound.muted = true
	scene.journey.depart()
	scene._begin()
	var props = scene.get("props")
	check.call(props != null, "Die Gruft enthält zerstörbare Gegenstände")
	if props:
		_check_room(scene, props, check)
	scene.sound.stop()
	scene.queue_free()
	await tree.process_frame


func _check_room(scene, props, check: Callable) -> void:
	var points: Array = props.intact.keys()
	var room = scene.game.room
	check.call(points.size() >= 8 and points.size() <= 16, "Begrenzte Zahl von Requisiten")
	var kinds := {}
	for p: Vector2 in points:
		kinds[props.intact[p].get_meta("kind")] = true
		check.call(room.walkable(p) and p.distance_to(scene.game.hero_pos) > 1, "Freier Standort")
	check.call(kinds.size() == 4, "Fass, Kiste, Grabstein und Knochenhaufen")
	scene._enter_room()
	check.call(points == props.intact.keys(), "Der Seed bestimmt die Standorte")
	var first: Vector2 = points.front()
	var route: PackedVector2Array = room.path(scene.game.hero_pos, first)
	var foe = scene.game.enemies[0]
	foe.pos = first
	scene._hit(0)
	check.call(not props.intact.has(first) and not props.flying.is_empty(), "Treffer sprengt Einzelteile ab")
	var count: int = props.flying.size()
	scene._hit(0)
	check.call(props.flying.size() == count, "Zerbrochenes zerfällt nur einmal")
	scene._open_pause()
	scene._physics_process(1.0)
	check.call(props.flying.front().age == 0.0, "Pause friert Trümmer ein")
	scene.pause_menu.close()
	props.advance(1.5)
	check.call(props.flying.is_empty() and not scene.bursts.marks.is_empty(), "Ruhende Trümmer und Spuren")
	var block: Rect2 = room.pillars.front()
	props.strike(block.get_center(), 2.5)
	check.call(scene.bursts.active.any(func(e): return e.kind == "chips"), "Steinsplitter am Pfeiler")
	check.call(not room.walkable(block.get_center()) and room.path(scene.game.hero_pos, first) == route,
		"Pfeiler bleibt Deckung und der Weg bleibt frei")
	var flame: Vector3 = scene.get_node("Crypt").braziers.front()
	props.strike(Vector2(flame.x, flame.z), 1.0)
	check.call(scene.bursts.active.any(func(e): return e.kind == "embers"), "Glut aus der Feuerschale")
	var free: Vector2 = props.intact.keys().back()
	scene.descent._place(preload("res://game/loot.gd").roll(15), free)
	check.call(not props.intact.has(free) and scene.descent.ground().size() == 1, "Beutel bleibt sichtbar")
	scene._enter_room()
	scene.game.wrath.charge = 8
	scene._ring()
	scene._physics_process(0.03)
	check.call(not props.intact.is_empty(), "Der Schall erreicht entlegene Requisiten später")
	for i in 80:
		scene._physics_process(1.0 / 60)
	check.call(props.intact.is_empty() and scene.bursts.active.size() <= 64, "Begrenzte Wellenwirkung")
	scene._clear_remains()
	check.call(props.get_child_count() == 0 and props.flying.is_empty() and scene.bursts.marks.is_empty(),
		"Kein Schutt aus dem vorigen Raum")

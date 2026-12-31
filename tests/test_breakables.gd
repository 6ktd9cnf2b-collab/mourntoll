extends RefCounted

const Duel = preload("res://game/duel.gd")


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
		_other_rooms(scene, props, check)
		_variants(scene, props, "crate", check)
		_variants(scene, props, "barrel", check)
		_variants(scene, props, "grave", check, 1)
		_variants(scene, props, "bones", check, 1)
		for region in ["fen", "frost", "grove"]:
			for index in [0, 3]:
				var kind := "ice" if region == "frost" else "stump"
				_variants(scene, props, kind, check, 1, region, index)
	_powder(scene, check)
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
	var debris = props.get_child(0).get_child(0)
	var settled: Transform3D = debris.transform
	props.advance(0.5)
	check.call(settled.origin.y < 0.1 and settled == debris.transform,
		"Die erste Daube liegt flach und ruht am Boden")
	var block: Rect2 = room.pillars.front()
	props.strike(block.get_center(), 2.5)
	check.call(scene.bursts.active.any(func(e): return e.kind == "chips"), "Steinsplitter am Pfeiler")
	check.call(not room.walkable(block.get_center()) and room.path(scene.game.hero_pos, first) == route,
		"Pfeiler bleibt Deckung und der Weg bleibt frei")
	var flame: Vector3 = scene.get_node("Crypt").braziers.front()
	props.strike(Vector2(flame.x, flame.z), 1.0)
	check.call(scene.bursts.active.any(func(e): return e.kind == "embers"), "Glut aus der Feuerschale")
	var free: Vector2 = props.intact.keys().back()
	scene.descent._place(preload("res://game/loot.gd").make("maul"), free)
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


func _other_rooms(scene, props, check: Callable) -> void:
	var crypt = scene.get_node("Crypt")
	for version in [1, 2, 3]:
		for depth in 3:
			var plan = preload("res://game/dungeon.gd").new(42 + depth, depth, version)
			var room = plan.room(plan.ENTRY)
			var stairs: Vector2 = plan.stairs(plan.ENTRY)
			crypt.build(room, plan.seed_value, stairs, false, depth)
			props.build(crypt, scene.bursts, room, plan.seed_value, plan.START, stairs)
			var sites: Array = props.intact.keys().filter(func(p):
				return props.intact[p].get_meta("slot", -1) < props.WALL_FIRST)
			check.call(sites.size() >= 4 and sites.all(func(p):
				return room.walkable(p) and crypt.floor_height(p) == 0 and p.distance_to(stairs) >= 4.1),
				"Freie Treppe und vier Arten auf Ebene %d, Generator %d" % [depth, version])
			if depth == 0:
				var wall: Rect2 = room.walls.front()
				var opposite := Vector2(wall.end.x + 0.5, -2.0)
				var behind := sites.filter(func(p): return p.x < wall.position.x and p.y < 0)
				props.strike(opposite, 18)
				check.call(not behind.is_empty() and behind.all(func(p): return props.intact.has(p)),
					"Ein gewöhnlicher Treffer dringt nicht durch eine Wand")
			scene._clear_remains()


func _variants(scene, props, kind: String, check: Callable, count := 4,
		region := "", index := 0) -> void:
	var seen := {}
	var crypt = scene.get_node("Crypt")
	const Dungeon = preload("res://game/dungeon.gd")
	var plan := Dungeon.new(42, 0, Dungeon.VERSION, region)
	var room := plan.room(index)
	var stairs := plan.stairs(index)
	crypt.build(room, plan.seed_value, stairs, false, 0)
	for seed_value in [42, 47, 53, 56, 61]:
		var expected := {}
		for wave in [false, true]:
			props.reset()
			props.build(crypt, scene.bursts, room, seed_value, plan.START, stairs)
			for point in props.intact.keys():
				var prop = props.intact[point]
				if prop.get_meta("kind") != kind:
					continue
				var form: int = prop.get_meta("variant", -1)
				if form < 0 or not prop is MeshInstance3D:
					check.call(false, "Fehlende Bauform für " + kind)
					return
				seen[form] = prop.mesh
				if wave:
					check.call(expected.get(point) == form, "Standort und Bauform bleiben stabil")
				else:
					expected[point] = form
				props.strike(point, 0.1, 0.0 if wave else -1.0)
				check.call(not props.intact.has(point) and prop.get_child_count() > 2,
					"Treffer löst modellierte Teile")
				var first = prop.get_child(0)
				var start: Transform3D = first.transform
				props.advance(0.23)
				check.call(not start.is_equal_approx(first.transform), "Bruchstück bewegt sich")
				props.advance(1.0)
				check.call(props.flying.is_empty(), "Flug endet")
				for part in prop.get_children():
					var lowest := INF
					for v: Vector3 in part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
						lowest = minf(lowest, (part.transform * v).y)
					var pos: Vector3 = prop.transform * part.position
					var ground: float = crypt.floor_height(Vector2(pos.x, pos.z))
					check.call(absf(lowest - ground) < 0.02,
						"Bruchstück ruht am Boden")
	check.call(seen.size() == count and seen.values().all(func(m): return seen.values().count(m) == 1),
		"%d verschiedene Modelle für %s" % [count, kind])
	props.reset()


func _powder(scene: Duel, check: Callable) -> void:
	scene.journey = scene.Journey.new(1873)
	scene.journey.depart()
	scene.descent.depth = 2
	scene.descent.restore(scene.Dungeon.ENTRY, [], true, 100)
	scene._start()
	var fire = scene.game.get("powder")
	if not fire:
		check.call(false, "Pulverfass fehlt")
		return
	var point: Vector2 = fire.POINTS[0]
	scene.game.hero_pos = point + Vector2.LEFT
	var gold: int = scene.journey.inventory.gold
	check.call(scene._approach_container(point), "Fass ist mit der Klinge erreichbar")
	for i in 25:
		scene._physics_process(1.0 / 60)
	scene._open_pause()
	var clock: float = fire.elapsed
	scene._physics_process(2.0)
	check.call(fire.burning(0) and fire.elapsed == clock, "Pause hält die Zündschnur an")
	scene.pause_menu.close()
	for i in 63:
		scene._physics_process(1.0 / 60)
	check.call(fire.spent(0) and scene.journey.inventory.gold == gold
		and not scene.descent.channel.warning, "Pulverfass gibt keine Münzen und zieht keinen Hebel")

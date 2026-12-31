extends RefCounted

const Journey = preload("res://game/journey.gd")
const Loot = preload("res://game/loot.gd")
const Hud = preload("res://art/hud.gd")
const Duel = preload("res://game/duel.gd")
const FloorState = preload("res://game/floor_state.gd")
const Dungeon = preload("res://game/dungeon.gd")


func run(check: Callable) -> void:
	_arena_reward(check)
	_distribution(check)
	var tree: SceneTree = Engine.get_main_loop()
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 11.6
	tree.root.add_child(camera)
	var hud := Hud.new()
	tree.root.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for origin: Vector2 in [Vector2(7.5, 6.5), Vector2(4.2, -6.5), Vector2(-2.2, -1)]:
		var trip := Journey.new(1873)
		trip.depart()
		var run := trip.run
		for foe in run.game.enemies:
			foe.fighter.take_damage(foe.fighter.hp)
		run.game.hero_pos = origin
		var focus := Vector3(origin.x, 0, origin.y)
		camera.look_at_from_position(focus + Duel.VAULT_OFFSET, focus)
		hud.reset(trip, run.game, camera)
		for i in 24:
			run.drop(Loot.make("tonic"))
		var spots: Array[Vector2] = []
		for item: Loot in run.ground():
			var point: Vector2 = run.ground()[item]
			check.call(not run.game.room.path(origin, point).is_empty(),
				"Fund bei %s ist erreichbar" % origin)
			check.call(spots.all(func(p: Vector2): return p.distance_to(point) >= 1.0),
				"Abgelegte Beutel bei %s halten Abstand" % origin)
			spots.append(point)
		hud.queue_redraw()
		await tree.process_frame
		for item: Loot in run.ground():
			var point: Vector2 = run.ground()[item]
			var cursor := camera.unproject_position(Vector3(point.x, 0.25, point.y))
			check.call(hud.target_at(cursor) == item, "Direkter Klick auf den Beutel bei %s" % point)
		for item: Loot in run.ground().keys():
			run.collect(item)
			for tick in 420:
				run.advance(1.0 / 60)
				if not run.ground().has(item):
					break
		check.call(run.ground().is_empty() and run.inventory.bag.size() == 24,
			"Alle abgelegten Gegenstände bei %s wieder aufgenommen" % origin)
	camera.queue_free()
	hud.queue_free()
	await tree.process_frame
	await _corner_clicks(tree, check)


func _distribution(check: Callable) -> void:
	var allowed := ["", "sharp", "resolve", "spring"]
	for depth in 3:
		if depth == 1:
			allowed.append_array(["rune", "echo"])
		elif depth == 2:
			allowed.append_array(["verdict", "bloodcast"])
		var counts := {}
		var stable := true
		for value in 1000:
			var offset := 104729 * depth + value
			var seed_value := offset * 31 + Dungeon.ENTRY + 101
			var item := Loot.at_depth(seed_value, depth, Loot.WEAPON)
			counts[item.affix] = counts.get(item.affix, 0) + 1
			stable = stable and item.slot == Loot.WEAPON and item.affix in allowed
			if value < 32:
				var old := FloorState.new(value, depth, 7)
				var floor := FloorState.new(value, depth)
				var exit := floor.reward(Dungeon.EXIT)
				var weapon := floor.reward(Dungeon.ENTRY)
				stable = stable and _key(exit) == _key(floor.reward(Dungeon.EXIT))
				stable = stable and _key(weapon) == _key(item)
				stable = stable and _key(old.reward(Dungeon.ENTRY)) == _key(Loot.roll(seed_value, Loot.WEAPON))
		print("Waffen an Eingang %d · " % (depth + 1), counts)
		check.call(stable and counts.size() == allowed.size(),
			"1.000 garantierte Waffen, alle Zusätze ab passender Tiefe, alte Würfe und Reihenfolge stabil")


func _key(item: Loot) -> Array:
	return [item.id, item.affix, item.bonus] if item else []


func _corner_clicks(tree: SceneTree, check: Callable) -> void:
	var duel := preload("res://game/duel.tscn").instantiate()
	duel.store.path = "user://test-corner-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	duel.sound.levels.path = duel.store.path + ".audio"
	tree.root.add_child(duel)
	duel.sound.muted = true
	duel.journey.depart()
	for foe in duel.game.enemies:
		foe.fighter.take_damage(foe.fighter.hp)
	duel.game.hero_pos = Vector2(7.5, 6.5)
	duel._begin()
	duel.set_physics_process(false)
	var items := [Loot.make("tonic"), Loot.make("mail")]
	for item in items:
		duel.descent.drop(item)
	items.reverse()
	for item in items:
		await tree.process_frame
		var point: Vector2 = duel.descent.ground()[item]
		var cursor: Vector2 = duel.camera.unproject_position(duel._world(point) + Vector3.UP * 0.25)
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = tree.root.get_final_transform() * cursor
		event.pressed = true
		tree.root.push_input(event)
		event.pressed = false
		tree.root.push_input(event)
		for tick in 60:
			duel._physics_process(1.0 / 60)
			if duel.panel.visible:
				break
		check.call(duel.journey.inventory.bag.has(item), "Die Bedienleiste fängt den Klick in der Ecke nicht ab")
		duel.panel.hide()
	var path: String = duel.store.path
	duel.sound.stop()
	duel.queue_free()
	await tree.process_frame
	for suffix in ["", ".bak"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)


func _arena_reward(check: Callable) -> void:
	var trip := Journey.new(13)
	if not trip.has_method("enter_arena"):
		return
	while trip.inventory.free_cells() > 0:
		trip.inventory.pickup(Loot.make("tonic"))
	trip.enter_arena(5)
	var run := trip.run
	var arena = run.get("arena")
	var expected: Loot = arena.reward()
	run.auto_gear = true
	run.game.warden.take_damage(9999)
	run.advance(0.01)
	check.call(run.ground().size() == 1 and not run.next_wave() and not trip.leave_arena(),
		"Voller Rucksack lässt den Bossfund bis zur ausdrücklichen Entscheidung liegen")
	var item: Loot = run.ground().keys()[0]
	check.call(item.title == expected.title and item.rare == expected.rare and arena.chance() == 25,
		"Der fünfte Sieg liefert die vorherbestimmte Ausrüstung")
	for bottle in trip.inventory.bag.keys():
		trip.inventory.drop(bottle)
	run.move_to(run.ground()[item])
	for i in 300:
		run.advance(1.0 / 60)
	check.call(item in trip.inventory.bag and run.next_wave() and run.arena.wave == 6,
		"Nach dem Aufräumen lässt sich das Stück ohne neues Fenster mitnehmen")
	for wave in [10, 15, 30, 35]:
		var other := Journey.new(13)
		other.enter_arena(wave)
		check.call(other.run.arena.chance() == mini(75, 15 + wave * 2),
			"Seltene Bossbeute bis 75 Prozent · %d" % wave)

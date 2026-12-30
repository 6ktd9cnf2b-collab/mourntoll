extends RefCounted

const Journey = preload("res://game/journey.gd")
const Loot = preload("res://game/loot.gd")
const Hud = preload("res://art/hud.gd")
const Duel = preload("res://game/duel.gd")


func run(check: Callable) -> void:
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

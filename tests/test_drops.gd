extends RefCounted

const Journey = preload("res://game/journey.gd")
const Loot = preload("res://game/loot.gd")
const Hud = preload("res://art/hud.gd")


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
		run.game.warden.hp = 0
		run.game.hero_pos = origin
		var focus := Vector3(origin.x, 0, origin.y)
		camera.look_at_from_position(focus + Vector3(12, 14, 12), focus)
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

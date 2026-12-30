extends RefCounted

const Crypt = preload("res://art/crypt.gd")
const Descent = preload("res://game/descent.gd")
const Dungeon = preload("res://game/dungeon.gd")


func run(check: Callable) -> void:
	var run := Descent.new(1873)
	for depth in Descent.DEPTHS:
		run.depth = depth
		for index in Dungeon.CHAMBER + 1:
			if index == Dungeon.CHAMBER and depth != Descent.DEPTHS - 1:
				continue
			run.restore(index, [], false, 100)
			var room := run.game.room
			var spawn := run.game.hero_pos
			for destination in run.connections():
				var point := run.threshold(destination)
				check.call(not room.path(spawn, point).is_empty() and point.length() > 8,
					"Ebene %d, Raum %d führt bis zur entfernten Schwelle %d" % [depth, index, destination])
			var reach := 18.0 if index == Dungeon.HUB else (10.0 if index == Dungeon.CACHE else 14.0)
			check.call(not room.path(spawn, Vector2(reach, 0)).is_empty()
				and not room.path(spawn, Vector2(-reach, 0)).is_empty(),
				"Beide Seitenschiffe in Raum %d auf Ebene %d sind begehbar" % [index, depth])
		_entrance(run.plan, depth, check)
	await _camera(check)


func _entrance(plan: Dungeon, depth: int, check: Callable) -> void:
	var crypt := Crypt.new()
	var room := plan.room(Dungeon.ENTRY)
	var landing := plan.stairs(Dungeon.ENTRY)
	crypt.build(room, plan.seed_value, landing, false, depth)
	var well := crypt.get_node_or_null("DarkWell")
	check.call(well != null and well.has_node("Water"), "Im Eingang schimmert das Wasser im Brunnenschacht")
	var left := Vector2(-10, -0.75)
	var right := Vector2(-5.95, -0.75)
	check.call(not room.clear(left, right) and room.path(left, right).size() > 1,
		"Der Brunnen sperrt die Schlagbahn, lässt sich aber umgehen")
	check.call(crypt.has_node("Gate") and not room.walkable(landing + Vector2.UP),
		"Das Tor hinter der obersten Stufe ist ein Hindernis")
	check.call(crypt.floor_height(landing) > 0.8 and crypt.floor_height(landing + Vector2.RIGHT) > 0.8
		and crypt.floor_height(landing + Vector2.DOWN * 2.5) < 0.3,
		"Der breite Treppenlauf führt vom Hallenboden aufs Podest")
	crypt.set_loot(PackedVector2Array([landing]))
	check.call(crypt._loot.get_child(0).position.y > 0.8, "Auch ein abgelegter Beutel steht auf dem Podest")
	check.call(crypt.find_children("*", "OmniLight3D", true, false).size() <= 8,
		"Das Licht der Halle bleibt im Budget des Mobile-Renderers")
	crypt.free()


func _camera(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene := preload("res://game/duel.tscn").instantiate()
	scene.store.path = "user://test-hall-%d.json" % OS.get_process_id()
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene.sound.muted = true
	scene.journey.depart()
	scene.game.warden.hp = 0
	scene._begin()
	var hud := scene.get_node("HUD")
	for edge in [Vector2(15, -13), Vector2(-15, 13)]:
		scene.game.hero_pos = edge
		scene._update_view(1.0)
		await tree.process_frame
		await tree.process_frame
		var field := tree.root.get_visible_rect()
		check.call(field.grow(-150).has_point(scene.camera.unproject_position(scene.hero.position)),
			"In der entfernten Hallenecke bleibt die Figur im Bild")
		for index in scene.descent.connections():
			var label: Rect2 = hud._targets[index]
			check.call(field.encloses(label) and hud.target_at(label.get_center()) == index,
				"Der Wegweiser zur entfernten Schwelle %d bleibt anklickbar" % index)
	scene.sound.stop()
	scene.queue_free()
	await tree.process_frame

extends RefCounted

const Figure = preload("res://art/figure.gd")
const Collapse = preload("res://art/collapse.gd")
const Hall = preload("res://game/hall.gd")
const Room = preload("res://game/room.gd")
const Dungeon = preload("res://game/dungeon.gd")
const STEP := 1.0 / 60.0


func run(check: Callable) -> void:
	var orders := {}
	for value in 48:
		var order := Collapse.order(value)
		orders[str(order)] = true
		check.call(order == Collapse.order(value) and order.has(0) and order.has(1) and order.has(2)
			and order.size() == 3, "Jede Variante einmal je Abstieg, Seed %d" % value)
	check.call(orders.size() == 6, "Alle Reihenfolgen sind möglich")
	for kind in ["skeleton_sword", "skeleton_pike", "skeleton_axe"]:
		var poses: Array[Vector3] = []
		for mode in Collapse.Mode.size():
			poses.append(_fall(kind, mode, check))
		check.call(poses[0].distance_to(poses[1]) > 0.3 and poses[1].distance_to(poses[2]) > 0.3
			and poses[0].distance_to(poses[2]) > 0.3, "Drei verschiedene Flugbahnen für " + kind)
	_edges(check)
	await _waves(check)


func _impacts(scene, check: Callable) -> void:
	var fx = scene.get("bursts")
	check.call(fx != null, "Treffer und Zerfall haben eine gemeinsame Effektgruppe")
	if fx:
		for kind in ["gnome", "troll", "vampire"]:
			fx.impact(kind, Vector3.ZERO, Vector3.RIGHT, true)
			fx.advance(0.1)
			check.call(fx.mesh.get_surface_count() > 0, "Sichtbarer Zerfall für " + kind)
			fx.advance(2.0)
			check.call(fx.active.is_empty(), "Flugbewegungen enden für " + kind)
		check.call(not fx.marks.is_empty(), "Spuren bleiben nach dem Treffer")
		fx.reset()
		check.call(fx.marks.is_empty(), "Raumwechsel entfernt Spuren")


func _fall(kind: String, mode: int, check: Callable) -> Vector3:
	var tree: SceneTree = Engine.get_main_loop()
	var f := Figure.new(true, kind)
	tree.root.add_child(f)
	f.position = Vector3(3.0, 0.84, -2.0)
	f.rotation.y = 0.73
	f.pose(0.1, false, 0.78, -1, false)
	f.hit(Vector3.RIGHT)
	var parts: Array = f.anatomy.bones.values()
	parts.append(f._weapon)
	if f.anatomy.helmet:
		parts.append(f.anatomy.helmet)
	if f._arrow:
		parts.append(f._arrow)
	var before := {}
	for part in parts:
		before[part] = part.global_transform
	var remains := f.shatter(mode, 42, func(_point: Vector2): return 0.84)
	var intact: bool = f.anatomy.bones.is_empty() and not f._hips.visible
	for part in parts:
		intact = intact and part.get_parent() == remains and part.global_transform.is_equal_approx(before[part])
	check.call(intact, "Alle 206 Knochen und die Ausrüstung starten in der Trefferpose")
	remains.advance(0.001)
	var jump := 0.0
	for part in parts:
		jump = maxf(jump, part.global_position.distance_to(before[part].origin))
	check.call(jump < 0.03, "Kein Sprung beim Lösen für %s / %d (%.3f m)" % [kind, mode, jump])
	remains.advance(STEP - 0.001)
	for i in 20:
		remains.advance(STEP)
	var position: Vector3 = remains.get_node("Frontal").global_position
	check.call(f._weapon.global_transform != before[f._weapon], "Waffe löst sich aus der Hand")
	remains.advance(2.0)
	var settled := {}
	var moved := true
	var grounded := true
	for part in remains.get_children():
		var bounds: AABB = part.global_transform * part.mesh.get_aabb()
		grounded = grounded and absf(bounds.position.y - 0.84) < 0.014
		settled[part] = part.global_transform
		if before.has(part):
			moved = moved and not part.global_transform.is_equal_approx(before[part])
	check.call(moved and grounded, "Einzelteile und Waffe liegen auf dem Podest, %s / %d" % [kind, mode])
	if f._arrow:
		check.call(f._weapon.get_blend_shape_value(0) == 0.0, "Gefallener Bogen ist entspannt")
	remains.advance(1.0)
	var still := true
	for part in settled:
		still = still and part.global_transform == settled[part]
	check.call(still, "Am Boden ruhende Teile zittern nicht")
	f.free()
	return position


func _edges(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var hall := Hall.new(Vector2(28, 22), Vector2(0, -6), 0, false)
	var room := Room.new(0, [], 0, hall)
	for kind in ["skeleton_sword", "skeleton_pike", "skeleton_axe"]:
		for mode in 3:
			for spot in [Vector2(0, -4.32), Vector2(13.55, 0)]:
				var f := Figure.new(true, kind)
				tree.root.add_child(f)
				f.position = Vector3(spot.x, hall.floor_height(spot), spot.y)
				f.hit(Vector3.RIGHT)
				var pieces := f.shatter(mode, 391, hall.floor_height, room)
				pieces.advance(2.5)
				check.call(_clear(f._weapon, spot, room),
					"Waffe vor der Wand und auf den Stufen, %s / %s / %d" % [kind, spot, mode])
				f.free()


func _clear(weapon: MeshInstance3D, spot: Vector2, room: Room) -> bool:
	var vertices: PackedVector3Array = weapon.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for point in vertices:
		var world := weapon.global_transform * point
		var ground := Vector2(world.x, world.z)
		if not room.clear(spot, ground) or world.y < room.hall.floor_height(ground):
			return false
	return true


func _waves(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene := preload("res://game/duel.tscn").instantiate()
	scene.store.path = "user://test-collapse-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	_impacts(scene, check)
	scene.set_physics_process(false)
	scene.sound.muted = true
	scene.journey.depart()
	scene.descent.depth = 2
	var known: Array[int] = []
	scene.descent.restore(Dungeon.EXIT, known, true, 100)
	scene._begin()
	scene.game.hero_pos = scene.game.warden_pos
	scene.game.warden.hp = 1
	scene._cast()
	scene._physics_process(STEP)
	check.call(scene._remains.size() == 1 and scene.warden.visible,
		"Tödliche Fähigkeit zerlegt nur das Skelett, sein Begleiter bleibt stehen")
	var debris = scene._remains[0]
	var skull: Node3D = debris.get_node("Frontal")
	var start := skull.global_transform
	scene._open_pause()
	scene._physics_process(0.5)
	check.call(skull.global_transform == start, "Pause hält auch die Knochen an")
	scene.pause_menu.hide()
	scene.game.hero_pos = scene.game.warden_pos
	scene.game.warden.hp = 1
	scene.journey.skills.reset()
	scene._cast()
	for tick in 68:
		scene._physics_process(STEP)
	check.call(scene._remains.size() == 1 and is_instance_valid(skull) and skull.global_transform != start
		and scene.warden.anatomy.bones.size() == 206, "Nächste Welle lässt die alten Knochen liegen")
	scene.descent.restore(Dungeon.HUB, known, false, 100)
	check.call(scene._remains.is_empty() and not is_instance_valid(skull), "Raumwechsel räumt Einzelteile weg")
	scene.sound.stop()
	scene.queue_free()
	await tree.process_frame

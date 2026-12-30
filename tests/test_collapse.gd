extends RefCounted

const Figure = preload("res://art/figure.gd")
const Dungeon = preload("res://game/dungeon.gd")
const STEP := 1.0 / 60.0


func run(check: Callable) -> void:
	var probe := Figure.new(true, "skeleton_sword")
	check.call(probe.has_method("shatter"), "Skelett kann aus der aktuellen Pose zerfallen")
	var ready := probe.has_method("shatter")
	probe.free()
	if not ready:
		return
	var collapse = load("res://art/collapse.gd")
	var orders := {}
	for value in 48:
		var order: Array = collapse.order(value)
		orders[str(order)] = true
		check.call(order == collapse.order(value) and order.has(0) and order.has(1) and order.has(2)
			and order.size() == 3, "Jede Variante einmal je Abstieg, Seed %d" % value)
	check.call(orders.size() == 6, "Alle Reihenfolgen sind möglich")
	for kind in ["skeleton_sword", "skeleton_pike", "skeleton_axe"]:
		var poses := []
		for mode in 3:
			poses.append(_fall(kind, mode, check))
		check.call(poses[0].distance_to(poses[1]) > 0.3 and poses[1].distance_to(poses[2]) > 0.3
			and poses[0].distance_to(poses[2]) > 0.3, "Drei verschiedene Flugbahnen für " + kind)
	await _waves(check)


func _fall(kind: String, mode: int, check: Callable) -> Vector3:
	var tree: SceneTree = Engine.get_main_loop()
	var f = Figure.new(true, kind)
	tree.root.add_child(f)
	f.position = Vector3(3.0, 0.84, -2.0)
	f.rotation.y = 0.73
	f.pose(0.1, false, 0.78, -1, false)
	f.hit(Vector3.RIGHT)
	var parts: Array = f.anatomy.bones.values()
	parts.append(f._weapon)
	if f._arrow:
		parts.append(f._arrow)
	var before := {}
	for part in parts:
		before[part] = part.global_transform
	var remains = f.shatter(mode, 42, func(_point: Vector2): return 0.84)
	var intact: bool = f.anatomy.bones.is_empty() and not f._hips.visible
	for part in parts:
		intact = intact and part.get_parent() == remains and part.global_transform.is_equal_approx(before[part])
	check.call(intact, "Alle 206 Knochen und die Ausrüstung starten in der Trefferpose")
	for i in 21:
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


func _waves(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene := preload("res://game/duel.tscn").instantiate()
	scene.store.path = "user://test-collapse-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene.sound.muted = true
	scene.journey.depart()
	scene.descent.depth = 2
	scene.descent.restore(Dungeon.EXIT, [], true, 100)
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
	scene.descent.restore(Dungeon.HUB, [], false, 100)
	check.call(scene._remains.is_empty() and not is_instance_valid(skull), "Raumwechsel räumt Einzelteile weg")
	scene.sound.stop()
	scene.queue_free()
	await tree.process_frame

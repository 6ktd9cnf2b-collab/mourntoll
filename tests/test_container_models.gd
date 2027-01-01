extends RefCounted

const Props = preload("res://art/breakables.gd")
const Village = preload("res://art/village.gd")
const Crypt = Props.Crypt
const Dungeon = Props.Dungeon


func run(check: Callable) -> void:
	var props := Props.new()
	var crypt := Crypt.new()
	var effects := Props.Effects.new()
	var tree: SceneTree = Engine.get_main_loop()
	var village := Village.new()
	tree.root.add_child(village)
	_rooms(props, crypt, effects, check)
	_town(props, village, effects, check)
	village.free()
	effects.free()
	crypt.free()
	props.free()


func _containers(props: Props) -> Dictionary:
	var ids := {}
	for point: Vector2 in props.intact:
		var model: MeshInstance3D = props.intact[point]
		if model.get_meta("kind") in ["barrel", "crate"]:
			ids[point] = model.get_meta("slot", -1)
	return ids


func _rooms(props: Props, crypt: Crypt, effects: Props.Effects, check: Callable) -> void:
	var plan := Dungeon.new(1873, 1)
	var room := plan.room(Dungeon.HUB)
	crypt.build(room, 1874, Vector2.INF, false, 1)
	props.build(crypt, effects, room, 1874, room.arrival(room.doors[0]), Vector2.INF)
	check.call(props.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		and props.material_override.shader == preload("res://art/contact.gdshader")
		and props.multimesh.mesh is PlaneMesh
		and props.multimesh.visible_instance_count == props.intact.size(),
		"Alle intakten Requisiten teilen sich einen Zeichenaufruf für ihre Bodenschatten")
	var ids := _containers(props)
	var slots := ids.values()
	check.call(slots.size() > 8 and slots.all(func(slot: int):
		return slot >= 0 and slot < 22 and slots.count(slot) == 1),
		"Freie Behälter und Fässer am Stollenrand haben verschiedene Nummern")
	if 16 not in slots or 0 not in slots:
		check.call(false, "Reguläre und randständige Behälter sind vorhanden")
		return
	props.reset()
	props.build(crypt, effects, room, 1874, room.arrival(room.doors[1]), Vector2.INF)
	check.call(ids == _containers(props), "Die Ankunftstür ändert keine Beutenummern")
	var edge: Vector2 = ids.find_key(16)
	var shots: Array[int] = []
	var record := func(slot: int, point: Vector2):
		check.call(not props.intact.has(point), "Signale folgen dem Entfernen der Modelle")
		shots.append(slot)
	props.broken.connect(record)
	var barrel := props.intact[edge]
	props.shatter(edge, edge.move_toward(Vector2.ZERO, 0.92))
	props.shatter(edge, edge)
	check.call(props.multimesh.visible_instance_count == props.intact.size(),
		"Der Bodenschatten verschwindet beim ersten Treffer mit dem Fass")
	check.call(shots == [16] and props.flying.size() == 1, "Das Stollenfass bricht nur einmal")
	props.advance(1.0)
	var scattered := false
	for piece in barrel.get_children():
		var rest: Transform3D = barrel.transform * piece.transform
		var point := Vector2(rest.origin.x, rest.origin.z)
		scattered = scattered or point.distance_to(edge) > 0.2
		var low := INF
		for vertex in piece.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			low = minf(low, (rest * vertex).y)
		check.call(room.clear(edge, point) and absf(low - crypt.floor_height(point)) < 0.02,
			"Die verkleinerten Dauben liegen vor der Wand auf Bodenhöhe")
	check.call(scattered, "Die Teile lösen sich auch am Stollenrand voneinander")
	var mask := (1 << 16) | (1 << 0)
	props.reset()
	props.build(crypt, effects, room, 1874, Dungeon.START, Vector2.INF)
	props.restore(mask)
	check.call(props.multimesh.visible_instance_count == props.intact.size(),
		"Beim Wiederaufbau bleiben keine Schatten geleerter Behälter zurück")
	ids.erase(edge)
	ids.erase(ids.find_key(0))
	check.call(_containers(props) == ids and shots == [16], "Wiederaufbau ersetzt keine geleerten Behälter")
	shots.clear()
	var wave := Props.Wrath.new()
	wave.origin = Vector2.ZERO
	wave.elapsed = wave.DURATION
	props.resonate(wave, 0.0)
	var expected := 0
	for point: Vector2 in ids:
		if point.length() <= wave.RANGE:
			expected += 1
			check.call(shots.count(ids[point]) == 1, "Die Welle meldet jeden Behälter genau einmal")
	check.call(shots.size() == expected, "Grabsteine und Knochen bringen keine Behälterbeute")
	check.call(props.multimesh.visible_instance_count == props.intact.size(),
		"Die Schallwelle entfernt auch die Schatten von Grabsteinen und Knochen")
	props.broken.disconnect(record)
	props.reset()


func _town(props: Props, village: Village, effects: Props.Effects, check: Callable) -> void:
	props.town(village, effects)
	var before := _containers(props)
	check.call(before.values() == [0, 1, 2, 3], "Vier Dorffässer mit festen Nummern")
	for point: Vector2 in before:
		var near := Village.Paths.approach(point)
		check.call(Village.walkable(near) and point.distance_to(near) < 1.3 and not Village.walkable(point)
			and not Village.path(Village.START, near).is_empty(),
			"Dorffass vom Platz erreichbar, Wege bleiben frei")
		var radius := props.intact[point].mesh.get_aabb().size.x * 0.5
		for peer: Vector2 in before:
			if before[peer] < before[point]:
				var other := props.intact[peer].mesh.get_aabb().size.x * 0.5
				check.call(point.distance_to(peer) > radius + other, "Keine überlappenden Dorffässer")
	var signals: Array[int] = []
	props.broken.connect(func(slot: int, _point: Vector2):
		signals.append(slot)
		# Das Ablegen von Beute kann benachbarte Requisiten ausblenden.
		props.clear_loot(PackedVector2Array(before.keys())))
	props.strike(Vector2.ZERO, 12.0)
	check.call(props.multimesh.visible_instance_count == 0, "Kein Schatten unter fliegenden Dauben")
	check.call(signals == [0, 1, 2, 3] and props.flying.size() == 4,
		"Ein Treffer mit mehreren Fässern meldet alle vor dem Aufräumen erfassten Ziele")
	props.advance(1.0)
	check.call(props.flying.is_empty(), "Die Dauben kommen auch ohne Gewölbe zur Ruhe")
	props.reset()
	props.town(village, effects)
	props.restore(5)
	check.call(props.multimesh.visible_instance_count == 2, "Nur volle Fässer werfen Schatten")
	check.call(_containers(props).values() == [1, 3], "Nur volle Fässer kehren ins Dorf zurück")
	props.clear_loot(PackedVector2Array([before.find_key(1)]))
	check.call(props.multimesh.visible_instance_count == 1, "Beute räumt auch den Bodenschatten weg")
	props.reset()
	check.call(props.multimesh.visible_instance_count == 0, "Keine Bodenschatten nach dem Raumwechsel")
	props.town(village, effects)
	check.call(_containers(props) == before and props.get_child_count() == 4,
		"Eine neue Reise beginnt im selben Dorf ohne doppelte oder fehlende Fässer")

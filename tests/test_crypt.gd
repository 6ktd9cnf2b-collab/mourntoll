extends RefCounted

const Room = preload("res://game/room.gd")
const Duel = preload("res://game/duel.gd")


# Der Headless-Renderer liefert für MultiMesh nur Identitätstransformationen.
# Deshalb lesen wir die tatsächlichen Steine direkt vor der Übergabe an Godot.
class Probe extends "res://art/crypt.gd":
	var stones: Dictionary[MultiMeshInstance3D, Array] = {}

	func _batch() -> MultiMeshInstance3D:
		var shapes := _boxes.duplicate()
		for mesh in _models:
			var bounds := mesh.get_aabb()
			var unit := Transform3D(Basis.from_scale(bounds.size), bounds.get_center())
			for at in _models[mesh].transforms:
				shapes.append(at * unit)
		var group := super._batch()
		stones[group] = shapes
		return group

	func has_stone(point: Vector3) -> bool:
		var cube := AABB(-Vector3.ONE * 0.5, Vector3.ONE)
		for group in stones:
			if group.visible:
				var local := group.transform.affine_inverse() * point
				for stone: Transform3D in stones[group]:
					if cube.has_point(stone.affine_inverse() * local):
						return true
		return false


func run(check: Callable) -> void:
	var crypt := Probe.new()
	_static_sections(crypt, check)
	var directions: Array[Vector2i] = [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN, Vector2i.RIGHT]
	var ray := -Duel.VAULT_OFFSET.normalized()
	var ground := Vector2.ZERO
	for variant in [0, 1]:
		var room := Room.new(variant, directions.slice(variant * 2, variant * 2 + 2))
		var stairs := Vector2(-5.8, 3.8) if variant == 0 else Vector2(4.8, -3.8)
		crypt.stones.clear()
		crypt.build(room, 1873, stairs, variant == 1)
		for direction in directions:
			var threshold := room.door_point(direction)
			var edge := threshold + Vector2(direction) * 0.7
			for offset in [-0.86, 0.0, 0.86]:
				var sample := edge + Vector2(direction).orthogonal() * float(offset)
				var blocked := crypt.has_stone(Vector3(sample.x, 0.19, sample.y))
				check.call(blocked == (direction not in room.doors),
					"Mauerwerk in Raum %d bei %s entspricht dem Grundriss" % [variant, sample])
		check.call(crypt.has_stone(Vector3(stairs.x, 0.06, stairs.y)),
			"Die Treppe steht am Interaktionspunkt in Raum %d" % variant)
		check.call(is_equal_approx(crypt.floor_height(stairs), 0.16),
			"Die Figur steht auf dem mittleren Tritt")
		# Der Randstreifen liegt vier Millimeter über der Stufe.
		var trim := Vector3(stairs.x + 0.4, 0.164, stairs.y + 0.125)
		var base: Vector3 = Plane(Vector3.UP).intersects_ray(trim, ray)
		ground = Vector2(base.x, base.z)
		check.call(crypt.pick_floor(ground, ray).is_equal_approx(Vector2(trim.x, trim.z)),
			"Der sichtbare Rand der Stufe hat Vorrang vor dem Stein darunter")
		crypt.set_loot(PackedVector2Array([stairs]))
		check.call(crypt._loot.get_child_count() == 1
			and is_equal_approx(crypt._loot.get_child(0).position.y, crypt.floor_height(stairs)),
			"Der Beutel steht auf der Stufe")
	crypt.build(Room.new(3), 1874, Vector2.INF, false)
	check.call(crypt.pick_floor(ground, ray) == ground, "Die alte Treppe fängt keine Klicks mehr ab")
	check.call(crypt._loot.get_child_count() == 0 and crypt.floor_height(Vector2(4.8, -3.8)) == 0,
		"Beim Wechsel in einen Raum ohne Treppe verschwinden alte Beutel und Stufen")
	_depths(crypt, check)
	_architecture(crypt, check)
	_layouts(crypt, check)
	_landmarks(crypt, check)
	_still_view(crypt, check)
	_halls(crypt, check)
	_chamber(crypt, check)
	crypt.free()
	await _lighting(check)


func _static_sections(crypt: Probe, check: Callable) -> void:
	for x in [-12, -11, 10, 11]:
		crypt._box(Vector3(x, 0, 0), Vector3.ONE, Color.WHITE)
	var expected := crypt._boxes.duplicate()
	crypt._static_batches()
	var actual: Array[Transform3D] = []
	for group in crypt.stones:
		actual.append_array(crypt.stones[group])
	check.call(crypt.stones.size() == 2 and actual == expected and crypt._boxes.is_empty()
		and crypt._colors.is_empty(), "Getrennte Lichtbereiche behalten jeden Stein genau einmal")


func _lighting(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene: Duel = preload("res://game/duel.tscn").instantiate()
	scene.store.path = "user://test-light-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene.sound.muted = true
	scene.journey.depart()
	scene._begin()
	var spot := scene.get_node_or_null("Crypt/AttackLight") as SpotLight3D
	check.call(spot != null and not spot.visible, "Kein Kampflicht vor dem Ausholen")
	if spot:
		var foe := scene.game.enemies[0]
		foe.begin_attack(scene.game.hero_pos, scene.game.hero_pos, scene.game.room)
		scene._update_view(0.1)
		var focus := scene._world(foe.pos) + Vector3.UP
		check.call(spot.visible and (-spot.basis.z).is_equal_approx(spot.position.direction_to(focus))
			and spot.light_cull_mask == Duel.Figure.SHADOW_LAYER and scene.threat.visible,
			"Das Streiflicht hebt den Angreifer hervor und lässt den Warnkreis frei")
		scene.sound.levels.bright = false
		scene._update_view(0.1)
		check.call(not spot.visible and scene.threat.visible, "Gedämpft bleibt die Flächenwarnung allein")
		scene.sound.levels.bright = true
		foe.fighter.interrupt()
		scene._update_view(0.1)
		check.call(not spot.visible, "Bei Abbruch erlischt das Licht ohne Nachlauf")
	scene.sound.stop()
	scene.queue_free()
	await tree.process_frame


func _depths(crypt: Probe, check: Callable) -> void:
	var room := Room.new(1, [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN, Vector2i.RIGHT])
	var stairs := Vector2(4.8, -3.8)
	for depth in [1, 2, 0]:
		crypt.stones.clear()
		crypt.build(room, 1873, stairs, true, depth)
		for direction in room.doors:
			var threshold := room.door_point(direction) + Vector2(direction) * 0.7
			for offset: float in [-0.86, 0.0, 0.86]:
				var sample := threshold + Vector2(direction).orthogonal() * offset
				for height: float in [0.19, 1.0, 1.8]:
					check.call(not crypt.has_stone(Vector3(sample.x, height, sample.y)),
						"Ebene %d lässt den Durchgang %s frei" % [depth + 1, direction])
		check.call(crypt.has_node("SaltVeins") == (depth == 1)
			and crypt.has_node("CastingChannels") == (depth == 2),
			"Beim Ebenenwechsel wechseln auch die Bodeneinlagen")
		check.call(crypt.has_node("Bell") == (depth == 2), "Nur der letzte Ausgang trägt die Glocke")
		check.call(crypt._obstacles.size() == room.pillars.size() and is_equal_approx(crypt.floor_height(stairs), 0.16),
			"Grundriss und Treppenhöhe bleiben erhalten")
	crypt.build(room, 1873, Vector2(-5.8, 3.8), false, 2)
	check.call(not crypt.has_node("Bell"), "Die Eingangstreppe führt nicht zur Glockenkammer")


func _architecture(crypt: Probe, check: Callable) -> void:
	var room := Room.new(0, [Vector2i.UP])
	var stairs := Vector2(-5.8, 3.8)
	var blocks := room.pillars + room.walls
	var forms := {}
	for depth in 3:
		crypt.stones.clear()
		crypt.build(room, 13, stairs, false, depth)
		var layout := crypt.stones.values()
		if crypt._obstacles.size() != blocks.size():
			check.call(false, "Jede Säule und Trennwand muss einzeln ausblendbar sein")
			continue
		for i in blocks.size():
			var obstacle := crypt._obstacles[i]
			var rect := blocks[i]
			var behind := rect.get_center() - Vector2.ONE * 1.5
			crypt.reveal([Vector3(behind.x, 0, behind.y)], Duel.VAULT_OFFSET)
			check.call(not obstacle.visible and _base_matches(crypt, rect),
				"Ebene %d gibt die Sicht frei und behält den Sockel bei %s" % [depth + 1, rect])
			crypt.reveal([], Duel.VAULT_OFFSET)
			var shape := crypt.stones[obstacle]
			check.call(obstacle.visible and not shape.is_empty(), "Der Aufbau bei %s kehrt zurück" % rect.get_center())
			var previous: Array = forms.get_or_add(rect, [])
			check.call(shape not in previous,
				"Ebene %d hat eine eigene Form bei %s" % [depth + 1, rect.get_center()])
			previous.append(shape)
		crypt.stones.clear()
		crypt.build(room, 13, stairs, false, depth)
		check.call(layout == crypt.stones.values(), "Seed 13 reproduziert die Architektur auf Ebene %d" % (depth + 1))


func _layouts(crypt: Probe, check: Callable) -> void:
	for depth in [1, 2]:
		for variant in 4:
			var room := Room.new(variant, [Vector2i.LEFT], depth)
			crypt.stones.clear()
			crypt.build(room, 42, Vector2.INF, false, depth)
			check.call(crypt.has_node("SaltVeins" if depth == 1 else "CastingChannels"),
				"Jede neue Variante hat die Bodeneinlagen der Ebene")
			for i in room.pillars.size():
				var rect := room.pillars[i]
				var center := rect.get_center()
				var focus := Vector3(center.x, 0, center.y)
				var obstacle := crypt._obstacles[i]
				check.call((obstacle.transform * focus).is_equal_approx(focus)
					and (obstacle.scale * 1.5).is_equal_approx(Vector3(rect.size.x, 1.5, rect.size.y)),
					"Aufbau über dem tatsächlichen Hindernis bei %s" % center)
				crypt.reveal([focus - Vector3(2, 0, 2)], Duel.VAULT_OFFSET)
				check.call(not obstacle.visible and _base_matches(crypt, rect),
					"Verdeckender Aufbau weicht, Sockel folgt dem Grundriss bei %s" % center)


func _landmarks(crypt: Probe, check: Callable) -> void:
	var names := ["Sarcophagus", "Minecart", "Ladle"]
	var eye := Duel.VAULT_OFFSET
	for depth in 3:
		for variant in 4:
			crypt.stones.clear()
			var doors: Array[Vector2i] = [Vector2i.RIGHT]
			if variant > 0:
				doors.append_array([Vector2i.LEFT, Vector2i.UP])
			var room := Room.new(variant, doors, depth)
			crypt.build(room, 42, Vector2.INF, false, depth)
			check.call(crypt.find_children("*", "OmniLight3D", true, false).size() <= 8,
				"Die Feuer passen in das Lichtbudget des Mobile-Renderers")
			var group := crypt.get_node_or_null(names[depth]) as MultiMeshInstance3D
			check.call(group in crypt._obstacles
				and group.find_children("*", "OmniLight3D", false, false).size() == 1,
				"%s und sein Licht gehören zum selben ausblendbaren Hindernis" % names[depth])
			if not group:
				continue
			var rect := room.pillars[crypt._obstacles.find(group)]
			var p := rect.get_center()
			var behind := Vector3(p.x - 2, 0, p.y - 2)
			crypt.reveal([behind], eye, 1)
			check.call(not group.visible and _base_matches(crypt, rect),
				"Auch hinter %s bleibt die Figur sichtbar" % names[depth])
			var first := crypt._lantern.position
			crypt.reveal([behind + Vector3.RIGHT, Vector3.ZERO], eye, 1)
			check.call(crypt._lantern.position.is_equal_approx(first + Vector3.RIGHT),
				"Das Licht folgt der Figur und ignoriert den Bodenfund")
			crypt.reveal([], eye)
			check.call(group.visible and not crypt._lantern.visible, "Kein Licht ohne Pilger")
			if depth == 1 and variant == 3:
				# Bei steilerem Blick kreuzt derselbe Strahl erst über der Ladung die Lore.
				var foot := Vector3(-3.15, 0, -3.6)
				crypt.reveal([foot], eye, 1)
				check.call(not group.visible, "Bei flachem Blick gibt die Lore das Ziel frei")
				var steep_view := Vector3(eye.x, 14.0, eye.z)
				crypt.reveal([foot], steep_view, 1)
				check.call(group.visible, "Freier Blick über die niedrige Lore lässt sie stehen")


func _still_view(crypt: Probe, check: Callable) -> void:
	var room := Room.new(0)
	crypt.build(room, 13, Vector2.INF, false)
	var p := room.pillars[0].get_center()
	var points: Array[Vector3] = [Vector3(p.x - 2, 0, p.y - 2), Vector3(2, 0, 3)]
	var pillar := crypt._obstacles[0]
	crypt.reveal(points, Duel.VAULT_OFFSET, 1, crypt.FADE_OUT * 0.5)
	check.call(pillar.visible and crypt._fades.get(pillar) == 0.5, "Die Säule blendet weich aus")
	crypt.reveal(points, Duel.VAULT_OFFSET, 1, crypt.FADE_OUT * 0.5)
	check.call(not pillar.visible, "Auch ohne Bewegung endet die Überblendung")
	# Ein Kontrollwert macht erneute Schreibzugriffe im Headless-Test sichtbar.
	crypt._masonry.set_shader_parameter("actor_count", 7)
	crypt.reveal(points.duplicate(), Duel.VAULT_OFFSET, 1)
	crypt.reveal(points, Vector3.UP, 1)
	check.call(pillar.visible and crypt._masonry.get_shader_parameter("actor_count") == 7,
		"Ein neuer Blickwinkel prüft die Sicht und lässt unveränderte Kontakte in Ruhe")
	crypt.reveal(points, Vector3.UP, 2)
	check.call(crypt._masonry.get_shader_parameter("actor_count") == 2,
		"Ein zusätzlicher Gegner erhält auch am Ort eines Bodenfunds einen Schatten")
	points[0] += Vector3.RIGHT
	crypt.reveal(points, Vector3.UP, 2)
	check.call(crypt._lantern.position == points[0] + crypt.LIGHT_OFFSET
		and crypt._cover.get_shader_parameter("feet")[0] == points[0],
		"Laterne und Kontaktschatten folgen der Bewegung in derselben Punktliste")
	crypt.build(room, 13, Vector2.INF, false)
	crypt.reveal(points, Vector3.UP, 2)
	check.call(crypt._lantern.position == points[0] + crypt.LIGHT_OFFSET,
		"Bei einem Neuaufbau am selben Ort erhält die neue Laterne ihre Position")


func _halls(crypt: Probe, check: Callable) -> void:
	var view := Basis(Vector3.UP, PI / 4)
	for value in [13, 42]:
		var run := Duel.Descent.new(value)
		var index := Duel.Dungeon.ENTRY if value == 13 else Duel.Dungeon.EXIT
		for depth in 3:
			var plan := run.floors[depth].plan
			var room := plan.room(index)
			var stairs := plan.stairs(index)
			var id := "Ebene %d, Seed %d" % [depth + 1, value]
			var rect := room.hall.wells[0]
			var p := rect.get_center()
			var base := Vector3(p.x, 0, p.y)
			var seed_value := plan.seed_value + index
			crypt.stones.clear()
			crypt.build(room, seed_value, stairs, index == Duel.Dungeon.EXIT, depth)
			var well := crypt.get_node("DarkWell") as MultiMeshInstance3D
			var gate := crypt.get_node("Gate") as MultiMeshInstance3D
			var shape := crypt.stones[well]
			var portal := crypt.stones[gate]
			# Kreuz, Seilscheibe und Doppelkamin haben schon von Weitem
			# unterschiedliche Kronen. Die mittlere Zone bleibt beim Kamin offen.
			var high := crypt.has_stone(base + view * Vector3(0, 4.16, -0.61))
			var side := crypt.has_stone(base + view * Vector3(0.98, 3.69, -0.48))
			var axle := crypt.has_stone(base + view * Vector3(0, 3.16, 0.06))
			check.call(high == (depth == 0) and axle == (depth == 1) and side == (depth == 2),
				id + " hat die Silhouette seines Brunnenaufbaus")
			var crown := room.hall.gate.get_center()
			var crest := Vector3(crown.x, room.hall.treads[-1].end.y + 3.6, crown.y)
			check.call(crypt.has_stone(crest) == (depth == 0),
				id + " hat nur in der Vorkrypta einen hohen steinernen Rundbogen")
			var bounds := crypt._bounds[crypt._obstacles.find(well)]
			var unit := AABB(-Vector3.ONE * 0.5, Vector3.ONE)
			check.call(well.get_instance_shader_parameter("wellhead") == true
				and not gate.get_instance_shader_parameter("wellhead"),
				id + " begrenzt die Arbeitsspuren am Beckenrand auf den Brunnen")
			check.call(shape.all(func(t: Transform3D): return bounds.encloses(t * unit)),
				id + " berücksichtigt auch auskragende Teile beim Ausblenden")
			for i in room.hall.piers.size():
				var j := room.pillars.size() + room.walls.size() + i
				var pier := crypt.stones[crypt._obstacles[j]]
				var cover := crypt._bounds[j]
				check.call(pier.all(func(t: Transform3D): return cover.encloses(t * unit)),
					id + " prüft die ganze Stütze %d auf Verdeckung" % i)
			var behind := base - Vector3(2, 0, 2)
			crypt.set_loot(PackedVector2Array([p - Vector2(2, 2)]))
			crypt.reveal([behind], Duel.VAULT_OFFSET)
			check.call(not well.visible and crypt.has_stone(base + Vector3.UP * 0.12),
				id + " zeigt den Fund hinter dem Brunnen und behält den Sockel")
			crypt.reveal([], Duel.VAULT_OFFSET)
			crypt.stones.clear()
			crypt.build(room, seed_value, stairs, index == Duel.Dungeon.EXIT, depth)
			well = crypt.get_node("DarkWell")
			gate = crypt.get_node("Gate")
			check.call(shape == crypt.stones[well] and portal == crypt.stones[gate],
				id + " reproduziert Tor und Brunnen samt Gebrauchsspuren")


func _base_matches(crypt: Probe, rect: Rect2) -> bool:
	for side: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		var edge := rect.get_center() + side * rect.size * 0.5
		for offset: float in [-0.03, 0.03]:
			var point := edge + side * offset
			if Room.BOUNDS.has_point(point) and crypt.has_stone(Vector3(point.x, 0.14, point.y)) != (offset < 0):
				return false
	return true


func _chamber(crypt: Probe, check: Callable) -> void:
	var room := Room.new(1, [Vector2i.DOWN])
	var stairs := Vector2(-5.8, 3.8)
	crypt.stones.clear()
	crypt.build(room, 1873, stairs, false, 2, true)
	check.call(not crypt.has_stone(Vector3(0, 0.19, 7.1)) and crypt.floor_height(stairs) > 0,
		"Die Glockenkammer bewahrt Rückweg und Treppe")
	var bell: Node3D = crypt.get_node("Bell")
	var clapper: Node3D = bell.get_node("Clapper")
	var resting := bell.transform
	var neutral := clapper.transform
	crypt.ring()
	crypt._process(0.2)
	check.call(bell.transform != resting and clapper.transform != neutral,
		"Beim Angriff schwingen Glocke und Klöppel")
	crypt._process(4.0)
	check.call(bell.transform.is_equal_approx(resting) and clapper.transform.is_equal_approx(neutral),
		"Glocke und Klöppel kommen wieder zur Ruhe")
	crypt.ring()
	crypt.build(room, 1873, stairs, false, 2)
	crypt._process(0.1)
	check.call(not crypt.has_node("Bell"), "Raumwechsel beendet den Glockenschlag")

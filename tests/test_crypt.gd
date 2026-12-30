extends RefCounted

const Room = preload("res://game/room.gd")
const Duel = preload("res://game/duel.gd")


# Der Headless-Renderer liefert für MultiMesh nur Identitätstransformationen.
# Deshalb lesen wir die tatsächlichen Steine direkt vor der Übergabe an Godot.
class Probe extends "res://art/crypt.gd":
	var stones: Dictionary[MultiMeshInstance3D, Array] = {}

	func _batch() -> MultiMeshInstance3D:
		var shapes := _boxes.duplicate()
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
	var directions: Array[Vector2i] = [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN, Vector2i.RIGHT]
	var ray := -Duel.VAULT_OFFSET.normalized()
	var ground := Vector2.ZERO
	for variant in [0, 1]:
		var room := Room.new(variant, directions.slice(variant * 2, variant * 2 + 2))
		var stairs := Vector2(-5.8, 3.8) if variant == 0 else Vector2(4.8, -3.8)
		crypt.stones.clear()
		crypt.build(room, 1873, stairs, variant == 1)
		for direction in directions:
			var threshold := Room.door_point(direction)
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
	_chamber(crypt, check)
	crypt.free()


func _depths(crypt: Probe, check: Callable) -> void:
	var room := Room.new(1, [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN, Vector2i.RIGHT])
	var stairs := Vector2(4.8, -3.8)
	for depth in [1, 2, 0]:
		crypt.stones.clear()
		crypt.build(room, 1873, stairs, true, depth)
		for direction in room.doors:
			var threshold := Room.door_point(direction) + Vector2(direction) * 0.7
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
			check.call(group in crypt._obstacles and group.get_child(0) is OmniLight3D,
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
				crypt.reveal([foot], Duel.CAMERA_OFFSET, 1)
				check.call(group.visible, "Freier Blick über die niedrige Lore lässt sie stehen")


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

extends RefCounted

const Room = preload("res://game/room.gd")


# Der Headless-Renderer liefert für MultiMesh nur Identitätstransformationen.
# Deshalb lesen wir die tatsächlichen Steine direkt vor der Übergabe an Godot.
class Probe extends "res://art/crypt.gd":
	var stones: Array[Transform3D] = []

	func _batch() -> MultiMeshInstance3D:
		stones.append_array(_boxes)
		return super._batch()

	func has_stone(point: Vector3) -> bool:
		var cube := AABB(-Vector3.ONE * 0.5, Vector3.ONE)
		for stone in stones:
			if cube.has_point(stone.affine_inverse() * point):
				return true
		return false


func run(check: Callable) -> void:
	var crypt := Probe.new()
	var directions: Array[Vector2i] = [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN, Vector2i.RIGHT]
	var ray := Vector3(-12, -14, -12).normalized()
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
		var behind := room.pillars[0].get_center() - Vector2.ONE * 1.5
		crypt.reveal([Vector3(behind.x, 0, behind.y)], Vector3(12, 14, 12))
		check.call(not crypt._obstacles[0].visible, "Die Säule gibt den Blick frei")
		crypt.reveal([], Vector3(12, 14, 12))
		check.call(crypt._obstacles[0].visible, "Die Säule wird wieder sichtbar")
		crypt.set_loot(PackedVector2Array([stairs]))
		check.call(crypt._loot.get_child_count() == 1
			and is_equal_approx(crypt._loot.get_child(0).position.y, crypt.floor_height(stairs)),
			"Der Beutel steht auf der Stufe")
	crypt.build(Room.new(3), 1874, Vector2.INF, false)
	check.call(crypt.pick_floor(ground, ray) == ground, "Die alte Treppe fängt keine Klicks mehr ab")
	check.call(crypt._loot.get_child_count() == 0 and crypt.floor_height(Vector2(4.8, -3.8)) == 0,
		"Beim Wechsel in einen Raum ohne Treppe verschwinden alte Beutel und Stufen")
	_depths(crypt, check)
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
			check.call(not crypt.has_stone(Vector3(threshold.x, 0.19, threshold.y)),
				"Ebene %d lässt den Durchgang %s frei" % [depth, direction])
		check.call(crypt.has_node("SaltVeins") == (depth == 1)
			and crypt.has_node("CastingChannels") == (depth == 2),
			"Beim Ebenenwechsel wechseln auch die Bodeneinlagen")
		check.call(crypt.has_node("Bell") == (depth == 2), "Nur der letzte Ausgang trägt die Glocke")
		check.call(crypt._obstacles.size() == room.pillars.size() and is_equal_approx(crypt.floor_height(stairs), 0.16),
			"Grundriss und Treppenhöhe bleiben erhalten")
	crypt.build(room, 1873, Vector2(-5.8, 3.8), false, 2)
	check.call(not crypt.has_node("Bell"), "Die Eingangstreppe führt nicht zur Glockenkammer")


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

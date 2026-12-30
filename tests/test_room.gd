extends RefCounted

const Room := preload("res://game/room.gd")
const Dungeon := preload("res://game/dungeon.gd")


func run(check: Callable) -> void:
	var room := Room.new()
	var start := Vector2(-5, -1)
	var goal := Vector2(1.7, -1)
	check.call(room.path(start, Room.PILLAR.get_center()).is_empty(), "Säule ist kein Laufziel")
	check.call(room.path(start, Vector2(10, 1)).is_empty(), "Kein Weg aus dem Raum")
	check.call(not room.walkable(Vector2(-7.9, 0)), "Außenwand hält die Figur im Raum")
	check.call(not room.walkable(Vector2(3.5, 0.1)), "Figur passt nicht in den Türpfosten")
	check.call(not room.clear(start, goal), "Die Säule blockiert Schläge")
	check.call(not room.clear(Vector2(2.7, -2), Vector2(4.3, -2)), "Kein Schlag durch Wände")

	var pillar_path := room.path(start, goal)
	check.call(_safe_route(room, start, goal, pillar_path), "Nach Fehlklick um die Säule laufen")
	check.call(room.path(start, goal) == pillar_path, "Gleiche Ziele liefern dieselbe Route")

	var left := Vector2(2, 1)
	var right := Vector2(6, 1)
	check.call(room.clear(left, right), "Freie Sicht durch die offene Tür")
	check.call(room.path(left, right) == PackedVector2Array([right]), "Gerader Weg zum Klickpunkt")
	var corner := Vector2(7.5, -6.5)
	check.call(_safe_route(room, start, corner, room.path(start, corner)), "Durch die Tür zur Ecke")
	check.call(_safe_route(room, corner, start, room.path(corner, start)), "Rückweg durch die Tür")
	for depth in 3:
		_passages(depth, check)


func _passages(depth: int, check: Callable) -> void:
	var plan := Dungeon.new(13, 0, 2)
	var doors: Array[Vector2i] = []
	doors.assign(Dungeon.DIRECTIONS)
	for variant in Room.PILLAR_CENTERS.size():
		var room := Room.new(variant, doors, depth)
		var stairs := plan.stairs(Dungeon.ENTRY if variant == 0 else Dungeon.EXIT)
		for block: Rect2 in room.pillars + room.walls:
			check.call(not room.walkable(block.get_center())
				and room.path(stairs, block.get_center()).is_empty(),
				"Auch ausgeblendete Aufbauten auf Ebene %d bleiben gesperrt" % (depth + 1))
		for side in room.doors:
			var arrival := room.arrival(side)
			var door := room.door_point(side)
			check.call(_safe_route(room, arrival, stairs, room.path(arrival, stairs))
				and _safe_route(room, stairs, door, room.path(stairs, door)),
				"Ebene %d, Raum %d verbindet Tür %s und Treppe in beide Richtungen" % [depth + 1, variant, side])


func _safe_route(room: Room, start: Vector2, goal: Vector2, route: PackedVector2Array) -> bool:
	if route.is_empty() or route[0] == start or route[-1] != goal:
		return false
	var current := start
	for waypoint in route:
		if not room.clear(current, waypoint):
			return false
		for i in range(1, 101):
			if not room.walkable(current.lerp(waypoint, i / 100.0)):
				return false
		current = waypoint
	return true

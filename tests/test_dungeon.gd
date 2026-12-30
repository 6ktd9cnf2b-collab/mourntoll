extends RefCounted

const Dungeon = preload("res://game/dungeon.gd")
const Encounter = preload("res://game/encounter.gd")
const Room = preload("res://game/room.gd")


func run(check: Callable) -> void:
	var shapes := {}
	for value in 128:
		var plan := Dungeon.new(value)
		var replay := Dungeon.new(value)
		check.call(plan.cells == replay.cells and plan.variants == replay.variants,
			"Seed %d erzeugt denselben Plan" % value)
		check.call(_connected(plan), "Seed %d verbindet alle Räume ohne Überschneidungen" % value)
		check.call(_walkable(plan), "Seed %d verbindet Türen, Treppen, Startpunkte und Rüstung" % value)
		shapes[plan.cells] = true
	check.call(shapes.size() > 8, "Mehrere Grundrisse aus derselben Teilemenge")
	var reference := Dungeon.new(1873)
	check.call(Dungeon.VERSION == 1 and reference.variants == [0, 1, 2, 3]
		and reference.cells == [Vector2i.ZERO, Vector2i.UP, Vector2i(1, -1), Vector2i(-1, -1)],
		"Grundriss für Seed 1873 und Version 1 bleibt auch bei Änderungen an der Beute gleich")
	var fallback := Dungeon.new(2828)
	check.call(fallback.fallback and _connected(fallback) and _walkable(fallback),
		"Nach ausgeschöpften Versuchen ist der Ersatzplan spielbar")
	for invalid in ["", "-1", "3,4", "1e9", "9999999999999999999999"]:
		check.call(Dungeon.parse_seed(invalid) == -1, "Ungültige Eingabe für den Seed")
	check.call(Dungeon.parse_seed("0") == 0, "Null ist ein gültiger Seed")


func _connected(plan: Dungeon) -> bool:
	var seen: Array[int] = [0]
	var occupied := {}
	var cursor := 0
	while cursor < seen.size():
		var index := seen[cursor]
		cursor += 1
		var cell := plan.cells[index]
		if occupied.has(cell):
			return false
		occupied[cell] = true
		for direction in plan.doors(index):
			var other := plan.cells.find(cell + direction)
			if other < 0 or -direction not in plan.doors(other):
				return false
			if other not in seen:
				seen.append(other)
	return seen.size() == 4 and plan.cells.size() == 4


func _walkable(plan: Dungeon) -> bool:
	for index in plan.cells.size():
		var room := plan.room(index)
		var points := PackedVector2Array()
		for direction in room.doors:
			points.append(Room.door_point(direction))
			points.append(Room.arrival(direction))
		if index == Dungeon.ENTRY:
			points.append(Dungeon.START)
		if index == Dungeon.CACHE:
			points.append(Dungeon.CACHE_LOOT)
		if plan.stairs(index).is_finite():
			points.append(plan.stairs(index))
		if plan.guarded(index):
			var enemy := plan.enemy(index)
			var spawn := Dungeon.START if index == Dungeon.ENTRY else Room.arrival(room.doors[0])
			if enemy.distance_to(spawn) <= Encounter.ALERT_DISTANCE:
				return false
			points.append(enemy)
		for point in points:
			if not room.walkable(point) or room.path(points[0], point).is_empty():
				return false
	return true

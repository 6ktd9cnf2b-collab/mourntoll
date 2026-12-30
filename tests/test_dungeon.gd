extends RefCounted

const Dungeon = preload("res://game/dungeon.gd")
const Encounter = preload("res://game/encounter.gd")
const FloorState = preload("res://game/floor_state.gd")
const Room = preload("res://game/room.gd")


func run(check: Callable) -> void:
	var shapes := {}
	for value in 128:
		var plan := Dungeon.new(value)
		var replay := Dungeon.new(value)
		check.call(plan.cells == replay.cells and plan.variants == replay.variants,
			"Seed %d erzeugt denselben Plan" % value)
		check.call(_connected(plan), "Seed %d verbindet alle Räume ohne Überschneidungen" % value)
		for depth in 3:
			check.call(_walkable(FloorState.new(value, depth).plan),
				"Seed %d verbindet auf Ebene %d Türen, Treppen, Startpunkte und Rüstung" % [value, depth + 1])
		shapes[plan.cells] = true
	check.call(shapes.size() > 8, "Mehrere Grundrisse aus derselben Teilemenge")
	var reference := Dungeon.new(1873)
	check.call(Dungeon.VERSION == 3 and reference.variants == [0, 1, 2, 3]
		and reference.cells == [Vector2i.ZERO, Vector2i.UP, Vector2i(1, -1), Vector2i(-1, -1)],
		"Generator 3 behält die Raumfolge für Seed 1873 bei")
	_themes(check)
	var fallback := Dungeon.new(2828)
	check.call(fallback.fallback and _connected(fallback) and _walkable(fallback),
		"Nach ausgeschöpften Versuchen ist der Ersatzplan spielbar")
	for invalid in ["", "-1", "3,4", "1e9", "9999999999999999999999"]:
		check.call(Dungeon.parse_seed(invalid) == -1, "Ungültige Eingabe für den Seed")
	check.call(Dungeon.parse_seed("0") == 0, "Null ist ein gültiger Seed")


func _themes(check: Callable) -> void:
	var layouts := []
	for depth in 3:
		var plan := FloorState.new(13, depth).plan
		for index in plan.cells.size():
			var room := plan.room(index)
			check.call(room.pillars not in layouts, "Eigenständiger Grundriss für Ebene %d, Raum %d" % [depth + 1, index])
			layouts.append(room.pillars)
			if depth == 0:
				check.call(room.pillars == Room.new(room.variant).pillars, "Säulen der Vorkrypta bleiben erhalten")
			else:
				check.call(room.walls.is_empty(), "Die Trennwand gehört nur zur Vorkrypta")
			if depth == 2:
				check.call(room.path(Vector2(0, -5), Vector2(0, 5)).size() == 1,
					"In der Gießerei bleibt der Mittelgang frei")
	var salt := FloorState.new(13, 1).plan
	check.call(salt.room(Dungeon.ENTRY).path(Dungeon.START, salt.enemy(Dungeon.ENTRY)).size() > 1,
		"Im Salzstollen windet sich der Weg um den Fels")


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

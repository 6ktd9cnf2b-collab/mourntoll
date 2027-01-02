extends RefCounted

const Checkpoint = preload("res://game/checkpoint.gd")
const Descent = preload("res://game/descent.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Journey = preload("res://game/journey.gd")
const Mill = Dungeon.Mill


func run(check: Callable) -> void:
	for seed_value in [12, 13, 14]:
		for depth in Descent.DEPTHS:
			_compare(seed_value, depth, "", 10, check)
		for region in Dungeon.Expedition.IDS:
			_compare(seed_value, 0, region, 3, check)
		_compare(seed_value, 0, Mill.ID, 4, check)
	var arena := Descent.Arena.new(1873, 1).encounter()
	check.call(arena.room.bounds.get_area() == 3 * 30 * 26
		and arena.enemies.all(func(foe): return arena.room.walkable(foe.pos)),
		"Dreifache Arena mit freien Startplätzen")
	_saves(check)


func _compare(value: int, depth: int, region: String, previous: int, check: Callable) -> void:
	var old := Dungeon.new(value, depth, previous, region)
	var plan := Dungeon.new(value, depth, Dungeon.LARGE_ROOMS, region)
	var indices := range(plan.cells.size())
	if plan.passages:
		old.open_seam()
		plan.open_seam()
		indices = plan.passages.cells.keys()
	if depth == Descent.DEPTHS - 1:
		indices.append(Dungeon.CHAMBER)
	if plan.mill:
		plan.set_bank(Mill.WEST if value % 2 else Mill.EAST)
		old.set_bank(plan.mill.bank)
	for index in indices:
		var before := old.room(index)
		var room := plan.room(index)
		var tag := "%s %d · Ebene %d · Raum %d" % [region, value, depth, index]
		check.call(room.bounds.get_area() == 3 * before.bounds.get_area()
			and room.bounds.encloses(before.bounds) and room.bounds.get_center() == Vector2.ZERO,
			"Dreifache Grundfläche um denselben Mittelpunkt · " + tag)
		var start := Dungeon.START if index in [Dungeon.ENTRY, Dungeon.CHAMBER] else room.arrival(room.doors[0])
		var reachable := room.walkable(start)
		for door in room.doors:
			var goal := room.door_point(door)
			reachable = reachable and not before.bounds.has_point(goal) and not room.path(start, goal).is_empty()
		check.call(reachable, "Alle Türen am neuen Rand erreichbar · " + tag)


func _saves(check: Callable) -> void:
	for region: String in ["", "fen", "frost", "grove", Mill.ID]:
		var trip := Journey.new(1873)
		trip.returned = true
		trip.freed.assign(["fen", "frost"])
		if region.is_empty():
			trip.depart(11)
		else:
			trip.explore(region, 11)
		var state := Checkpoint.encode(trip)
		var old := state.duplicate(true)
		old.level.generator = 10 if region.is_empty() else (4 if region == Mill.ID else 3)
		var restored := Checkpoint.decode(JSON.parse_string(JSON.stringify(old)))
		check.call(restored and Checkpoint.encode(restored) == old
			and restored.run.game.room.bounds.get_area() * 3 == trip.run.game.room.bounds.get_area(),
			"Ein begonnener Abstieg behält seine Raumgröße · " + region)
		var point := trip.run.game.room.bounds.end - Vector2.ONE
		if region == Mill.ID:
			point.x = -point.x
		state.level.portal = {"x": point.x, "y": point.y}
		var saved := Checkpoint.decode(JSON.parse_string(JSON.stringify(state)))
		check.call(saved and saved.visiting and saved.run.game.hero_pos == point,
			"Das Tor am neuen Rand ist nach dem Laden erreichbar · " + region)
		old.level.portal = state.level.portal
		check.call(not Checkpoint.decode(old), "Alte Pläne lehnen das Tor außerhalb der Halle ab · " + region)

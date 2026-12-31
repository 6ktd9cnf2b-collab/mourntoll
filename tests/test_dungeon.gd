extends RefCounted

const Dungeon = preload("res://game/dungeon.gd")
const Encounter = preload("res://game/encounter.gd")
const FloorState = preload("res://game/floor_state.gd")
const Room = preload("res://game/room.gd")


func run(check: Callable) -> void:
	_tombs(check)
	_branches(check)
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
	check.call(reference.variants == [0, 1, 2, 3]
		and reference.cells == [Vector2i.ZERO, Vector2i.UP, Vector2i(1, -1), Vector2i(-1, -1)],
		"Die Raumfolge für Seed 1873 bleibt erhalten")
	_cover(check)
	_themes(check)
	var fallback := Dungeon.new(2828)
	check.call(fallback.fallback and _connected(fallback) and _walkable(fallback),
		"Nach ausgeschöpften Versuchen ist der Ersatzplan spielbar")
	for invalid in ["", "-1", "3,4", "1e9", "9999999999999999999999"]:
		check.call(Dungeon.parse_seed(invalid) == -1, "Ungültige Eingabe für den Seed")
	check.call(Dungeon.parse_seed("0") == 0, "Null ist ein gültiger Seed")


func _branches(check: Callable) -> void:
	for depth in [1, 2]:
		var valid := true
		for value in 128:
			var plan := FloorState.new(value, depth).plan
			var replay := FloorState.new(value, depth).plan
			var old := FloorState.new(value, depth, 1).plan
			valid = valid and plan.doors(Dungeon.EXIT).size() == 2 and plan.doors(Dungeon.CACHE).size() >= 2
			valid = valid and replay.doors(Dungeon.EXIT) == plan.doors(Dungeon.EXIT)
			valid = valid and old.doors(Dungeon.EXIT).size() == 1 and old.doors(Dungeon.CACHE).size() == 1
		check.call(valid, "128 wiederholbare Pläne mit zweitem Weg und unverändertem Altplan · Ebene %d" % (depth + 1))


func _tombs(check: Callable) -> void:
	var kinds := {}
	var valid := true
	var unchanged := true
	for value in 128:
		var floor := FloorState.new(value, 0)
		var old := FloorState.new(value, 0, 5)
		var story := floor.plan.story
		if not story:
			valid = false
			continue
		kinds[story.id] = true
		var room := floor.plan.room(Dungeon.CACHE)
		var entry := room.arrival(room.doors[0])
		var replay := Dungeon.new(value).story
		valid = valid and story.id == replay.id and not floor.plan.guarded(Dungeon.CACHE)
		valid = valid and story.controls().size() == (1 if story.id == "rill" else 2)
		for control in story.controls():
			var approach := story.approach(control)
			valid = valid and room.walkable(approach) and not room.path(entry, approach).is_empty()
			valid = valid and not room.path(approach, Dungeon.CACHE_LOOT).is_empty()
		var armor: FloorState.Loot = floor.items[Dungeon.CACHE].keys()[0]
		var other: FloorState.Loot = old.items[Dungeon.CACHE].keys()[0]
		unchanged = unchanged and [armor.id, armor.affix, armor.bonus] == [other.id, other.affix, other.bonus]
		unchanged = unchanged and old.plan.cells == floor.plan.cells and old.plan.variants == floor.plan.variants
		unchanged = unchanged and old.plan.story == null and Dungeon.new(value, 1).story == null
		unchanged = unchanged and Dungeon.new(value, 0, Dungeon.VERSION, "fen").story == null
		unchanged = unchanged and old.plan.room(Dungeon.HUB).obstacles() == floor.plan.room(Dungeon.HUB).obstacles()
	check.call(valid and kinds.size() == 2 and kinds.has("rill") and kinds.has("niche"),
		"128 Seeds haben genau eine wiederholbare, erreichbare Aufgabe und einen freien Rüstungsfund")
	check.call(unchanged, "Die Spur verändert weder Hauptweg, alte Räume, Nebenpfade noch Rüstungswurf")
	var story := Dungeon.new(1873).story
	check.call(story.rays()[-1] != story.TABLET and story.use(story.FAR) and not story.solved()
		and story.use(story.FAR) and story.progress == 0, "Falscher Spiegeldreh ist umkehrbar")
	check.call(story.use(story.NEAR) and story.rays()[2] == story.FAR and story.rays()[-1] != story.TABLET,
		"Ein Spiegel reicht nur bis zum zweiten")
	check.call(story.use(story.FAR) and story.solved() and story.rays()[-1] == story.TABLET
		and not story.use(story.NEAR), "Erst beide Spiegel führen den Strahl bis zur Kerbe")


func _cover(check: Callable) -> void:
	for depth in 3:
		var rows := {}
		var wells := {}
		var islands := {}
		for value in 12:
			var plan := FloorState.new(value, depth).plan
			var old := FloorState.new(value, depth, 3).plan
			var replay := FloorState.new(value, depth).plan
			var entry := plan.room(Dungeon.ENTRY)
			rows[entry.hall.piers] = true
			wells[entry.hall.wells] = true
			islands[entry.pillars] = true
			check.call(plan.cells == old.cells and plan.variants == old.variants
				and old.room(Dungeon.ENTRY).hall.wells[0].get_center().is_equal_approx(Vector2(-7.9, -0.75)),
				"Raumfolge und alter Brunnen bleiben für Seed %d erhalten" % value)
			for index in plan.cells.size():
				check.call(plan.room(index).obstacles() == replay.room(index).obstacles(),
					"Deckung für Seed %d in Raum %d ist reproduzierbar" % [value, index])
		check.call(rows.size() >= 3 and wells.size() >= 3, "Säulen und Brunnen variieren auf Ebene %d" % depth)
		if depth > 0:
			check.call(islands.size() >= 3, "Felsinseln und Öfen variieren auf Ebene %d" % depth)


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
			points.append(room.door_point(direction))
			points.append(room.arrival(direction))
		if index == Dungeon.ENTRY:
			points.append(Dungeon.START)
		if index == Dungeon.CACHE:
			points.append(Dungeon.CACHE_LOOT)
		if plan.stairs(index).is_finite():
			points.append(plan.stairs(index))
		if plan.guarded(index):
			var enemy := plan.enemy(index)
			var spawn := Dungeon.START if index == Dungeon.ENTRY else room.arrival(room.doors[0])
			if enemy.distance_to(spawn) <= Encounter.ALERT_DISTANCE:
				return false
			points.append(enemy)
		for point in points:
			if not room.walkable(point) or room.path(points[0], point).is_empty():
				return false
	return true

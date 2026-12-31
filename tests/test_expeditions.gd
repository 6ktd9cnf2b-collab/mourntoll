extends RefCounted

const Checkpoint = preload("res://game/checkpoint.gd")
const Journey = preload("res://game/journey.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Descent = preload("res://game/descent.gd")
const Pilgrim = preload("res://tests/pilgrim.gd")


func run(check: Callable) -> void:
	var trip := Journey.new(42)
	check.call(trip.has_method("explore"), "Das Dorf öffnet zwei Nebenpfade")
	if not trip.has_method("explore"):
		return
	_checkpoints(trip, check)
	for region: String in ["fen", "frost"]:
		var plans := {}
		for value in [0, 1, 2, 3, 1873, 2828, 999999999]:
			_routes(Journey.new(value), region, plans, check)
		check.call(plans.size() > 2, "Unterschiedliche Wege je Seed in " + region)
		for role: String in ["pilgrim", "sentinel", "ranger"]:
			_play(Journey.new(1873), region, role, check)


func _routes(trip, region: String, plans: Dictionary, check: Callable) -> void:
	trip.explore(region)
	var run: Descent = trip.run
	var plan := run.plan
	plans[str(plan.cells)] = true
	check.call(run.floors.size() == 1 and plan.expedition == region, "Eigene Karte pro Nebenpfad")
	for index in plan.cells.size():
		var room := plan.room(index)
		var stops: Array[Vector2] = []
		for direction in room.doors:
			stops.append(room.arrival(direction))
			stops.append(room.door_point(direction))
		if plan.stairs(index).is_finite():
			stops.append(plan.stairs(index))
		if index == Dungeon.ENTRY:
			stops.append(Dungeon.START)
		if index == Dungeon.CACHE:
			stops.append(Dungeon.CACHE_LOOT)
		var reachable: bool = not room.hall.gaps.is_empty()
		for point in stops:
			reachable = reachable and not room.path(stops[0], point).is_empty()
		for gap in room.hall.gaps:
			reachable = reachable and not room.walkable(gap.get_center())
		check.call(reachable, "%s Seed %d Raum %d mit sicheren Übergängen" % [region, trip.seed_value, index])


func _play(trip, region: String, role: String, check: Callable) -> void:
	trip.choose_calling(role)
	trip.completed = role == "ranger"
	trip.explore(region)
	for index in [Dungeon.ENTRY, Dungeon.HUB, Dungeon.CACHE, Dungeon.HUB, Dungeon.EXIT]:
		if index != Dungeon.ENTRY and not Pilgrim.visit(trip.run, index):
			check.call(false, "Unerreichbarer Raum %d" % index)
			return
		var copy = Checkpoint.decode(JSON.parse_string(JSON.stringify(Checkpoint.encode(trip))))
		check.call(copy and copy.run.plan.expedition == region and copy.run.current == index
			and copy.inventory.calling == role, "Laden vor dem Kampf erhält Pfad, Raum und Klasse")
		if not copy:
			return
		trip = copy
		var run: Descent = trip.run
		if run.guarded():
			check.call(not run.travel(Descent.HOME), "Kein Überspringen der Wache")
			if not Pilgrim.fight(run):
				check.call(false, "%s scheitert in %s, Raum %d" % [role, region, index])
				return
		var back := Checkpoint.decode(Checkpoint.encode(trip))
		check.call(back and not back.run.guarded() and back.run.visited == run.visited,
			"Gelöste Räume bleiben gelöst")
		if index == Dungeon.EXIT:
			check.call(run.ground().size() == 1 and run.ground().keys()[0].rare and run.forward() == Descent.HOME,
				"Seltene Beute und direkter Heimweg")
	check.call(Pilgrim.visit(trip.run, Descent.HOME), "Zurück ins Dorf")
	trip.return_home()
	check.call(not trip.run and trip.returned and trip.completed == (role == "ranger"),
		"Nebenpfade erhalten den Fortschritt im Hauptauftrag")
	trip.depart()
	check.call(trip.run.floors.size() == 3 and trip.run.plan.expedition.is_empty(), "Der Brunnen bleibt offen")


func _checkpoints(trip, check: Callable) -> void:
	check.call(not trip.explore("nowhere") and not trip.run, "Unbekanntes Gebiet ablehnen")
	check.call(trip.explore("fen") and not trip.explore("frost"), "Keine Reise aus laufender Reise")
	var saved := Checkpoint.encode(trip)
	for pair in [["expedition", "other"], ["expedition", 8], ["expedition", ""],
			["depth", 1], ["generator", 2], ["floors", []], ["room", "chamber"]]:
		var broken := saved.duplicate(true)
		broken.level[pair[0]] = pair[1]
		check.call(not Checkpoint.decode(broken), "Ungültige Pfaddaten ablehnen " + str(pair))
	saved.version = 5
	check.call(not Checkpoint.decode(saved), "Kein Nebenpfad im alten Speicherformat")
	var old := Journey.new(1)
	old.choose_calling("ranger")
	old.depart()
	saved = Checkpoint.encode(old)
	saved.version = 5
	var copy := Checkpoint.decode(saved)
	check.call(copy and copy.inventory.calling == "ranger" and copy.run.floors.size() == 3,
		"Spielstände der Version 5 bleiben lesbar")

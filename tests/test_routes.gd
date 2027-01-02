extends RefCounted

const Dungeon = preload("res://game/dungeon.gd")
const Hunt = preload("res://game/hunt.gd")
const Journey = preload("res://game/journey.gd")
const Checkpoint = preload("res://game/checkpoint.gd")


func run(check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.depart()
	var run := trip.run
	var hall := run.plan.room(Dungeon.HUB)
	check.call(hall.bounds.get_area() >= 13440 and hall.get("reach") != null,
		"Die Vorkrypta hat einen durchgängigen Weg von mindestens fünf Eingangshallen")
	if not hall.get("reach"):
		return
	for value in [1873, 1874, 2828]:
		for number in range(1, 41):
			_plan(Dungeon.new(value, (number - 1) % 4, Dungeon.VERSION, "", number, value == 2828), check)
		for depth in 3:
			_plan(Dungeon.new(value, depth), check)
		for region in ["fen", "frost", "grove", "mill"]:
			_plan(Dungeon.new(value, 0, Dungeon.VERSION, region), check)
	run.restore(Dungeon.HUB, [0], false, 77)
	var road := hall.reach
	var hero := run.game.hero
	hall.reach.cleared = 16383  # Nach dem Räumen die reine Weg- und Torprobe ausführen.
	for zone in [0, 1, 2, 1, 0]:
		run.game.hero_pos = road.centers[zone]
		run.advance(0.01)
		check.call(run.game.hero == hero and hero.hp == 77, "Kein Wechsel oder Heilung im Bogen")
	check.call(road.opened and road.seen & 7 == 7, "Abkürzung freigespielt und kartiert")
	var saved := Checkpoint.encode(trip)
	var restored := Checkpoint.decode(JSON.parse_string(JSON.stringify(saved)))
	check.call(restored and restored.run.game.hero_pos == run.game.hero_pos
		and restored.run.game.room.get("reach").opened, "Sicherer Ort und geöffnete Abkürzung")
	saved.level.floors[0].reach.seen = 255
	check.call(not Checkpoint.decode(saved), "Unbekanntes Gebiet abweisen")
	check.call(trip.portal().is_empty(), "Rückweg durch das Tor")
	var guest := Checkpoint.decode(Checkpoint.encode(trip))
	check.call(guest and guest.visiting and guest.portal().is_empty()
		and guest.run.game.hero_pos == run.game.hero_pos, "Genauer Torpunkt im neuen Bezirk")
	var prior := Journey.new(1873)
	prior.depart(11)
	check.call(not Checkpoint.decode(Checkpoint.encode(prior)).run.plan.room(1).get("reach"),
		"Laufender Abstieg bleibt im alten Grundriss")


func _plan(plan: Dungeon, check: Callable) -> void:
	var index := plan.reach_index()
	var room := plan.room(index)
	var road := room.reach
	var start: Vector2 = road.centers[0]
	var hunt := Hunt.new(room)
	for pack in hunt.packs:
		check.call(room.walkable(pack.at), "Erreichbarer Posten bei %d / %d" % [plan.seed_value, road.number])
	for door in room.doors:
		check.call(hunt.spot(room.arrival(door), 12) < 0, "Sichere Ankunft vor dem ersten Trupp")
	if plan.seed_value == 1873:
		var old := Dungeon.new(1873, road.depth, 11, road.region, road.number).room(index)
		var before := _surface(old)
		var after := _surface(room)
		check.call(after > before and after >= 13440, "Mehr begehbare Fläche auf demselben Raster")
		if plan.expedition.is_empty() and (road.number == 6 or (not road.number and not road.depth)):
			print("Fläche ", road.number, " · ", before, " → ", after, " m²")
	var ok: bool = road.centers.size() == 6 and room.bounds.get_area() > 13440
	for target in road.centers:
		ok = ok and not room.path(start, target).is_empty() and not room.path(target, start).is_empty()
	for door in room.doors:
		ok = ok and not room.path(start, room.door_point(door)).is_empty()
	check.call(ok, "Alle Gebiete und Tore bei %d / %d" % [plan.seed_value, plan.shaft_floor])


func _surface(room: Dungeon.Room) -> int:
	var total := 0
	var origin := room.arrival(room.doors[0])
	for x in range(-72, 72, 2):
		# Zusammenhängende Rasterpunkte teilen sich den bereits geprüften Anlauf.
		var last := origin
		for z in range(-54, 54, 2):
			var point := Vector2(x + 1, z + 1)
			if not room.walkable(point):
				continue
			if room.can_step(last, point) or not room.path(origin, point).is_empty():
				last = point
				total += 4
	return total

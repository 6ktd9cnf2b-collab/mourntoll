extends RefCounted

const Dungeon = preload("res://game/dungeon.gd")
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
			_plan(Dungeon.new(value, 0, Dungeon.VERSION, "", number, value == 2828), check)
		for depth in 3:
			_plan(Dungeon.new(value, depth), check)
		for region in ["fen", "frost", "grove", "mill"]:
			_plan(Dungeon.new(value, 0, Dungeon.VERSION, region), check)
	run.restore(Dungeon.HUB, [0], false, 77)
	var road = hall.get("reach")
	var hero := run.game.hero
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
	var prior := Journey.new(1873)
	prior.depart(11)
	check.call(not Checkpoint.decode(Checkpoint.encode(prior)).run.plan.room(1).get("reach"),
		"Laufender Abstieg bleibt im alten Grundriss")


func _plan(plan: Dungeon, check: Callable) -> void:
	var index: int = plan.call("reach_index")
	var room := plan.room(index)
	var road = room.get("reach")
	var start: Vector2 = road.centers[0]
	var ok: bool = road.centers.size() == 6 and room.bounds.get_area() > 13440
	for target in road.centers:
		ok = ok and not room.path(start, target).is_empty() and not room.path(target, start).is_empty()
	for door in room.doors:
		ok = ok and not room.path(start, room.door_point(door)).is_empty()
	check.call(ok, "Alle Gebiete und Tore bei %d / %d" % [plan.seed_value, plan.shaft_floor])

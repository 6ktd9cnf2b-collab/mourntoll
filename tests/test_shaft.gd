extends RefCounted

const Journey = preload("res://game/journey.gd")
const Checkpoint = preload("res://game/checkpoint.gd")
const Store = preload("res://game/save_store.gd")
const Plan = preload("res://game/shaft_plan.gd")
const Waves = preload("res://game/shaft_waves.gd")


func run(check: Callable) -> void:
	var trip := Journey.new(1873)
	check.call(not trip.enter_shaft(), "Ohne Heimkehr bleibt der Schacht geschlossen")
	trip.completed = true
	trip.returned = true
	var old := Checkpoint.encode(trip)
	old.version = 24
	old.erase("shaft_cleared")
	trip = Checkpoint.decode(old)
	check.call(trip.enter_shaft() and trip.run.floors.size() == 4, "Alte Namenstafel öffnet vier eigene Ebenen")
	check.call(not trip.enter_shaft() and not trip.accept("recover"), "Kein Parallelabstieg")
	var saved := Checkpoint.encode(trip)
	var restored := Checkpoint.decode(JSON.parse_string(JSON.stringify(saved)))
	check.call(restored != null and restored.run.shaft_floor() == 1, "Schacht beginnt an der Kellerstiege")
	for seed_value: int in [1873, 1874, 2828]:
		for number in range(1, Plan.MAPS.size() + 1):
			_plan(check, seed_value, number)


func _plan(check: Callable, value: int, number: int) -> void:
	var plan := Plan.new(value, number, value == 2828)
	var area := 0.0
	var total := 0
	var elite := 0
	var fights := 0
	var bosses := 0
	var doors := 0
	for index in 12:
		var room := plan.room(index)
		area += room.bounds.get_area()
		for other in plan.neighbors(index):
			doors += 1
			var axis := plan.cells[other] - plan.cells[index]
			check.call(axis.length_squared() == 1 and index in plan.neighbors(other)
				and room.can_step(room.arrival(axis), room.door_point(axis)), "Zweiseitige Tür mit sicherer Ankunft")
		if not plan.guarded(index):
			continue
		fights += 1
		var group := Waves.new(number, index)
		var count := 0
		for wave: Dictionary in group.groups:
			check.call(wave.kinds.size() <= 6 and wave.kinds.size() == wave.elites.size(), "Höchstens sechs Nachrücker")
			count += wave.kinds.size()
			elite += wave.elites.size() - wave.elites.count(0)
			if wave.boss:
				check.call(wave.kinds.size() == 1 and wave.elites == [0] and wave == group.groups.back(), "Endkampf allein")
				bosses += 1
		var section := 14 + number + floori(index / 4.0)
		var entrance := floori(section * 0.4)
		check.call(count == (entrance if index % 4 == 0 else section - entrance), "Vierzig Prozent am Eingang")
		total += count
	check.call(plan.fallback == (value == 2828) and doors == 24 and area == 27504.0, "Zwölf Hallen und eine Schleife")
	check.call(fights == 6 and total == 45 + number * 3 and elite == 2 + number
		and bosses == int(number % 4 == 0), "Tiefenstaffelung %d" % number)

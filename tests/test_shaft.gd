extends RefCounted

const Journey = preload("res://game/journey.gd")
const Checkpoint = preload("res://game/checkpoint.gd")
const Store = preload("res://game/save_store.gd")
const Plan = preload("res://game/shaft_plan.gd")
const Waves = preload("res://game/shaft_waves.gd")


func run(check: Callable) -> void:
	_preparations(check)
	_full_floors(check)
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
		_valid_save(check, seed_value)
		for level in range(1, Journey.Descent.ShaftBook.TITLES.size() + 1):
			for detour in [false, true]:
				_returns(check, level, seed_value, detour)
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


func _valid_save(check: Callable, value: int) -> void:
	var trip := Journey.new(value)
	trip.returned = true
	trip.completed = true
	for item in 24:
		trip.inventory.pickup(Journey.Descent.Loot.make("tonic"))
	check.call(trip.inventory.free_cells() == 0, "Voller Rucksack")
	trip.enter_shaft(value == 2828)
	var run := trip.run
	for _i in 64:
		run.drop(Journey.Descent.Loot.make("tonic"))
	var saved := Checkpoint.encode(trip)
	var size := JSON.stringify(saved, "", true, true).to_utf8_buffer().size()
	check.call(size < Store.LIMIT and saved.shaft.floors.size() == 4, "Bodenfunde und Rucksack unter 64 KiB")
	var path := "user://test_shaft_%d.json" % Time.get_ticks_usec()
	var store := Store.new(path)
	var ok := store.write(saved)
	var restored := store.read()
	check.call(ok and restored != null and restored.run.ground().size() == 64, "Alle offenen Bodenfunde geladen")
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
	for change in [{"level": 0}, {"room": "CT"}, {"room": "AE?"}, {"x": INF}, {"y": 1234},
			{"work": []}, {"hp": 0}, {"visiting": 1}, {"depth": 3}]:
		var broken := saved.duplicate(true)
		broken.shaft.merge(change, true)
		check.call(not Checkpoint.decode(broken), "Ungültiger Schachtstand abgewiesen")
	saved.shaft.floors[0].corners["AE"] = 1
	check.call(not Checkpoint.decode(saved), "Kein Versteck vor der ersten Wache")
	saved.shaft.floors[0].corners.clear()
	saved.shaft.floors[0].visited.append("CH")
	check.call(not Checkpoint.decode(saved), "Keine übersprungenen Torhallen")


func _full_floors(check: Callable) -> void:
	var trip := Journey.new(2828)
	trip.returned = true
	trip.completed = true
	for i in 24:
		trip.inventory.pickup(Journey.Descent.Loot.make("dirk"))
	trip.enter_shaft(true)
	var run := trip.run
	for depth in 4:
		run.depth = depth
		var state := run.floors[depth]
		state.corners[0] = 15
		for room in 12:
			if room not in state.visited:
				state.visited.append(room)
			if room % 4 == 3:
				state.stock(room)
			for step in 4:
				var slot := run.shaft_story.next_slot(depth + 1, room)
				if slot < 0:
					break
				run.shaft_story.use(depth + 1, room, slot)
		if state.saga():
			state.items[0][Journey.Descent.Loot.make(state.saga())] = Vector2(0.5, 0)
		for j in 64:
			var blade := Journey.Descent.Loot.make("hatchet")
			blade.fit_grip("short")
			state.items[j % 12][blade] = Vector2(0.135792 * (j % 7), -0.246813 * (j / 7.0))
		check.call(not run.can_drop() and state.shaft_drops() == 64, "Vorrat belegt keinen Ablageplatz")
	run._enter(10, Vector2.ZERO, run.game.hero)
	var saved := Checkpoint.encode(trip)
	var text := JSON.stringify(saved, "", true, true)
	var loaded := Checkpoint.decode(JSON.parse_string(text))
	check.call(loaded and text.to_utf8_buffer().size() <= Store.LIMIT and Checkpoint.encode(loaded) == saved,
		"Vier volle Ebenen, Vorräte, Sagenwaffen und voller Rucksack passen samt Griffen unter 64 KiB")
	saved.shaft.floors[3].corners["CT"] = 1
	check.call(not Checkpoint.decode(saved), "Keine Hinterhalte in der letzten Torhalle")
	saved.shaft.floors[3].corners.erase("CT")
	saved.shaft.floors[0].ground.append(saved.shaft.floors[0].ground[0])
	check.call(not Checkpoint.decode(saved), "Kein 65. abgelegtes Stück neben den Vorräten")


func _returns(check: Callable, level: int, value: int, detour: bool) -> void:
	var trip := Journey.new(value)
	trip.returned = true
	trip.completed = true
	trip.shaft_cleared = level - 1
	trip.enter_shaft(value == 2828)
	var run := trip.run
	for state in run.floors:
		var plan := state.plan
		for base: int in [0, 4, 8]:
			var via := base + 3 if detour and base + 3 == plan.shaft.bypass else base + 1
			var entry := plan.room(base)
			var branch := plan.room(via)
			var gate := plan.room(base + 2)
			var a := plan.cell(base) - plan.cell(via)
			var b := plan.cell(base + 2) - plan.cell(via)
			check.call(via in plan.neighbors(base) and base + 2 in plan.neighbors(via), "Direktweg oder Schleife")
			check.call(not entry.path(entry.arrival(-a), Vector2.ZERO).is_empty()
				and not branch.path(branch.arrival(a), branch.door_point(b)).is_empty()
				and not gate.path(gate.arrival(-b), Vector2.ZERO).is_empty()
				and not branch.path(branch.arrival(b), branch.door_point(a)).is_empty(), "Hin- und Rückweg frei")
		var waves := Waves.new(plan.shaft_floor, 10)
		var room := plan.room(10)
		for wave in waves.groups.size():
			waves.mark(wave, room, Vector2.ZERO)
			check.call(waves.clear_for(Vector2.ZERO) and not waves.clear_for(waves.arrivals[0])
				and waves.arrivals.size() == waves.groups[wave].kinds.size() and Waves.WARNING >= 1.1,
				"Belegter Zugang muss neu markiert werden")


func _preparations(check: Callable) -> void:
	for mask in 4:
		var trip := Journey.new(1873)
		trip.completed = true
		trip.returned = true
		for i in 2:
			var id: String = [Journey.Contract.RECOVER, Journey.Contract.DEFEND][i]
			check.call(trip.accept(id), "Beide Aufträge bleiben erreichbar")
			trip.run.contract.done = bool(mask & (1 << i))
			trip.run.returned = true
			trip.return_home()
			trip = Checkpoint.decode(Checkpoint.encode(trip))
		check.call(trip.preparations == mask, "Nur erfüllte Aufträge verändern die Werkbank")
		trip.shaft_cleared = 2
		trip.enter_shaft()
		var loaded := Checkpoint.decode(Checkpoint.encode(trip))
		check.call(loaded.run.shaft_story.contracts == mask, "Vorarbeiten erhalten")
		var bad := Checkpoint.encode(trip)
		bad.preparations = 4
		check.call(Checkpoint.decode(bad) == null, "Keine weiteren Auftragsbits")

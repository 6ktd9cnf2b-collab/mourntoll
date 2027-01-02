extends RefCounted

const Checkpoint = preload("res://game/checkpoint.gd")
const Journey = preload("res://game/journey.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Descent = preload("res://game/descent.gd")
const Pilgrim = preload("res://tests/pilgrim.gd")


func run(check: Callable) -> void:
	_mill(check)
	var trip := Journey.new(42)
	_checkpoints(trip, check)
	_homecoming(check)
	_guardian_reward(check)
	_guardian_limits(check)
	_lure_trap(check)
	for region: String in ["fen", "frost"]:
		_hazard(Journey.new(1873), region, check)
		var plans := {}
		for value in [0, 1, 2, 3, 1873, 2828, 999999999]:
			_routes(Journey.new(value), region, plans, check)
		check.call(plans.size() > 2, "Unterschiedliche Wege je Seed in " + region)
		for role: String in ["pilgrim", "sentinel", "ranger"]:
			_play(Journey.new(1873), region, role, check)


func _mill(check: Callable) -> void:
	var trip := Journey.new(1873)
	check.call(not trip.explore("mill"), "Das Schöpfwerk erfordert den Moorhirsch")
	trip.returned = true
	trip.freed.append("fen")
	check.call(trip.explore("mill"), "Jara öffnet den eigenständigen Ausflug ohne Unterricht")
	if not trip.run:
		return
	var run := trip.run
	check.call(not run.guarded() and run.hazard == null and run.floors.size() == 1
		and not run.travel(Dungeon.CACHE), "Sicherer Einstieg ohne Abkürzung zum Rad")
	check.call(Pilgrim.visit(run, Dungeon.HUB) and not run.travel(Dungeon.EXIT)
		and Pilgrim.visit(run, Dungeon.ENTRY), "Vor dem Stellen des Wehrs ist Umkehren möglich")
	check.call(Pilgrim.visit(run, Descent.HOME) and trip.return_home().is_empty()
		and not trip.grove_open() and not trip.completed, "Der Abbruch ändert weder Nachtwald noch Auftrag")
	for value in 128:
		var weapon := []
		for side: String in Dungeon.Mill.BANKS:
			for repeat in 2:
				var found := _round_trip(value, side, repeat == 1)
				if not found or (weapon and found != weapon):
					check.call(false, "Schöpfwerk %d, %s, Lauf %d gescheitert oder andere Beute" % [value, side, repeat])
					return
				weapon = found
				check.call(true, "Schöpfwerk bis zur Heimkehr, Seed %d" % value)


func _round_trip(value: int, side: String, reload: bool) -> Array:
	var trip := Journey.new(value)
	trip.returned = true
	trip.completed = reload
	trip.freed.append("fen")
	if not trip.explore("mill") or not Pilgrim.visit(trip.run, Dungeon.HUB):
		return []
	var run := trip.run
	if not _device(run) or not run.choose_bank(side) or run.choose_bank("east") or run.use_mill():
		return []
	if not Pilgrim.visit(run, Dungeon.EXIT) or run.use_mill() or run.hazard or run.guardian_bonus:
		return []
	var kind := "lancer" if side == Dungeon.Mill.WEST else "archer"
	if run.game.enemies.size() != 1 or run.game.enemies[0].kind != kind or not Pilgrim.fight(run):
		return []
	if reload:
		trip = Checkpoint.decode(Checkpoint.encode(trip))
		if not trip:
			return []
		run = trip.run
	if run.ground() or not _device(run) or run.ground().size() != 1 or run.use_mill():
		return []
	var item = run.ground().keys()[0]
	if item.slot != "weapon" or not run.game.room.walkable(run.ground()[item]):
		return []
	run.collect(item)
	for tick in 600:
		run.advance(Pilgrim.STEP)
		if run.ground().is_empty():
			break
	if item not in trip.inventory.bag or not Pilgrim.visit(run, Dungeon.CACHE) or run.warded:
		return []
	if not Pilgrim.visit(run, Dungeon.ENTRY) or not Pilgrim.visit(run, Descent.HOME):
		return []
	if trip.return_home() or trip.run or trip.completed != reload or trip.freed != ["fen"] or not trip.mill_open():
		return []
	if reload and not trip.enter_shaft():
		return []
	return [item.id, item.affix, item.bonus]


func _device(run: Descent) -> bool:
	if not run.use_mill():
		return false
	for tick in 600:
		run.advance(Pilgrim.STEP)
		if run.game.route.is_empty():
			return true
	return false


func _lure_trap(check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.returned = true
	trip.freed.append("fen")
	trip.study("lure")
	trip.explore("fen")
	var run := trip.run
	var game := run.game
	game.hero_pos = Vector2(-2, 4)
	game.enemies[0].pos = Vector2(-2, -1.8)
	game.enemies[1].pos = Vector2(-3, -1.7)
	game.alert = true
	run.hazard.advance(1.25, game, false)
	check.call(run.cast_spell("lure").is_empty(), "Lockgeläut im angekündigten Dornenkreis")
	run.move_to(Vector2(-6, 4))
	for tick in 100:
		run.advance(1.0 / 60)
	check.call(game.hero.hp == 100 and game.enemies[0].fighter.hp == 27 and game.enemies[1].fighter.hp == 21
		and run.guarded() and run.skills.xp == 0, "Nur die Dornen treffen beide Verfolger und kein Sieg wird ausgelöst")
	run.restore(Dungeon.ENTRY, [], true, 100)
	run.game.hero_pos = Vector2(-2, 4)
	run.game.warden_pos = Vector2(-2, -1.8)
	run.game.alert = true
	check.call(run.cast_spell("lure").is_empty(), "Noch ein Echo vor dem Raumwechsel")
	var previous := run.magic
	run.restore(Dungeon.HUB, [Dungeon.ENTRY], false, 100)
	check.call(previous.active.is_empty() and run.magic.active.is_empty(), "Beim Raumwechsel endet das Echo")
	run.restore(Dungeon.ENTRY, [], true, 1)
	game = run.game
	game.hero_pos = Vector2(-2, 4)
	game.warden_pos = Vector2(-2, -1.8)
	game.alert = true
	run.hazard.advance(1.25, game, false)
	run.hazard.advance(1.6, game, false)
	check.call(run.cast_spell("lure").is_empty(), "Im neuen Raum ist das Echo wieder möglich")
	run.advance(0.1)
	check.call(game.hero.hp == 0 and run.magic.active.is_empty(), "Niederlage entfernt auch ein frisches Echo")


func _guardian_reward(check: Callable) -> void:
	for region in ["fen", "frost", "grove"]:
		for injured in [false, true]:
			var trip := Journey.new(1873)
			trip.choose_calling("sentinel")
			if region == "grove":
				trip.returned = true
				trip.freed.assign(["fen", "frost"])
			trip.explore(region)
			var run := trip.run
			var start := trip.inventory.gold
			run.restore(Dungeon.EXIT, [Dungeon.ENTRY, Dungeon.HUB], true, 130)
			if injured:
				run.game.alert = true
				run.hazard.advance(1.3, run.game, false)
				run.hazard.advance(1.64, run.game, false)
				run.advance(Pilgrim.STEP)
				check.call(run.game.hero.hp == 121, "Treffer durch die Falle in " + region)
			run.game.hero_pos = run.game.warden_pos
			run.game.warden.hp = 1
			var payments := []
			run.victory.connect(func(gold, _xp, _info): payments.append(gold))
			check.call(run.cast().is_empty() and run.game.hero.hp == 130, "Heilender letzter Schlag")
			var prize := 8 if injured else 12
			check.call(payments == [prize] and trip.inventory.gold == start + prize,
				"Vier Bonusmünzen nur ohne Treffer, auch nach Heilung in " + region)
			var loaded := Checkpoint.decode(Checkpoint.encode(trip))
			check.call(loaded and not loaded.run.guarded() and loaded.run.guardian_bonus == 0
				and loaded.inventory.gold == start + prize,
				"Sieg und Münzen bleiben gespeichert")
			if loaded:
				loaded.run.advance(Pilgrim.STEP)
				check.call(not loaded.run.cast().is_empty() and loaded.inventory.gold == start + prize,
					"Keine zweite Auszahlung nach dem Laden")


func _guardian_limits(check: Callable) -> void:
	var trip := Journey.new(42)
	trip.explore("frost")
	var run := trip.run
	check.call(run.guardian_bonus == 0, "Kein Bonus am Eingang")
	run.restore(Dungeon.EXIT, [Dungeon.ENTRY, Dungeon.HUB, Dungeon.CACHE], true, 100)
	var foe := run.game.enemies[0]
	run.game.hero_pos = foe.pos + Vector2.UP
	foe.begin_attack(run.game.hero_pos, run.game.hero_pos, run.game.room)
	run.advance(foe.fighter.windup)
	check.call(run.warded and run.game.hero.hp < 100 and run.guardian_bonus == 0,
		"Ein Treffer des Eisuhus kostet auch mit Segen den Bonus")
	var limit := Descent.Inventory.MAX_GOLD
	for capacity in [0, 7, 8, 9, 12, 100]:
		trip.inventory.gold = limit - capacity
		run.restore(Dungeon.EXIT, [Dungeon.ENTRY, Dungeon.HUB], true, 100)
		check.call(run.guardian_bonus == clampi(capacity - 8, 0, 4), "Nur auszahlbare Münzen ankündigen")
		run.game.warden.hp = 1
		run.game.hero_pos = run.game.warden_pos + Vector2.UP
		run.attack()
		for i in 30:
			run.advance(Pilgrim.STEP)
		check.call(not run.guarded() and trip.inventory.gold == mini(limit, limit - capacity + 12),
			"Normaler Hieb und Geldbeutel mit %d freien Münzplätzen" % capacity)
	trip = Journey.new(42)
	trip.depart()
	trip.run.restore(Dungeon.EXIT, [Dungeon.ENTRY, Dungeon.HUB], true, 100)
	check.call(trip.run.guardian_bonus == 0, "Kein Hüterbonus am Schacht der Vorkrypta")


func _routes(trip: Journey, region: String, plans: Dictionary, check: Callable) -> void:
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
		var reachable := not room.hall.gaps.is_empty()
		for point in stops:
			reachable = reachable and not room.path(stops[0], point).is_empty()
		for gap in room.hall.gaps:
			reachable = reachable and not room.walkable(gap.get_center())
		check.call(reachable, "%s Seed %d Raum %d mit sicheren Übergängen" % [region, trip.seed_value, index])


func _play(trip: Journey, region: String, role: String, check: Callable) -> void:
	trip.choose_calling(role)
	trip.completed = role == "ranger"
	trip.explore(region)
	for index in [Dungeon.ENTRY, Dungeon.HUB, Dungeon.CACHE, Dungeon.HUB, Dungeon.EXIT]:
		if index != Dungeon.ENTRY and not Pilgrim.visit(trip.run, index):
			check.call(false, "Unerreichbarer Raum %d" % index)
			return
		var copy := Checkpoint.decode(JSON.parse_string(JSON.stringify(Checkpoint.encode(trip))))
		check.call(copy and copy.run.plan.expedition == region and copy.run.current == index
			and copy.inventory.calling == role, "Laden vor dem Kampf erhält Pfad, Raum und Klasse")
		if not copy:
			return
		trip = copy
		var run: Descent = trip.run
		if index == Dungeon.CACHE:
			check.call(run.ground().is_empty() and not run.warded, "Erst Wachen, dann Segen und Rüstung")
		if run.guarded():
			check.call(not run.travel(Descent.HOME), "Kein Überspringen der Wache")
			if not Pilgrim.fight(run):
				check.call(false, "%s scheitert in %s, Raum %d" % [role, region, index])
				return
		var back := Checkpoint.decode(Checkpoint.encode(trip))
		check.call(back and not back.run.guarded() and back.run.visited == run.visited,
			"Gelöste Räume bleiben gelöst")
		if index == Dungeon.CACHE:
			check.call(back.run.warded and back.run.ground().size() == 1
				and back.run.ground().keys()[0].slot == "armor", "Gesicherte Belohnung am Schrein")
		if index == Dungeon.EXIT:
			check.call(run.warded, "Der Schrein schützt in der letzten Schlacht")
			check.call(run.ground().size() == 1 and run.ground().keys()[0].rare and run.forward() == Descent.HOME,
				"Seltene Beute und direkter Heimweg")
	check.call(Pilgrim.visit(trip.run, Descent.HOME), "Zurück ins Dorf")
	trip.return_home()
	check.call(not trip.run and trip.returned and trip.completed == (role == "ranger"),
		"Nebenpfade erhalten den Fortschritt im Hauptauftrag")
	trip.depart()
	check.call(trip.run.floors.size() == 3 and trip.run.plan.expedition.is_empty(), "Der Brunnen bleibt offen")


func _homecoming(check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.explore("fen")
	if not Pilgrim.fight(trip.run) or not Pilgrim.visit(trip.run, Descent.HOME):
		check.call(false, "Frühe Rückkehr aus dem Moor")
		return
	trip.return_home()
	var old := Checkpoint.encode(trip)
	check.call(old.get("freed") == [], "Unvollendeter Ausflug befreit keinen Hüter")
	old.version = 6
	old.erase("freed")
	var previous := Checkpoint.decode(old)
	check.call(previous and previous.get("freed") == [], "Version 6 ohne Befreiungen bleibt lesbar")
	var missing := Checkpoint.encode(trip)
	missing.erase("freed")
	check.call(not Checkpoint.decode(missing), "Fehlende Befreiungen im neuen Speicherformat")
	for bad in [null, 1, {}, "fen", [false], ["owl"], ["fen", "fen"], ["fen", "frost", "fen"]]:
		var data := Checkpoint.encode(trip)
		data.freed = bad
		check.call(not Checkpoint.decode(data), "Fehlerhafte Befreiungen abgelehnt")
	var first := Checkpoint.encode(Journey.new(7))
	first.freed = ["fen"]
	check.call(not Checkpoint.decode(first), "Kein befreiter Hüter vor der ersten Rückkehr")
	for region: String in ["frost", "fen", "frost"]:
		trip.explore(region)
		var run := trip.run
		if not (Pilgrim.fight(run) and Pilgrim.visit(run, Dungeon.HUB)
				and Pilgrim.visit(run, Dungeon.EXIT) and Pilgrim.fight(run)):
			check.call(false, "Befreiung auf dem Nebenpfad " + region)
			return
		var copy := Checkpoint.encode(trip)
		if region == "frost" and copy.get("freed", []).is_empty():
			copy.version = 6
			copy.level.generator = 3
			copy.level.floors[0].erase("reach")
			copy.erase("freed")
		trip = Checkpoint.decode(JSON.parse_string(JSON.stringify(copy)))
		if not trip or not Pilgrim.visit(trip.run, Descent.HOME):
			check.call(false, "Gesicherten Sieg ins Dorf mitnehmen")
			return
		trip.return_home()
	trip.depart()
	trip = Checkpoint.decode(Checkpoint.encode(trip))
	check.call(trip and trip.get("freed") == ["frost", "fen"] and not trip.completed,
		"Beide Befreiungen bleiben einmalig bis ins Gewölbe erhalten")


func _checkpoints(trip: Journey, check: Callable) -> void:
	check.call(not trip.explore("nowhere") and not trip.run, "Unbekanntes Gebiet ablehnen")
	check.call(trip.explore("fen") and not trip.explore("frost"), "Keine Reise aus laufender Reise")
	var saved := Checkpoint.encode(trip)
	check.call(saved.level.generator == Dungeon.VERSION and Checkpoint.decode(saved) != null,
		"Neue Nebenpfade verwenden die größeren Räume")
	for pair in [["expedition", "other"], ["expedition", 8], ["expedition", ""],
			["depth", 1], ["generator", 2], ["floors", []], ["room", "chamber"]]:
		var broken := saved.duplicate(true)
		broken.level[pair[0]] = pair[1]
		check.call(not Checkpoint.decode(broken), "Ungültige Pfaddaten ablehnen " + str(pair))
	var hidden := saved.duplicate(true)
	hidden.level.floors[0].visited.append_array(["junction", "shaft", "chamber"])
	hidden.level.room = "chamber"
	hidden.level.guarded = false
	hidden.completed = true
	check.call(not Checkpoint.decode(hidden), "Keine fremde Kammer auf dem Nebenpfad")
	saved.version = 5
	check.call(not Checkpoint.decode(saved), "Kein Nebenpfad im alten Speicherformat")
	var old := Journey.new(1)
	old.choose_calling("ranger")
	old.depart(5)
	saved = Checkpoint.encode(old)
	saved.version = 5
	var copy := Checkpoint.decode(saved)
	check.call(copy and copy.inventory.calling == "ranger" and copy.run.floors.size() == 3,
		"Spielstände der Version 5 bleiben lesbar")


func _hazard(trip: Journey, region: String, check: Callable) -> void:
	trip.explore(region)
	var trap := trip.run.hazard
	var game := trip.run.game
	var start := game.hero_pos
	game.warden_pos = start + Vector2(0.9, 0)
	var life := game.hero.hp
	var foe := game.warden.hp
	trap.advance(10.0, game, false)
	check.call(not trap.warning and game.hero.hp == life, "Keine Falle vor dem Kampf")
	game.alert = true
	trap.advance(1.6, game, false)
	check.call(trap.warning and trap.contains(start) and game.hero.hp == life,
		"Warnfläche vor dem Treffer")
	check.call(trap.contains(start + Vector2(0, 1.8)) == (region == "fen")
		and trap.contains(start + Vector2(3.2, 0)) == (region == "frost"), "Dornenkreis und Eisspur")
	game.hero_pos = start + Vector2(0, -3.1)
	check.call(game.room.walkable(game.hero_pos), "Freier Ausweichpunkt")
	trap.advance(2, game, false)
	check.call(not trap.warning and game.hero.hp == life and game.warden.hp < foe,
		"Ausweichen rettet die Figur und schadet dem Gegner")
	for shield in [true, false]:
		trap.advance(3.5, game, shield)
		trap.advance(2.0, game, shield)
		check.call((game.hero.hp == life) == shield, "Nur der Segen hält die Falle auf")

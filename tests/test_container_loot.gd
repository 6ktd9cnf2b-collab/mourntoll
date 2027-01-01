extends RefCounted

const Journey = preload("res://game/journey.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Checkpoint = preload("res://game/checkpoint.gd")
const Loot = preload("res://game/loot.gd")
const Inventory = preload("res://game/inventory.gd")


func run(check: Callable) -> void:
	_rewards(check)
	_passing(check)
	_powder(check)
	_village(check)
	_checkpoint(check)


func _rewards(check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.depart()
	var run := trip.run
	var at := run.game.hero_pos
	var before := Checkpoint.encode(trip)
	for slot in [-1, 16, 40, 64]:
		check.call(run.break_container(slot, at).is_empty(), "Kein fremder Behälterplatz in der Gruft")
	check.call(run.break_container(0, Vector2.INF).is_empty()
		and run.break_container(0, run.game.room.pillars[0].get_center()).is_empty()
		and Checkpoint.encode(trip) == before, "Unbegehbare Punkte verändern nichts")
	var other := Checkpoint.decode(before)
	var gold := trip.inventory.gold
	var kinds := {}
	for slot in 16:
		var result := run.break_container(slot, at)
		kinds[[result.gold > 0, result.tonic]] = true
		check.call(result.gold >= 0 and result.gold <= 4 and run.break_container(slot, at).is_empty(),
			"Jeder Behälter gibt höchstens einmal bis zu vier Münzen")
		gold += result.gold
		check.call(trip.inventory.gold == gold, "Nur die ausgewiesenen Münzen sind gutgeschrieben")
	check.call(kinds.size() == 4 and not run.ground().is_empty() and run.ground().keys().all(
		func(item): return item.id == "tonic" and run.game.room.walkable(run.ground()[item]) and run.ground()[item] != at),
		"Alle vier Beuteergebnisse kommen vor und Tränke liegen auf freiem Boden")
	for slot in range(15, -1, -1):
		other.run.break_container(slot, at)
	check.call(Checkpoint.encode(other) == Checkpoint.encode(trip), "Die Reihenfolge verändert die Beute nicht")
	var capped := Checkpoint.decode(before)
	capped.inventory.gold = Inventory.MAX_GOLD - 1
	check.call(capped.run.break_container(0, at).gold == 1 and capped.run.break_container(1, at).gold == 0
		and capped.inventory.gold == Inventory.MAX_GOLD, "Die Goldgrenze begrenzt auch die Anzeige")


func _village(check: Callable) -> void:
	var trip := Journey.new(14)
	for i in Inventory.GRID.x * Inventory.GRID.y:
		trip.inventory.pickup(Loot.make("mana"))
	var before := Checkpoint.encode(trip)
	check.call(trip.break_barrel(-1).is_empty() and trip.break_barrel(4).is_empty()
		and trip.break_barrel(1) == {"full": true} and Checkpoint.encode(trip) == before,
		"Die volle Tasche lässt Trank, Münzen und Fass zusammen unangetastet")
	trip.depart()
	trip.run.returned = true
	trip.return_home()
	trip = Checkpoint.decode(Checkpoint.encode(trip))
	check.call(trip.seed_value == 15 and trip.break_barrel(1) == {"full": true},
		"Ein neuer Abstiegsseed ändert den Inhalt des wartenden Dorffasses nicht")
	trip.inventory.drop(trip.inventory.bag.keys()[0])
	var reward := trip.break_barrel(1)
	check.call(reward.get("tonic", false) and reward.gold > 0 and trip.inventory.tonics().size() == 1
		and trip.inventory.gold == before.gold + reward.gold, "Der nächste Versuch nimmt beides auf")
	trip = Checkpoint.decode(Checkpoint.encode(trip))
	trip.depart()
	check.call(trip.break_barrel(0).is_empty(), "Im Abstieg ist kein Dorffass erreichbar")
	trip.run.returned = true
	trip.return_home()
	check.call(trip.broken_barrels == 2 and trip.break_barrel(1).is_empty(),
		"Auch nach Laden und Heimkehr bleibt das Dorffass leer")


func _checkpoint(check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.depart()
	var run := trip.run
	for i in 63:
		run.ground()[Loot.make("mana")] = run.game.hero_pos
	run.break_container(4, run.game.hero_pos)
	run.visited.assign([Dungeon.ENTRY, Dungeon.HUB, Dungeon.EXIT])
	run.depth = 1
	run.restore(Dungeon.ENTRY, [], true, 100)
	var at := run.game.hero_pos
	check.call(not run.break_container(4, at).is_empty() and not run.break_container(21, at).is_empty()
		and run.break_container(22, at).is_empty(), "Räume sind getrennt und Salzfässer haben eigene Plätze")
	var data := Checkpoint.encode(trip)
	var restored := Checkpoint.decode(JSON.parse_string(JSON.stringify(data, "", true, true)))
	check.call(restored and restored.run.break_container(21, at).is_empty()
		and restored.run.floors[0].broken[Dungeon.ENTRY] == 16 and Checkpoint.encode(restored) == data,
		"Auch oberhalb von 64 Funden bleiben Trank und hohe Bits beim Laden erhalten")
	var excess := data.duplicate(true)
	var ground: Array = excess.level.floors[0].ground
	check.call(ground.size() == 65, "Ein zusätzlicher Heiltrank passt zu 64 regulären Funden")
	while ground.size() <= Checkpoint.MAX_GROUND + Checkpoint.EXTRA_TONICS:
		ground.append(ground[63])
	check.call(not Checkpoint.decode(excess), "Auch die Anzahl zusätzlicher Heiltränke ist begrenzt")
	for invalid in [null, true, -1, 16, 1.5, "1"]:
		var corrupt := data.duplicate(true)
		corrupt.broken_barrels = invalid
		check.call(not Checkpoint.decode(corrupt), "Ungültige Fassmaske im Dorf")
	for invalid in [null, [], {1: 1}, {"entry": 0}, {"entry": 2.5}, {"entry": true},
			{"entry": 1 << 22}, {"entry": -1}, {"junction": 1}, {"unknown": 1}]:
		var corrupt := data.duplicate(true)
		corrupt.level.floors[1].broken = invalid
		check.call(not Checkpoint.decode(corrupt), "Ungültige Behälterdaten oder unbesuchter Raum")
	var old := Checkpoint.encode(Journey.new(42))
	var invalid_seed := old.duplicate(true)
	invalid_seed.village_seed = -1
	check.call(not Checkpoint.decode(invalid_seed), "Ungültiger Startwert für die Dorffässer")
	old.erase("village_seed")
	old.erase("broken_barrels")
	check.call(not Checkpoint.decode(old), "Die neue Version benötigt die Fassmaske")
	old.version = 21
	old.spell_bar = old.quick_bar.slice(6)
	var legacy := Checkpoint.decode(old)
	legacy.depart()
	old = Checkpoint.encode(legacy)
	for floor_data in old.level.floors:
		floor_data.erase("broken")
	check.call(not Checkpoint.decode(old), "Die neue Version benötigt pro Ebene die Behältermasken")
	old.version = 21
	old.spell_bar = old.quick_bar.slice(6)
	old.erase("broken_barrels")
	legacy = Checkpoint.decode(old)
	check.call(legacy and not legacy.broken_barrels and legacy.run.floors.all(
		func(state): return state.broken.is_empty()), "Version 21 beginnt mit unversehrten Behältern")


func _passing(check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.depart()
	var run := trip.run
	var at := run.game.hero_pos
	var bottle := Loot.make("tonic")
	var blade := Loot.make("bronze")
	var other := Loot.make("tonic")
	run.ground()[bottle] = at + Vector2.RIGHT * 1.5
	run.ground()[blade] = at + Vector2.RIGHT
	run.ground()[other] = at + Vector2.RIGHT * 2
	run.move_to(at + Vector2.RIGHT * 3)
	run.advance(1.0)
	check.call(bottle in trip.inventory.bag and other in trip.inventory.bag and blade in run.ground()
		and run.game.hero_pos.distance_to(at) > 2.8, "Beim Vorbeilaufen nur die beiden Tränke einsammeln")
	run.auto_gear = true
	var manual := []
	run.picked_up.connect(func(item): manual.append(item))
	run.collect(blade)
	for tick in 60:
		run.advance(1.0 / 60)
	check.call(manual == [blade] and trip.inventory.bag.size() == 3 and run.ground().is_empty(),
		"Bewusster Klick erreicht genau einmal den Vergleich")
	trip.inventory.drop(blade)
	run.drop(blade)
	var spot: Vector2 = run.ground()[blade]
	run.move_to(spot)
	run.advance(0.4)
	check.call(blade in run.ground(), "Kein sofortiges Zurücknehmen abgelegter Ausrüstung")
	run.move_to(at + Vector2.RIGHT * 3)
	run.advance(1.0)
	run.move_to(spot)
	run.advance(1.0)
	check.call(blade in trip.inventory.bag and trip.inventory.quick_key(blade) == 2,
		"Nach Rückkehr kommt die Waffe auf den freien Platz")
	run.auto_supplies = false
	var left := Loot.make("tonic")
	run.ground()[left] = run.game.hero_pos
	run.move_to(at + Vector2.RIGHT * 3)
	run.advance(0.5)
	check.call(left in run.ground(), "Auch im Laufen bleibt die ausgeschaltete Automatik aus")


func _powder(check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.depart()
	var run := trip.run
	run.depth = 2
	run.restore(Dungeon.ENTRY, [], true, 100)
	var fire := run.game.powder
	if not fire:
		return
	var before := run.floors[2].broken.duplicate()
	fire.light(0)
	fire.advance(10.0, run.game)
	check.call(run.floors[2].broken == before and not run.break_container(0, Dungeon.START).is_empty(),
		"Die ganze Kette verbraucht keinen einzigen Beuteplatz")

extends RefCounted

const Journey = preload("res://game/journey.gd")
const D = Journey.Descent
const Checkpoint = preload("res://game/checkpoint.gd")


func run(check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.depart()
	var run := trip.run
	run.restore(1, [0], false, 100)
	run.game.hero_pos = run.threshold(2)
	run.travel(2)
	run.advance(0.01)
	check.call(run.get("finale") != null, "Vor der Torwache beginnt der Ansturm")
	if not run.get("finale"):
		return
	var before := Checkpoint.encode(trip)
	var gold := run.inventory.gold
	var start := run.game.hero_pos
	check.call(not run.exits_open() and run.guarded(), "Nur die Ziele des Finales öffnen das Tor")
	var loaded := Checkpoint.decode(before)
	check.call(loaded and loaded.run.get("finale") and loaded.run.game.hero_pos == start, "Sicherer Startpunkt")
	var ids := {}
	for step in 320:
		if not run.get("finale"):
			break
		for foe in run.game.enemies:
			if foe.fighter.hp:
				check.call(not ids.has(foe.serial), "Jede Wache kommt genau einmal")
				ids[foe.serial] = true
				foe.fighter.take_damage(999)
		run.advance(0.25)
	check.call(not run.get("finale") and run.current == 2 and run.guarded() and run.inventory.gold == gold,
		"Tor offen, Raumprämie bleibt bei der bisherigen Wache")
	loaded = Checkpoint.decode(Checkpoint.encode(trip))
	check.call(loaded and not loaded.run.get("finale") and loaded.run.guarded(), "Neustart direkt vor der Wache")
	_series(check)


func _series(check: Callable) -> void:
	var run := D.new(1873)
	run.restore(1, [0], false, 100)
	var game := run.game
	game.hero_pos = Vector2(0, 43)
	game.start_patrol(["archer"], [Vector2(1, 43)])
	game.road_pending = true
	for i in range(1, 105):
		game._add_enemy("archer", Vector2(1,43), true)
		game.enemies[i].serial = i
	for i in 99:
		game.enemies[i].fighter.take_damage(999)
		if i + 1 in [24, 25, 49, 50]:
			var expected := 14 if i < 24 else (16 if i < 49 else 18)
			check.call(game.wrath.get("radius") == expected and game.wrath.get("power") == (60 if i < 49 else 80),
				"Reichweite und Schaden am Übergang %d" % [i + 1])
	check.call(game.ring() and game.streak == 99, "G erhält die Serie")
	game.enemies[99].fighter.take_damage(999)
	game.enemies[100].fighter.take_damage(999)
	check.call(game.streak == 101 and game.wrath.get("radius") == 22 and game.wrath.get("power") == 120,
		"Ein großer Schlag beim Sprung von 99 auf 101")
	game.advance(1.2)
	check.call(game.wrath.charge == 0 and game.wrath.hits.size() == 4, "Kein Selbstaufladen oder Doppelkontakt")
	game.advance(3.1)
	check.call(not game.streak and game.wrath.get("radius") == 14, "Alle Boni nach drei Sekunden zurückgesetzt")

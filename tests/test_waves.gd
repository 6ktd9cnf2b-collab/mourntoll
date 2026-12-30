extends RefCounted

const Checkpoint = preload("res://game/checkpoint.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Journey = preload("res://game/journey.gd")


func run(check: Callable) -> void:
	var trip := Journey.new(1874)
	trip.returned = true
	trip.depart()
	var run := trip.run
	var game := run.game
	var known := []
	var pairs := 0
	for room in [Dungeon.ENTRY, Dungeon.EXIT]:
		var before := Checkpoint.encode(trip)
		var gold := trip.inventory.gold
		for wave in 10:
			if not run.guarded():
				break
			if game.enemies.size() == 1:
				known.append(game.enemies[0].kind)
			else:
				pairs += 1
				for foe in game.enemies:
					check.call(foe.kind in known, "Jede Gegnerart tritt zuerst allein auf")
				run.attack(1)
				check.call(game.target_index == 1, "Das angeklickte zweite Ziel wird ausgewählt")
			check.call(run.guarded() and not run.travel(Dungeon.HUB), "Ein Kampf sperrt die Tür")
			for i in game.enemies.size():
				var foe = game.enemies[game.target_index]
				foe.fighter.hp = 1
				game.hero_pos = foe.pos
				run.skills.reset()
				check.call(run.cast().is_empty(), "Tödliche Fähigkeit trifft das gewählte Ziel")
				if i + 1 < game.enemies.size():
					check.call(run.guarded() and game.alert and trip.inventory.gold == gold,
						"Teilsieg beendet den Kampf nicht")
			if run.guarded():
				check.call(trip.inventory.gold == gold and not run.travel(Dungeon.HUB),
					"Keine Prämie oder offene Tür zwischen den Wellen")
				for tick in 90:
					run.advance(1.0 / 60)
				var retry := Checkpoint.decode(before).run
				check.call(retry.guarded() and retry.game.enemies[0].kind == ("warden" if room == Dungeon.ENTRY else "cantor"),
					"Neustart am Anfang des Raums")
		check.call(not run.guarded() and trip.inventory.gold == gold + 8,
			"Nur eine Raumprämie nach der letzten Welle")
		if room == Dungeon.ENTRY:
			for dest in [Dungeon.HUB, Dungeon.EXIT]:
				run.travel(dest)
				for tick in 400:
					run.advance(1.0 / 60)
					if run.current == dest:
						break
			game = run.game
	check.call(known.size() == 6 and pairs >= 2, "Sechs Einzelbegegnungen vor gemischten Paaren")

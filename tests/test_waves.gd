extends RefCounted

const Checkpoint = preload("res://game/checkpoint.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Journey = preload("res://game/journey.gd")
const Pilgrim = preload("res://tests/pilgrim.gd")
const Loot = preload("res://game/loot.gd")
const Fighter = preload("res://game/fighter.gd")


func run(check: Callable) -> void:
	_intermission(check)
	await _scene(check)
	for seed_value in [1874, 42, 7]:
		var trial := Journey.new(seed_value)
		trial.returned = true
		trial.depart()
		check.call(Pilgrim.fight(trial.run) and Pilgrim.visit(trial.run, Dungeon.HUB)
			and Pilgrim.visit(trial.run, Dungeon.EXIT) and Pilgrim.fight(trial.run),
			"Alle Gegner ohne Ausrüstung und Fähigkeiten besiegbar bei Seed %d" % seed_value)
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


func _intermission(check: Callable) -> void:
	var trip := Journey.new(42)
	trip.returned = true
	trip.depart()
	var run := trip.run
	var game := run.game
	game.warden_pos = game.hero_pos + Vector2.UP
	game.warden.hp = 1
	run.attack()
	run.advance(game.hero.windup)
	var item := Loot.make("tonic")
	var goal := Vector2(6.5, 1)
	run.ground()[item] = goal
	run.collect(item)
	for tick in 68:
		run.advance(1.0 / 60)
	check.call(game.hero.phase == Fighter.Phase.IDLE and game.hero_pos != Dungeon.START,
		"Die Figur erholt sich und läuft während der Atempause weiter")
	check.call(run.ground().has(item) and not game.route.is_empty() and game.route[-1] == goal,
		"Die nächste Welle erhält den Laufweg und erlaubt keine Aufnahme aus der Ferne")


func _scene(check: Callable) -> void:
	var scene := preload("res://game/duel.tscn").instantiate()
	var tree: SceneTree = Engine.get_main_loop()
	scene.store.path = "user://test-waves-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene.sound.muted = true
	scene.journey.returned = true
	scene.journey.depart()
	scene._begin()
	scene.game.warden_pos = scene.game.hero_pos + Vector2.UP
	scene.game.warden.hp = 1
	scene.game.hero.hp = 10
	scene._cast()
	for tick in 62:
		scene._physics_process(1.0 / 60)
	check.call(scene.warden.kind == "archer" and scene.hero._recoil == 0.0 and scene.game.hero.hp == 100,
		"Die Verstärkung ersetzt den Hüter und die Heilung löst keine Trefferreaktion aus")
	scene._save()
	check.call(not FileAccess.file_exists(scene.store.path), "Keine Teilsiege im Spielstand")
	scene.game.hero_pos = scene.descent.plan.stairs(Dungeon.ENTRY)
	scene.game.warden_pos = scene.game.hero_pos + Vector2.RIGHT * 2.8
	scene._physics_process(1.0 / 60)
	check.call(scene.threat.visible and scene.threat.position.y > scene.hero.position.y,
		"Die Warnung vor dem Pfeil bleibt auch auf der Treppe ohne Ton sichtbar")
	scene.sound.stop()
	scene.queue_free()
	await tree.process_frame

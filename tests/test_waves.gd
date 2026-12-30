extends RefCounted

const Descent = preload("res://game/descent.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Journey = preload("res://game/journey.gd")
const Pilgrim = preload("res://tests/pilgrim.gd")
const Loot = preload("res://game/loot.gd")
const Fighter = preload("res://game/fighter.gd")
const Checkpoint = preload("res://game/checkpoint.gd")
const WAVES := [
	{Dungeon.ENTRY: [["warden"]], Dungeon.EXIT: [["skeleton_pike"]]},
	{Dungeon.ENTRY: [["archer"], ["lancer"], ["gnome"]], Dungeon.EXIT: [["cantor"], ["troll"]]},
	{Dungeon.ENTRY: [["stalker"], ["hound"], ["vampire"]],
		Dungeon.EXIT: [["skeleton_axe", "gnome"], ["skeleton_sword", "vampire"]]},
]


func run(check: Callable) -> void:
	_skeletons(check)
	for veteran in [false, true]:
		var trip := Journey.new(1874)
		trip.returned = veteran
		trip.depart()
		for depth in WAVES.size():
			_room(trip.run, WAVES[depth][Dungeon.ENTRY], check)
			check.call(Pilgrim.visit(trip.run, Dungeon.HUB) and Pilgrim.visit(trip.run, Dungeon.EXIT),
				"Nach dem letzten Sieg öffnet sich der Weg zum Ausgang")
			_room(trip.run, WAVES[depth][Dungeon.EXIT], check)
			if depth + 1 < WAVES.size():
				check.call(Pilgrim.visit(trip.run, Descent.DOWN), "Abstieg nach dem letzten Sieg")
	_intermission(check)
	await _scene(check)


func _skeletons(check: Callable) -> void:
	var first := {}
	for value in [1872, 1873, 1874, 999999999]:
		var trip := Journey.new(value)
		trip.depart()
		var run := trip.run
		check.call(Pilgrim.fight(run) and Pilgrim.visit(run, Dungeon.HUB)
			and Pilgrim.visit(run, Dungeon.EXIT), "Schacht für Seed %d erreichbar" % value)
		var guard := run.game.enemies[0].kind
		first[guard] = true
		var restored := Checkpoint.decode(Checkpoint.encode(trip))
		check.call(restored.run.game.enemies[0].kind == guard, "Gleiche Waffe nach dem Laden")
		var weapons := [guard]
		for depth in 2:
			check.call(Pilgrim.fight(run) and Pilgrim.visit(run, Descent.DOWN)
				and Pilgrim.fight(run) and Pilgrim.visit(run, Dungeon.HUB)
				and Pilgrim.visit(run, Dungeon.EXIT), "Glockentor über Ebene %d" % (depth + 1))
		for wave in run._roster():
			weapons.append(wave[0])
		weapons.sort()
		check.call(weapons == ["skeleton_axe", "skeleton_pike", "skeleton_sword"],
			"Alle drei Skelettwaffen pro Abstieg, Seed %d" % value)
	check.call(first.size() == 3, "Die erste Skelettwaffe wechselt mit dem Seed")


func _room(run: Descent, waves: Array, check: Callable) -> void:
	var game := run.game
	var gold := run.inventory.gold
	for wave in waves:
		var kinds := game.enemies.map(func(foe): return foe.kind)
		check.call(kinds == wave, "Angekündigte Gegnerfolge auf Ebene %d" % (run.depth + 1))
		check.call(run.guarded() and not run.travel(Dungeon.HUB), "Ein Kampf sperrt die Tür")
		if game.enemies.size() == 2:
			run.attack(1)
			check.call(game.target_index == 1, "Das angeklickte zweite Ziel wird ausgewählt")
		for i in game.enemies.size():
			var foe := game.enemies[game.target_index]
			foe.fighter.hp = 1
			game.hero_pos = foe.pos
			run.skills.reset()
			check.call(run.cast().is_empty(), "Tödliche Fähigkeit trifft das gewählte Ziel")
			if i + 1 < game.enemies.size():
				check.call(run.guarded() and game.alert and run.inventory.gold == gold,
					"Teilsieg beendet den Kampf nicht")
		if run.guarded():
			check.call(run.inventory.gold == gold and not run.travel(Dungeon.HUB),
				"Keine Prämie oder offene Tür zwischen den Wellen")
			for tick in 90:
				run.advance(Pilgrim.STEP)
	check.call(not run.guarded() and run.inventory.gold == gold + 8 + 4 * run.depth,
		"Nur eine Raumprämie nach der letzten Welle")


func _second_entry(trip: Journey) -> bool:
	trip.depart()
	var run := trip.run
	return (Pilgrim.fight(run) and Pilgrim.visit(run, Dungeon.HUB) and Pilgrim.visit(run, Dungeon.EXIT)
		and Pilgrim.fight(run) and Pilgrim.visit(run, Descent.DOWN))


func _intermission(check: Callable) -> void:
	var trip := Journey.new(42)
	check.call(_second_entry(trip), "Die zweite Ebene ist erreichbar")
	var run := trip.run
	var game := run.game
	var start := game.hero_pos
	game.warden_pos = start + Vector2.UP
	game.warden.hp = 1
	run.attack()
	run.advance(game.hero.windup)
	var item := Loot.make("tonic")
	var goal := Vector2(6.5, 1)
	run.ground()[item] = goal
	run.collect(item)
	for tick in 68:
		run.advance(Pilgrim.STEP)
	check.call(game.hero.phase == Fighter.Phase.IDLE and game.hero_pos != start,
		"Die Figur erholt sich und läuft während der Atempause weiter")
	check.call(run.ground().has(item) and not game.route.is_empty() and game.route[-1] == goal,
		"Die nächste Welle erhält den Laufweg und erlaubt keine Aufnahme aus der Ferne")


func _scene(check: Callable) -> void:
	var scene := preload("res://game/duel.tscn").instantiate()
	var tree: SceneTree = Engine.get_main_loop()
	scene.store.path = "user://test-waves-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene.sound.muted = true
	check.call(_second_entry(scene.journey), "Die Szene startet vor dem Schützen")
	scene._begin()
	scene.game.hero_pos = scene.descent.plan.stairs(Dungeon.ENTRY)
	scene.game.warden_pos = scene.game.hero_pos + Vector2.RIGHT * 2.8
	scene._physics_process(Pilgrim.STEP)
	check.call(scene.threat.visible and scene.threat.position.y > scene.hero.position.y,
		"Die Warnung vor dem Pfeil bleibt auch auf der Treppe ohne Ton sichtbar")
	scene.game.warden_pos = scene.game.hero_pos + Vector2.RIGHT
	scene.game.warden.hp = 1
	scene.game.hero.hp = 10
	scene._cast()
	for tick in 62:
		scene._physics_process(Pilgrim.STEP)
	check.call(scene.warden.kind == "lancer" and scene.hero._recoil == 0.0 and scene.game.hero.hp == 100,
		"Der Gratspieß ersetzt den Schützen und die Heilung löst keine Trefferreaktion aus")
	scene._save()
	check.call(not FileAccess.file_exists(scene.store.path), "Keine Teilsiege im Spielstand")
	scene.sound.stop()
	scene.queue_free()
	await tree.process_frame

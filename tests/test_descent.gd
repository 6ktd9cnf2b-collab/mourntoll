extends RefCounted

const Descent = preload("res://game/descent.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Fighter = preload("res://game/fighter.gd")
const Pilgrim = preload("res://tests/pilgrim.gd")
const Loot = preload("res://game/loot.gd")
const Journey = preload("res://game/journey.gd")
const Checkpoint = preload("res://game/checkpoint.gd")


func run(check: Callable) -> void:
	_full_bag(check)
	var trip := Journey.new(1873)
	trip.depart()
	var run := trip.run
	check.call(not run.travel(Dungeon.HUB), "Die Horde bewacht den Weg zur Wegscheide")
	check.call(Pilgrim.fight(run), "Die Horde lässt sich mit der Startwaffe besiegen")
	check.call(run.ground().size() == 1, "Genau ein Fund nach dem Sieg über die Horde")
	var blade: Loot = run.ground().keys()[0]
	var base := run.game.hero.damage
	run.collect(blade)
	run.move_to(Dungeon.START)
	_wait(run)
	check.call(run.ground().has(blade) and run.inventory.bag.is_empty(),
		"Ein Bodenklick bricht die Aufnahme ab")
	run.collect(blade)
	_wait(run)
	check.call(run.inventory.bag.has(blade) and run.ground().is_empty(), "Aufnahme bei Ankunft")
	run.inventory.equip(blade)
	run.apply_gear()
	check.call(run.game.hero.damage == base + blade.damage, "Die Klinge erhöht den echten Schaden")
	_visit(run, Dungeon.HUB, check)
	_visit(run, Dungeon.CACHE, check)
	check.call(run.ground().size() == 1, "Die Seitenkammer hält einen Fund bereit")
	var mail: Loot = run.ground().keys()[0]
	run.collect(mail)
	_wait(run)
	check.call(run.inventory.equip(mail), "Die Rüstung lässt sich erreichen und anlegen")
	run.apply_gear()
	check.call(run.game.hero.max_hp == 124 and run.game.hero.hp <= 100,
		"Das Ringhemd bei Seed 1873 erhöht zunächst nur das Maximum")
	_visit(run, Dungeon.HUB, check)
	_visit(run, Dungeon.ENTRY, check)
	check.call(run.ground().is_empty() and not run.guarded(), "Kein neuer Wurf bei Rückkehr")
	_visit(run, Dungeon.HUB, check)
	_visit(run, Dungeon.EXIT, check)
	check.call(run.game.hero.damage == base + blade.damage, "Bonus bleibt beim Raumwechsel einfach")
	check.call(run.game.hero.hp == 124, "Zu Beginn des zweiten Kampfs ist das Leben aufgefüllt")
	check.call(_fight(run) == 5, "Der Zweihänder verkürzt den zweiten Kampf auf fünf Treffer")
	check.call(Pilgrim.fight(run) and run.ground().size() == 1
		and run.ground().keys()[0].id == "book_fireball",
		"Seed 1873 lässt neben dem Zauberbuch den gewöhnlichen Wurf leer")
	_visit(run, Dungeon.HUB, check)
	_visit(run, Dungeon.ENTRY, check)
	_visit(run, Descent.HOME, check)
	check.call(run.returned and run.inventory.equipped.has(Loot.WEAPON), "Rückkehr mit Waffe")
	trip.return_home()
	trip = Checkpoint.decode(Checkpoint.encode(trip))
	check.call(trip.run == null and trip.returned and trip.seed_value == 1874
		and trip.skills.xp == 200 and trip.inventory.gold == 46, "Dorf nach zwei Siegen gespeichert")
	trip.depart()
	var next := trip.run
	var safe := Checkpoint.encode(trip)
	check.call(next.plan.cells != run.plan.cells and next.game.hero.damage == base + blade.damage,
		"Andere Ebene mit derselben Ausrüstung")
	var carried: Loot = next.inventory.equipped[Loot.WEAPON]
	next.inventory.drop(carried)
	next.apply_gear()
	next.drop(carried)
	# Ohne Gegenwehr kann die Horde auch den zusätzlichen Schutz überwinden.
	next.move_to(Vector2(1, 0))
	for i in 900:
		next.advance(1.0 / 60)
	check.call(next.game.hero.hp == 0, "Ein weiterer Abstieg kann mit einer Niederlage enden")
	var again := Checkpoint.decode(safe).run
	check.call(again.game.hero.hp == again.game.hero.max_hp and again.guarded()
		and again.ground().is_empty() and again.game.hero.damage == base + blade.damage
		and again.game.hero.max_hp == 124 and again.inventory.equipped.size() == 2,
		"Neustart setzt den Abstieg zurück und bewahrt nur mitgebrachte Ausrüstung")


func _full_bag(check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.depart()
	var safe := Checkpoint.encode(trip)
	var run := trip.run
	Pilgrim.fight(run)
	var blade: Loot = run.ground().keys()[0]
	for i in 12:
		run.inventory.pickup(Loot.make("bronze"))
	run.collect(blade)
	_wait(run)
	check.call(run.ground().has(blade) and run.inventory.bag.size() == 12,
		"Volles Inventar lässt den Fund am Boden")
	var retry := Checkpoint.decode(safe).run
	check.call(retry.inventory.bag.is_empty() and retry.ground().is_empty(),
		"Neustart entfernt ungesicherte Funde und den alten Raumzustand")
	Pilgrim.fight(retry)
	var replay: Loot = retry.ground().keys()[0]
	check.call(blade != replay and blade.id == replay.id and blade.damage == replay.damage,
		"Neuladen reproduziert den Fund als eigene Instanz")


func _fight(run: Descent) -> int:
	var game := run.game
	var hits := 0
	run.attack()
	for i in 1800:
		if game.finished():
			break
		if game.attacking and game.warden.phase == Fighter.Phase.WINDUP and game.warden.progress() > 0.44:
			var retreat := game.warden_pos.direction_to(game.hero_pos) * 2.5
			if not run.move_to(game.hero_pos + retreat):
				run.move_to(game.hero_pos + retreat.orthogonal())
		elif not game.attacking and game.warden.phase == Fighter.Phase.RECOVERY:
			run.attack()
		var before := game.warden.hp
		run.advance(1.0 / 60)
		if game.warden.hp < before:
			hits += 1
	return hits if game.warden.hp == 0 else -1


func _wait(run: Descent) -> void:
	for i in 420:
		run.advance(1.0 / 60)


func _visit(run: Descent, destination: int, check: Callable) -> void:
	run.travel(destination)
	_wait(run)
	check.call(run.returned if destination == Descent.HOME else run.current == destination,
		"Reise zum Ziel %d" % destination)

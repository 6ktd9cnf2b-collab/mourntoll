extends RefCounted

const Enemy = preload("res://game/enemy.gd")
const Fighter = preload("res://game/fighter.gd")
const Room = preload("res://game/room.gd")
const Journey = preload("res://game/journey.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Pilgrim = preload("res://tests/pilgrim.gd")


func run(check: Callable) -> void:
	for region in ["fen", "frost"]:
		var id := "stag" if region == "fen" else "owl"
		var trip := Journey.new(1873)
		trip.explore(region)
		trip.run.restore(Dungeon.EXIT, [Dungeon.ENTRY, Dungeon.HUB], true, 100)
		check.call(trip.run.game.enemies.size() == 1 and trip.run.game.enemies[0].kind == id,
			"Eigener Hüter am Ende von " + region)
		if id not in Enemy.STATS:
			continue
		if id == "stag":
			_stag(check)
		else:
			_owl(check)
		check.call(Pilgrim.fight(trip.run) and trip.run.ground().size() == 1,
			"Sieg ohne Segen und seltene Beute in " + region)


func _stag(check: Callable) -> void:
	var room := Room.new(1)
	var hero := Fighter.new(Fighter.HERO)
	var foe := Enemy.new("stag", Vector2(0, 1))
	var target := Vector2(-4, 1)
	foe.begin_attack(target, target, room)
	check.call(foe.line and foe.contains(target) and not foe.contains(target + Vector2.UP),
		"Die Bahn des Geweihs lässt seitlich Platz zum Ausweichen")
	var sidestep := target + Vector2.UP
	foe.advance_attack(foe.fighter.windup, hero, sidestep, room)
	for i in 36:
		foe.pos = foe.recovery_step(sidestep, Pilgrim.STEP)
		foe.advance_attack(Pilgrim.STEP, hero, sidestep, room)
	check.call(foe.pos.x < -2.0 and is_equal_approx(foe.pos.y, 1.0) and hero.hp == hero.max_hp,
		"Der Hirsch stürmt auf der angekündigten Bahn, ohne nachzulenken")
	foe.advance_attack(foe.fighter.recovery, hero, sidestep, room)
	foe.begin_attack(sidestep, sidestep, room)
	check.call(not foe.line and foe.center == foe.pos and foe.contains(sidestep),
		"Auf den Ansturm folgt ein Hufschlag im Nahbereich")
	var stopped := Enemy.new("stag", Vector2(0, 1))
	stopped.begin_attack(target, target, room)
	stopped.fighter.interrupt()
	check.call(stopped.recovery_step(target, 0.2) == stopped.pos, "Unterbrechen stoppt den Ansturm")


func _owl(check: Callable) -> void:
	var room := Room.new(1)
	var hero := Fighter.new(Fighter.HERO)
	var foe := Enemy.new("owl", Vector2(0, 1))
	var target := Vector2(-3, 1)
	foe.begin_attack(target, target, room)
	check.call(foe.center == target and foe.inner == 0 and not foe.contains(foe.pos),
		"Erster Flügelschlag friert den markierten Standort ein")
	foe.advance_attack(foe.fighter.windup + foe.fighter.recovery, hero, foe.pos, room)
	foe.begin_attack(target, target, room)
	check.call(foe.center == foe.pos and foe.contains(target) and not foe.contains(foe.pos + Vector2.RIGHT),
		"Beim zweiten Flügelschlag schützt die Ringmitte")
	foe.advance_attack(foe.fighter.windup + foe.fighter.recovery, hero, foe.pos, room)
	foe.begin_attack(target, target, room)
	check.call(hero.hp == hero.max_hp and foe.inner == 0 and foe.contains(target),
		"Wechsel zum Zielkreis ohne versteckte Treffer")

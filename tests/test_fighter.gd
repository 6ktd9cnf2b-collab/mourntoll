extends RefCounted

const Fighter = preload("res://game/fighter.gd")
const Loot = preload("res://game/loot.gd")
const Inventory = preload("res://game/inventory.gd")


func run(check: Callable) -> void:
	_test_hit_and_recovery(check)
	_test_miss_and_cancel(check)
	_test_death(check)
	_test_time_steps(check)
	_test_weapon_contact(check)


func _test_weapon_contact(check: Callable) -> void:
	for id in ["dirk", "pike", "maul"]:
		var hero := Fighter.new(Fighter.HERO)
		var target := Fighter.new(Fighter.WARDEN)
		var pack := Inventory.new()
		var item := Loot.make(id)
		pack.pickup(item)
		pack.equip(item)
		pack.apply_to(hero)
		for clear in [false, true]:
			hero.begin_attack()
			hero.advance(hero.windup, target, hero.reach + (0.001 if clear else 0.0), clear)
			check.call(target.hp == 100, "Keine Treffer durch Deckung oder außerhalb der Reichweite für " + id)
			hero.advance(hero.recovery, target, 0.0, true)
		hero.begin_attack()
		hero.advance(hero.windup, target, hero.reach, true)
		check.call(target.hp == 100 - hero.damage and hero.phase == Fighter.Phase.RECOVERY,
			"Treffer am Ende des Ausholens an der Reichweitengrenze für " + id)


func _test_hit_and_recovery(check: Callable) -> void:
	var hero := Fighter.new(Fighter.HERO)
	var target := Fighter.new(Fighter.WARDEN)
	check.call(hero.begin_attack(), "Ein bereiter Kämpfer darf angreifen")
	hero.advance(hero.windup / 2, target, hero.reach, true)
	check.call(not hero.begin_attack(), "Weitere Klicks starten keinen zweiten Schlag")
	check.call(is_equal_approx(hero.progress(), 0.5), "Das Ausholen läuft ungestört weiter")
	check.call(target.hp == target.max_hp, "Vor dem Trefferzeitpunkt entsteht kein Schaden")
	hero.advance(hero.windup / 2, target, hero.reach, true)
	var expected := target.max_hp - hero.damage
	check.call(target.hp == expected, "Genau an der Reichweitengrenze trifft der Schlag")
	hero.cancel_attack()
	check.call(not hero.begin_attack(), "Ein Abbruch überspringt die Erholung nicht")
	hero.advance(hero.recovery, target, hero.reach, true)
	check.call(target.hp == expected, "Ein Angriff trifft genau einmal")
	check.call(hero.begin_attack(), "Direkt nach der Erholung ist der nächste Schlag möglich")


func _test_miss_and_cancel(check: Callable) -> void:
	var hero := Fighter.new(Fighter.HERO)
	var target := Fighter.new(Fighter.WARDEN)
	hero.begin_attack()
	hero.advance(hero.windup / 2, target, 1.0, true)
	hero.advance(hero.windup / 2, target, hero.reach + 0.001, true)
	check.call(target.hp == target.max_hp, "Ausweichen während des Ausholens verhindert den Treffer")
	hero.advance(hero.recovery, target, 1.0, true)
	hero.begin_attack()
	hero.advance(hero.windup + hero.recovery, target, 1.0, false)
	check.call(target.hp == target.max_hp, "Eine Wand hält den Schlag auf")
	hero.begin_attack()
	hero.cancel_attack()
	check.call(hero.phase == Fighter.Phase.IDLE, "Ein abgebrochener Schlag endet sofort")
	hero.advance(hero.windup, target, 1.0, true)
	check.call(target.hp == target.max_hp, "Ein abgebrochener Schlag trifft nicht nachträglich")


func _test_death(check: Callable) -> void:
	var warden := Fighter.new(Fighter.WARDEN)
	var hero := Fighter.new(Fighter.HERO)
	var deaths := []
	hero.died.connect(func(): deaths.append(true))
	hero.begin_attack()
	var strikes := ceili(float(hero.max_hp) / warden.damage)
	for i in strikes + 1:
		warden.begin_attack()
		warden.advance(warden.windup + warden.recovery, hero, 1.0, true)
	check.call(hero.hp == 0, "Überzähliger Schaden und weitere Treffer lassen das Leben bei null")
	check.call(deaths.size() == 1, "Der Tod wird genau einmal gemeldet")
	hero.advance(hero.windup, warden, 1.0, true)
	check.call(warden.hp == warden.max_hp, "Der Tod unterbricht einen begonnenen Schlag")
	check.call(not hero.begin_attack(), "Besiegte Kämpfer können nicht mehr angreifen")


func _test_time_steps(check: Callable) -> void:
	for steps in [1, 7, 120]:
		var hero := Fighter.new(Fighter.HERO)
		var target := Fighter.new(Fighter.WARDEN)
		hero.begin_attack()
		var delta: float = (hero.windup + hero.recovery / 2) / steps
		for i in steps:
			hero.advance(delta, target, 1.0, true)
		check.call(target.hp == target.max_hp - hero.damage, "Ein Treffer bei %d Teilschritten" % steps)
		check.call(hero.phase == Fighter.Phase.RECOVERY and is_equal_approx(hero.progress(), 0.5),
			"Restzeit zählt bei %d Teilschritten zur Erholung" % steps)

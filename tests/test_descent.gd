extends RefCounted

const Descent = preload("res://game/descent.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Loot = preload("res://game/loot.gd")


func run(check: Callable) -> void:
	_full_bag(check)
	var run := Descent.new(1873)
	check.call(not run.travel(Dungeon.HUB), "Der Hüter bewacht den Weg zur Wegscheide")
	_win(run)
	check.call(run.ground().size() == 1, "Genau ein Fund nach einem besiegten Hüter")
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
	_visit(run, Dungeon.HUB, check)
	_visit(run, Dungeon.ENTRY, check)
	check.call(run.ground().is_empty() and not run.guarded(), "Kein neuer Wurf bei Rückkehr")
	_visit(run, Dungeon.HUB, check)
	_visit(run, Dungeon.EXIT, check)
	check.call(run.game.hero.damage == base + blade.damage, "Bonus bleibt beim Raumwechsel einfach")
	_win(run)
	check.call(run.ground().is_empty(), "Seed 1873 lässt den letzten Wurf leer")
	_visit(run, Descent.HOME, check)
	check.call(run.returned and run.inventory.equipped.has(Loot.WEAPON), "Rückkehr mit Waffe")
	var next := run.next_descent()
	check.call(next.plan.cells != run.plan.cells and next.game.hero.damage == base + blade.damage,
		"Andere Ebene mit derselben Ausrüstung")
	next.move_to(Vector2(1, 0))
	_wait(next)
	check.call(next.game.hero.hp == 0, "Ein weiterer Abstieg kann mit einer Niederlage enden")
	var again := next.retry()
	check.call(again.game.hero.hp == again.game.hero.max_hp and again.guarded()
		and again.ground().is_empty() and again.game.hero.damage == base + blade.damage,
		"Neustart setzt den Abstieg zurück und bewahrt nur mitgebrachte Ausrüstung")


func _full_bag(check: Callable) -> void:
	var run := Descent.new(1873)
	_win(run)
	var blade: Loot = run.ground().keys()[0]
	for i in 12:
		run.inventory.pickup(Loot.make("bronze"))
	run.collect(blade)
	_wait(run)
	check.call(run.ground().has(blade) and run.inventory.bag.size() == 12,
		"Volles Inventar lässt den Fund am Boden")
	var retry := run.retry()
	check.call(retry.inventory.bag.is_empty() and retry.ground().is_empty(),
		"Neustart entfernt ungesicherte Funde und den alten Raumzustand")
	_win(retry)
	var replay: Loot = retry.ground().keys()[0]
	check.call(blade != replay and blade.id == replay.id and blade.damage == replay.damage,
		"Neuladen reproduziert den Fund als eigene Instanz")


func _win(run: Descent) -> void:
	run.game.hero.damage = run.game.warden.max_hp
	run.attack()
	_wait(run)
	run.apply_gear()


func _wait(run: Descent) -> void:
	for i in 420:
		run.advance(1.0 / 60)


func _visit(run: Descent, destination: int, check: Callable) -> void:
	run.travel(destination)
	_wait(run)
	check.call(run.returned if destination == Descent.HOME else run.current == destination,
		"Reise zum Ziel %d" % destination)

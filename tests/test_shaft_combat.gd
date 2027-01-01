extends RefCounted

const Combat = preload("res://game/shaft_combat.gd")
const Battle = preload("res://art/shaft_battle.gd")
const Figure = preload("res://art/figure.gd")
const Encounter = preload("res://game/encounter.gd")
const Room = Encounter.Room


func run(check: Callable) -> void:
	_rope(check)
	_hook(check)
	_cover(check)
	_play(check, 1)
	_scales(check)
	_play(check, 2)
	_cast(check)
	_play(check, 3)


func _room() -> Encounter:
	var hall := Room.Hall.new(Vector2(56, 54), Vector2.INF, 1, false, 0, "shaft")
	var game := Encounter.new(Room.new(1, [], 0, hall))
	game.hero_pos = Vector2(0, 3)
	return game


func _start(level: int, boss := true) -> Combat:
	var game := _room()
	var kind := Combat.boss_kind(level) if boss else Combat.elite_kind(level)
	game.setup([kind], Vector2.ZERO, [Vector2.ZERO])
	var combat := Combat.new(level * 4, game)
	combat.setup([0 if boss else level], boss)
	return combat


func _rope(check: Callable) -> void:
	for evade in [true, false]:
		var combat := _start(1, false)
		var game := combat.game
		game.hero_pos = Vector2(0, 2)
		game.advance(game.warden.windup)
		var before := game.hero.hp
		var view := Battle.new()
		var figure := Figure.new(true, game.enemies[0].kind, true)
		view.display(combat, [figure])
		check.call(figure.has_meta(&"shaft_dressed") and view.visible, "Tau der Pfahlwache")
		figure.free()
		view.free()
		check.call(combat.reprisals.size() == 1 and game.extra_attack, "Pfahlwache zieht ihre Spitze zurück")
		check.call(combat.reprisals[0].end == Vector2.ZERO, "Rückweg endet am Einstich")
		if evade:
			game.hero_pos.x = 1.2
		combat.advance(1.5)
		check.call((game.hero.hp == before) == evade and not game.extra_attack,
			"Nur auf der gekerbten Bahn trifft der Haken ein zweites Mal")


func _hook(check: Callable) -> void:
	var combat := _start(1)
	var game := combat.game
	var duel := combat.trial
	var view := Battle.new()
	check.call(game.warden.take_damage(999) == 0, "Schild schützt auch gegen Flächenschaden")
	combat.advance(0.1)
	view.display(combat, [])
	combat.advance(3.0)
	check.call(game.warden.take_damage(999) == 0 and duel.anchors.size() == 3,
		"Ein Fehlgriff kostet Zeit und keinen Pfosten")
	combat.advance(1.0)
	game.hero_pos = duel.goal
	combat.advance(3.0)
	check.call(game.warden.take_damage(999) == game.warden.max_hp / 2, "Schild fällt bis zur zweiten Phase")
	combat.advance(0.1)
	check.call(duel.order.size() == 2, "Zwei getrennte Kerben ab halber Lebenskraft")
	view.display(combat, [])
	for i in 2:
		game.hero_pos = duel.goal
		combat.advance(3.0)
		check.call((game.warden.take_damage(999) > 0) == (i == 1), "Beide Haken sind nötig")
	view.display(null, [])
	view.free()


func _cover(check: Callable) -> void:
	var game := _room()
	game.setup(["skeleton_axe"], Vector2.ZERO, [Vector2(-2, 0)])
	var combat := Combat.new(2, game)
	combat.side_used = true
	combat.setup([0], false)
	game.hero_pos = Vector2(-2, 3)
	game.advance(2.0)
	check.call(game.hero.hp == game.hero.max_hp, "Gedrehter Zuber fängt Hornpfeil ab")


func _play(check: Callable, level: int) -> void:
	# Normale Laufgeschwindigkeit der Eisenwacht, Startklinge und keine Zauber.
	var combat := _start(level)
	var game := combat.game
	game.hero.pace = 0.9
	var view := Battle.new()
	var last := Vector2.INF
	for step in 1800:
		if game.finished():
			break
		var goal := combat.trial.goal
		if goal.is_finite() and goal != last:
			check.call(game.move_to(goal), "Bodenzeichen für Level %d erreichbar" % level)
		elif not goal.is_finite() and not game.attacking:
			game.attack()
		if goal != last:
			view.display(combat, [])
		last = goal
		game.advance(0.05)
		combat.advance(0.05)
	check.call(game.warden.hp == 0 and game.hero.hp > 0, "Endkampf %d mit Laufwegen und Grundwaffe" % level)
	view.free()


func _scales(check: Callable) -> void:
	var combat := _start(2)
	var duel := combat.trial
	var view := Battle.new()
	combat.advance(0.1)
	var game := combat.game
	game.hero_pos = duel.center + Vector2.UP * 5.2
	combat.advance(3.0)
	check.call(game.hero.hp == game.hero.max_hp and game.warden.take_damage(100) == 0,
		"Außen bleibt ein sicherer Weg um den Zehntner")
	combat.advance(1.0)
	game.hero_pos = duel.goal
	combat.advance(3.0)
	check.call(game.warden.take_damage(60) == 60, "Die leere Schale hält den Stempel fest")
	combat.advance(0.1)
	check.call(duel.feint and duel.order[0] != duel.order[1] and duel.lanes.size() == 2,
		"Der zweite Abdruck bleibt trotz Finte markiert")
	view.display(combat, [])
	view.free()
	var guard := _start(2, false)
	guard.game.advance(1.1)
	check.call(guard.reprisals.size() == 1 and absf(guard.reprisals[0].start.y - 3.0) < 0.1,
		"Zweite Staubbahn verläuft quer zum Schaufelschlag")


func _cast(check: Callable) -> void:
	var combat := _start(3)
	var game := combat.game
	var duel := combat.trial
	combat.advance(0.1)
	check.call(duel.order == [0, 1], "Former schlägt zuerst links ein")
	for i in 2:
		game.hero_pos = duel.goal
		combat.advance(3.0)
	check.call(game.warden.take_damage(60) == 60, "Auch ohne Hahn bleibt Zeit zum Gegenschlag")
	combat.advance(0.1)
	check.call(duel.order == [1, 0], "Ziffern des zweiten Gusses sind umgekehrt")
	game.hero_pos = duel.tap
	combat.advance(3.0)
	check.call(game.hero.hp == game.hero.max_hp and game.warden.take_damage(60) == 60,
		"Wasserhahn wäscht den ersten Abdruck fort und gibt den Zapfen sofort frei")
	var guard := _start(3, false)
	guard.game.hero_pos = Vector2(0, 0.8)
	guard.game.advance(1.1)
	var view2 := Battle.new()
	view2.display(guard, [])
	view2.free()
	var lane := guard.reprisals[0]
	check.call(lane.start == guard.game.enemies[0].center and lane.end == guard.game.enemies[0].end,
		"Abdruck des Formknechts bleibt am selben Ort")

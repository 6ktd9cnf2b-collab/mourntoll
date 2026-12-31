extends RefCounted

const Descent = preload("res://game/descent.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Encounter = preload("res://game/encounter.gd")
const Fighter = preload("res://game/fighter.gd")
const Journey = preload("res://game/journey.gd")
const Pilgrim = preload("res://tests/pilgrim.gd")
const Room = preload("res://game/room.gd")


func run(check: Callable) -> void:
	_warnings(check)
	var trip := Journey.new(13)
	if not _chamber(trip):
		check.call(false, "Die Glockenkammer ist mit Startwerten erreichbar")
		return
	var trial := trip.run
	var gold := trip.inventory.gold
	check.call(trial.guarded() and trial.game.enemies[0].kind == "boss"
		and not trial.travel(Dungeon.EXIT) and not trial.travel(Descent.HOME),
		"Der Erzgießer bewacht beide Wege aus der Kammer")
	var retry := await _defeat_and_restart(trip, check)
	check.call(trial.game.hero.hp == 0 and not trip.completed and trip.inventory.gold == gold,
		"Ohne Ausweichen endet der Versuch ohne Prämie")
	if not retry or not retry.run:
		check.call(false, "Der sichere Stand vor dem Boss lässt sich laden")
		return
	_retry(retry, check)


func _defeat_and_restart(trip: Journey, check: Callable) -> Journey:
	var scene := preload("res://game/duel.tscn").instantiate()
	var tree: SceneTree = Engine.get_main_loop()
	scene.store.path = "user://test-boss-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene._resume = trip
	scene._continue()
	var rings := []
	scene.sound.bell.connect(func(): rings.append(true))
	var sound: AudioStreamPlayer3D = scene.sound.get_node("bell")
	var crypt := scene.get_node("Crypt")
	var bell: Node3D = crypt.find_child("Bell", true, false)
	scene.sound._process(20)
	check.call(rings.is_empty() and not scene.threat.visible, "In der Kammer läutet die Glocke nur beim Angriff")
	trip.run.attack()
	for muted in [false, true]:
		scene.sound.muted = muted
		rings.clear()
		for tick in 240:
			scene._physics_process(Pilgrim.STEP)
			if scene._warning:
				break
		for tick in 12:
			scene._physics_process(Pilgrim.STEP)
			crypt._process(Pilgrim.STEP)
		check.call(scene._warning == scene.game.enemies[0] and rings.size() == 1 and sound.playing != muted
			and not is_zero_approx(bell.rotation.z) and trip.run.game.warden.phase == Fighter.Phase.WINDUP,
			"Die Glocke schwingt bei jedem Ausholen genau einmal, stumm = %s" % muted)
		check.call(scene.threat.visible != scene.game.enemies[0].line,
			"Die Bodenwarnung zeigt den Kreis und lässt die gerade Schlagbahn frei")
		for tick in 90:
			scene._physics_process(Pilgrim.STEP)
			if not scene._warning:
				break
		check.call(not scene._warning and not scene.threat.visible and rings.size() == 1,
			"Die Warnung endet mit dem Treffer ohne zweites Läuten")
		crypt._process(4.0)
	scene.sound.muted = false
	for tick in 600:
		scene._physics_process(Pilgrim.STEP)
		if trip.run.finished():
			break
	scene._restart()
	var retry: Journey = scene.journey
	check.call(not scene.threat.visible and scene.warden.visible and not sound.playing,
		"Der Neustart entfernt Warnfläche und Glockenton")
	scene.sound.stop()
	scene.queue_free()
	await tree.process_frame
	return retry


func _warnings(check: Callable) -> void:
	var game := Encounter.new(Room.new(1))
	game.hero_pos = Vector2(-7, 1)
	game.setup(["boss"], Vector2(0, 1))
	game.hero_pos = Vector2(-1.5, 1)
	var boss := game.enemies[0]
	game.advance(Pilgrim.STEP)
	check.call(game.warden.phase == Fighter.Phase.WINDUP and not boss.line
		and boss.contains(game.hero_pos) and not boss.contains(Vector2(-3.2, 1)),
		"Der erste Hammerschlag kündigt einen begrenzten Kreis an")
	game.move_to(Vector2(-3.2, 1))
	game.advance(game.warden.windup)
	check.call(game.hero.hp == game.hero.max_hp and game.warden.phase == Fighter.Phase.RECOVERY,
		"Ein Schritt zurück vermeidet den Schlag")
	game.attack()
	for tick in 45:
		game.advance(Pilgrim.STEP)
	check.call(game.warden.hp < game.warden.max_hp and game.warden.phase == Fighter.Phase.RECOVERY,
		"Die Erholung lässt Zeit zum Heranlaufen und Kontern")
	game.move_to(game.hero_pos)
	game.advance(game.warden.recovery)
	game.advance(Pilgrim.STEP)
	var tip := boss.end
	check.call(boss.line and boss.contains(game.hero_pos) and boss.contains(Vector2(-3.2, 1)),
		"Der nächste Schlag erreicht den vorherigen Rückzugsort")
	game.move_to(Vector2(-1.5, 2.7))
	game.advance(game.warden.windup)
	check.call(boss.end == tip and not boss.contains(game.hero_pos) and game.hero.hp == game.hero.max_hp,
		"Die Schlagbahn bleibt fest und lässt sich seitlich verlassen")
	game.advance(game.warden.recovery)
	game.advance(game.warden.windup - Pilgrim.STEP)
	check.call(not boss.line and boss.contains(game.hero_pos) and game.hero.hp == game.hero.max_hp,
		"Beim dritten Schlag warnt wieder der Kreis bis kurz vor dem Treffer")
	game.advance(Pilgrim.STEP)
	check.call(game.hero.hp == game.hero.max_hp - game.warden.damage,
		"Der Hammer trifft erst am Ende der Warnung")


func _chamber(trip: Journey) -> bool:
	trip.depart()
	var trial := trip.run
	for depth in Descent.DEPTHS:
		if not Pilgrim.fight(trial) or not Pilgrim.visit(trial, Dungeon.HUB):
			return false
		if not Pilgrim.visit(trial, Dungeon.EXIT) or not Pilgrim.fight(trial):
			return false
		if depth + 1 < Descent.DEPTHS and not Pilgrim.visit(trial, Descent.DOWN):
			return false
	return Pilgrim.visit(trial, Dungeon.CHAMBER) and trial.current == Dungeon.CHAMBER


func _retry(trip: Journey, check: Callable) -> void:
	var trial := trip.run
	var game := trial.game
	var gold := trip.inventory.gold
	trial.advance(2.0)
	check.call(trial.current == Dungeon.CHAMBER and trial.guarded() and not game.alert
		and game.hero.hp == Fighter.HERO.max_hp and game.warden.hp == game.warden.max_hp
		and game.warden.phase == Fighter.Phase.IDLE and not game.attacking,
		"Der neue Versuch beginnt mit vollem Leben und ohne laufende Angriffe")
	var prizes := []
	trial.victory.connect(func(coins: int, _xp: int, _text: String): prizes.append(coins))
	check.call(Pilgrim.fight(trial) and trial.completed and trip.completed and prizes == [32]
		and trip.inventory.gold == gold + 32, "Ausweichen und Angriff genügen für die 32 Münzen")
	check.call(Pilgrim.visit(trial, Dungeon.EXIT) and Pilgrim.visit(trial, Dungeon.CHAMBER)
		and not trial.guarded() and prizes == [32] and trip.inventory.gold == gold + 32,
		"Bei der Rückkehr vom Tor gibt es weder einen neuen Boss noch eine zweite Prämie")
	check.call(Pilgrim.visit(trial, Descent.HOME), "Nach dem Sieg führt die Treppe ins Dorf")
	trip.return_home()
	check.call(trip.run == null and trip.completed, "Der Abschluss bleibt im Dorf erhalten")
	var saved := trip.inventory.gold
	check.call(_chamber(trip) and not trip.run.guarded() and trip.run.completed
		and trip.inventory.gold == saved + 2 * (8 + 12 + 16),
		"Ein späterer Abstieg vergibt nur die normalen Raumprämien")

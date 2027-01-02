extends RefCounted

const Descent = preload("res://game/descent.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Encounter = preload("res://game/encounter.gd")
const Fighter = preload("res://game/fighter.gd")
const Journey = preload("res://game/journey.gd")
const Lore = preload("res://art/lore.gd")
const Pilgrim = preload("res://tests/pilgrim.gd")
const Room = preload("res://game/room.gd")


func run(check: Callable) -> void:
	_warnings(check)
	_toll(check)
	_boundary(check)
	for value in [1873, 2828]:
		var direct := Journey.new(value)
		check.call(_chamber(direct) and Pilgrim.fight(direct.run) and direct.inscriptions.is_empty()
			and Pilgrim.visit(direct.run, Descent.HOME), "Hauptweg ohne Spuren · %d" % value)
		direct.return_home()
		check.call(direct.completed and direct.keepsakes.is_empty() and Lore.well(direct).size() == 4,
			"Die Namen und alle drei Berichte stehen ohne Umweg am Brunnen · %d" % value)
	for value in [1873, 1874]:
		var detour := Journey.new(value)
		var relic := Dungeon.TombStory.NICHE if value == 1873 else Dungeon.TombStory.RILL
		check.call(_chamber(detour, true, true) and Pilgrim.fight(detour.run)
			and Pilgrim.visit(detour.run, Descent.HOME), "Alle Platten und die Grabkammer · %d" % value)
		detour.return_home()
		check.call(detour.completed and detour.keepsakes == [relic] and Lore.well(detour).size() == 8,
			"Am Brunnen bleiben beide Arten der Erinnerung erhalten · %d" % value)
	var trip := Journey.new(13)
	if not _chamber(trip, true):
		check.call(false, "Die Glockenkammer ist mit Startwerten erreichbar")
		return
	var trial := trip.run
	check.call(trip.inscriptions == Descent.INSCRIPTIONS, "Alle vier Spuren lassen sich vor der Kammer lesen")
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


func _boundary(check: Callable) -> void:
	for late: bool in [true, false]:
		var run := Descent.new(13)
		run.depth = 2
		run.restore(Dungeon.CHAMBER, [], true, 100)
		var game := run.game
		var toll := game.toll
		game.warden.take_damage(106)
		run.advance(toll.WARNING - 0.1)
		var edge := toll.source + Vector2.RIGHT * toll.RADIUS
		game.hero_pos = edge - Vector2.RIGHT * (0.65 if late else 0.4)
		check.call(game.hero.hp == 100 and run.move_to(edge + Vector2.RIGHT), "Die Warnzeit bleibt schadensfrei")
		run.advance(0.25)
		check.call(not toll.exposed(game.hero_pos) and game.hero.hp == (100 - toll.DAMAGE if late else 100),
			"Die Position beim Ablaufen der Warnung zählt auch bei einem großen Zeitschritt")


func _toll(check: Callable) -> void:
	var trial := Descent.new(13)
	trial.depth = 2
	trial.restore(Dungeon.CHAMBER, [], true, 100)
	var game := trial.game
	var toll := game.toll
	check.call(toll != null, "Die neue Kammer trägt die gesprungene Glocke")
	if not toll:
		return
	var strikes := []
	toll.strike.connect(func(): strikes.append(true))
	game.warden.take_damage(105)
	check.call(strikes.is_empty() and not toll.second, "Bei halbem Leben schweigt die Bruchstelle noch")
	game.warden.begin_attack()
	game.warden.take_damage(1)
	check.call(strikes.size() == 1 and toll.beat == 1 and game.warden.phase == Fighter.Phase.IDLE,
		"Die erste Welle ersetzt einen begonnenen Hammerschlag")
	game.warden.take_damage(1)
	trial.advance(toll.DOUBLE_DELAY)
	check.call(toll.second and toll.beat == 2 and strikes.size() == 2,
		"Auch mehrere Treffer lösen genau einen Doppelschlag aus")
	var edge: Vector2 = toll.source + Vector2.RIGHT * toll.RADIUS
	check.call(toll.exposed(edge - Vector2.RIGHT * 0.01) and not toll.exposed(edge),
		"Am äußeren Rand trifft der Nachhall nicht mehr")
	for mould in game.room.pillars:
		var center := mould.get_center()
		var shadow := center + toll.source.direction_to(center) * 1.56
		check.call(game.room.walkable(shadow) and toll.source.distance_to(shadow) < toll.RADIUS and not toll.exposed(shadow)
			and toll.exposed(center.move_toward(toll.source, 1.4)),
			"Beide Gussformen werfen einen begehbaren, sicheren Schatten")
		game.hero_pos = shadow
	trial.advance(toll.remaining)
	check.call(game.hero.hp == 100 and toll.recovery == toll.OPENING, "Deckung schützt bis zum Konterfenster")
	trial.attack()
	for tick in 120:
		trial.advance(Pilgrim.STEP)
	check.call(game.warden.hp < 103 and game.warden.phase != Fighter.Phase.WINDUP and strikes.size() == 2,
		"Aus der Deckung ist ein sicherer Gegenangriff möglich")
	trial.move_to(game.hero_pos)
	for tick in 360:
		trial.advance(Pilgrim.STEP)
		if toll.remaining > 0.0:
			break
	check.call(strikes.size() == 3 and toll.beat == 0 and toll.remaining > 0.0,
		"Nach zwei weiteren Hammerschlägen folgt ein einfacher Schlag der Glocke")
	var hp := game.hero.hp
	game.warden.take_damage(game.warden.hp)
	trial.advance(toll.WARNING)
	check.call(not toll.busy() and game.hero.hp == hp and strikes.size() == 3,
		"Ein besiegter Erzgießer hinterlässt keine schädliche Welle")
	var old := Descent.new(13, trial.inventory, trial.skills, 9)
	old.depth = 2
	old.restore(Dungeon.CHAMBER, [], true, 100)
	old.game.warden.take_damage(106)
	check.call(not old.game.toll and old.game.room.hall.belfry == Rect2(-9.85, 0.75, 2.4, 4.5),
		"Laufende Abstiege behalten den alten Glockenstuhl und die alten Angriffe")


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
	var toll := trip.run.game.toll
	trip.run.game.warden.take_damage(trip.run.game.warden.hp - 104)
	check.call(toll.second and toll.remaining > 0.0, "Die Niederlage beginnt in der zweiten Phase")
	trip.run.move_to(Vector2(0, -2))
	for tick in 150:
		scene._physics_process(Pilgrim.STEP)
		if trip.run.finished():
			break
	check.call(trip.run.finished() and toll.recovery > 0.0, "Die Welle kann den Kampf beenden")
	scene._restart()
	var retry: Journey = scene.journey
	check.call(not scene.threat.visible and not scene.volley.visible and scene.warden.visible and not sound.playing
		and not retry.run.game.toll.second and retry.run.game.toll != toll
		and retry.run.game.room.pillars == trip.run.game.room.pillars and retry.inscriptions == Descent.INSCRIPTIONS,
		"Der Neustart erhält die Funde und erneuert Glocke und Deckung ohne laufende Warnung")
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


func _read(trial: Descent) -> bool:
	if not trial.read_inscription():
		return false
	for tick in 1800:
		trial.advance(Pilgrim.STEP)
		if trial.game.route.is_empty():
			break
	return trial.inscription() in trial.inscriptions


func _chamber(trip: Journey, read_all := false, solve_tomb := false) -> bool:
	trip.depart()
	var trial := trip.run
	for depth in Descent.DEPTHS:
		if not Pilgrim.fight(trial):
			return false
		if read_all and depth == 0 and not _read(trial):
			return false
		if not Pilgrim.visit(trial, Dungeon.HUB) or (read_all and not _read(trial)):
			return false
		if depth == 0 and solve_tomb and not _tomb(trial):
			return false
		if not Pilgrim.visit(trial, Dungeon.EXIT) or not Pilgrim.fight(trial):
			return false
		if depth + 1 < Descent.DEPTHS and not Pilgrim.visit(trial, Descent.DOWN):
			return false
	return Pilgrim.visit(trial, Dungeon.CHAMBER) and trial.current == Dungeon.CHAMBER


func _tomb(trial: Descent) -> bool:
	if not Pilgrim.visit(trial, Dungeon.CACHE):
		return false
	for point in trial.plan.story.controls():
		if not trial.investigate(point):
			return false
		for tick in 600:
			trial.advance(Pilgrim.STEP)
			if trial.game.route.is_empty():
				break
	return trial.plan.story.solved() and not Lore.room(trial).is_empty() and Pilgrim.visit(trial, Dungeon.HUB)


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

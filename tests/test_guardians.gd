extends RefCounted

const Enemy = preload("res://game/enemy.gd")
const Fighter = preload("res://game/fighter.gd")
const Room = preload("res://game/room.gd")
const Journey = preload("res://game/journey.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Pilgrim = preload("res://tests/pilgrim.gd")


func run(check: Callable) -> void:
	for kind in ["stag", "owl", "moth"]:
		_backlight(kind, check)
	for region in ["fen", "frost"]:
		var id := "stag" if region == "fen" else "owl"
		var trip := Journey.new(1873)
		trip.explore(region)
		trip.run.restore(Dungeon.EXIT, [Dungeon.ENTRY, Dungeon.HUB], true, 100)
		check.call(trip.run.game.enemies.size() == 1 and trip.run.game.enemies[0].kind == id,
			"Eigener Hüter am Ende von " + region)
		if id not in Enemy.STATS:
			continue
		_marks(region, check)
		if id == "stag":
			_stag(check)
		else:
			_owl(check)
		check.call(Pilgrim.fight(trip.run) and trip.run.ground().size() == 1,
			"Sieg ohne Segen und seltene Beute in " + region)


func _backlight(kind: String, check: Callable) -> void:
	var figure := preload("res://art/figure.gd").new(true, kind)
	var light := func() -> float:
		var strength: Variant = figure._material.get_shader_parameter("backlight")
		return strength if strength is float else 0.0
	var rest: float = light.call()
	figure.pose(Pilgrim.STEP, false, 0.32, -1.0, false)
	var raising: float = light.call()
	figure.pose(Pilgrim.STEP, false, 0.72, -1.0, false)
	check.call(rest > 0.0 and rest < raising and raising < light.call(),
		"Die Silhouette hebt sich beim Ausholen zunehmend vom Hintergrund ab " + kind)
	figure.interrupt()
	figure.pose(Pilgrim.STEP, false, -1.0, 0.3, false)
	check.call(is_equal_approx(light.call(), rest), "Unterbrechung beendet das Ausholen " + kind)
	figure.bright = false
	figure.pose(Pilgrim.STEP, false, 0.72, -1.0, false)
	check.call(is_equal_approx(light.call(), rest), "Gedämpftes Kampflicht bleibt gleichmäßig " + kind)
	figure.reset(true)
	figure.bright = true
	figure.pose(Pilgrim.STEP, false, 0.72, -1.0, false)
	check.call(is_equal_approx(light.call(), rest), "Befreite Hüter leuchten ruhig " + kind)
	figure.free()


func _marks(region: String, check: Callable) -> void:
	var trip := Journey.new(42)
	trip.explore(region)
	var run := trip.run
	run.restore(Dungeon.EXIT, [Dungeon.ENTRY, Dungeon.HUB], true, 100)
	var hud := preload("res://art/hud.gd").new()
	hud._run = run
	hud._game = run.game
	var foe := run.game.enemies[0]
	run.game.alert = true
	run.hazard.advance(1.3, run.game, false)
	foe.begin_attack(foe.pos + Vector2.UP, foe.pos, run.game.room)
	check.call(not hud._trap_first(), "Der zuerst treffende Hüter hat Vorrang")
	run.hazard.advance(1.4, run.game, false)
	check.call(hud._trap_first(), "Warnung vor der unmittelbar bevorstehenden Falle")
	run.visited.append(Dungeon.CACHE)
	check.call(not hud._trap_first(), "Schreinschutz lässt den Angriffstipp sichtbar")
	hud.free()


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
	var impacts: Array[String] = []
	stopped.struck.connect(func(foe_hit): impacts.append(foe_hit.kind))
	stopped.begin_attack(target, target, room)
	stopped.fighter.interrupt()
	stopped.advance_attack(0.1, hero, target, room)
	check.call(stopped.recovery_step(target, 0.2) == stopped.pos and impacts.is_empty(),
		"Unterbrechen stoppt Ansturm und Wurzelausbruch")
	stopped.advance_attack(stopped.fighter.recovery, hero, target, room)
	stopped.begin_attack(target, target, room)
	stopped.advance_attack(stopped.fighter.windup, hero, target, room)
	check.call(impacts == ["stag"] and stopped.line, "Nach der Unterbrechung erst wieder ein Geweihstoß")
	_hooves(check)


func _hooves(check: Callable) -> void:
	var stag := preload("res://art/figure.gd").new(true, "stag")
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(stag)
	var stable := true
	var contacts := 0
	var last: Dictionary[int, Vector3] = {}
	for i in 120:
		var step: float = Enemy.SPEED.stag * Pilgrim.STEP
		stag.position.z -= step
		stag.pose(Pilgrim.STEP, true, -1.0, -1.0, false, step)
		for j in 4:
			var foot := stag._feet[j].global_position
			stable = stable and foot.y >= 0.156
			if foot.y > 0.158 or i < 12:
				last.erase(j)
				continue
			if last.has(j):
				contacts += 1
				stable = stable and foot.distance_to(last[j]) < 0.01
			last[j] = foot
	check.call(stable and contacts > 100, "Der Hirsch setzt im Trab beide diagonalen Hufpaare fest auf")
	stag.free()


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

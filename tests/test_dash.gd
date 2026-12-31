extends RefCounted

const Encounter = preload("res://game/encounter.gd")
const Duel = preload("res://game/duel.gd")
const Journey = preload("res://game/journey.gd")
const STEP := 1.0 / 60.0


func run(check: Callable) -> void:
	for id in ["pilgrim", "sentinel", "ranger"]:
		_distance(id, check)
	_collision(check)
	_boundaries(check)
	_cancel(check)
	_resume_chain(check)
	_danger(check)
	_anchor(check)
	await _controls(check)


func _distance(id: String, check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.choose_calling(id)
	trip.explore("fen")
	var game := Encounter.new()
	trip.inventory.apply_to(game.hero)
	var start := Vector2(-4, 3)
	game.hero_pos = start
	var goal := start + Vector2.RIGHT * 10
	var reach: float = {"pilgrim": 3.0, "sentinel": 2.7, "ranger": 3.6}[id]
	game.attack()
	game.hold(Vector2.UP)
	check.call(game.dodge(goal) and not game.attacking and not game.holding, "Angriff lösen " + id)
	check.call(game.hero_pos == start, "Keine Teleportation " + id)
	game.advance(STEP * 6)
	var middle: Vector2 = game.hero_pos
	check.call(middle.x > start.x and middle.x < start.x + reach and game.dash.drive > 0.8,
		"Spurt im Gange " + id)
	check.call(not game.dodge(start), "Keine Umkehr per zweitem Spurt")
	for i in 12:
		game.advance(STEP)
	check.call(game.hero_pos.is_equal_approx(start + Vector2.RIGHT * reach)
		and is_zero_approx(game.dash.drive), "Klassenreichweite und Landung " + id)
	check.call(not game.dodge(start), "Erholzeit nach dem Landen " + id)
	for i in 103:
		game.advance(STEP)
	check.call(game.dodge(start), "Nach zwei Sekunden erneut bereit " + id)


func _collision(check: Callable) -> void:
	var game := Encounter.new()
	game.hero_pos = Vector2(-3, -1)
	check.call(game.dodge(Vector2(2, -1)), "Bis zum Hindernis spurten")
	game.advance(0.27)
	check.call(game.hero_pos.x < -2.13 and game.hero_pos.x > -2.16 and game.room.walkable(game.hero_pos),
		"Vor dem Pfeiler mit Körperabstand stehen")
	game = Encounter.new()
	game.hero_pos = Vector2(-3, 2)
	game.warden_pos = Vector2(-1, 2)
	game.dodge(Vector2.RIGHT * 4 + Vector2.DOWN * 2)
	game.advance(0.26)
	check.call(game.hero_pos.x < -1.7 and game.hero_pos.x > -1.85,
		"Durch lebende Gegner führt kein Spurt")
	game = Encounter.new()
	game.hero_pos = Vector2(-4, 2)
	game.dodge(Vector2(2, 2))
	game.advance(0.08)
	game.warden_pos = game.hero_pos + Vector2.RIGHT
	game.advance(0.18)
	check.call(game.hero_pos.distance_to(game.warden_pos) >= 0.75, "Ein eintretender Gegner stoppt den Spurt")
	game = Encounter.new()
	var near: Vector2 = game.hero_pos + Vector2.LEFT * 0.87
	check.call(not game.dodge(Vector2.INF) and not game.dodge(game.hero_pos)
		and game.dodge(near), "Ungültige Ziele kosten keine Abklingzeit")
	game.advance(0.11)
	check.call(game.hero_pos.is_equal_approx(near), "Kurzes Ziel nicht überschießen")


func _boundaries(check: Callable) -> void:
	var game := Encounter.new()
	game.hero_pos = Vector2(2.78, -2)
	game.attack()
	check.call(not game.dodge(Vector2(5, -2)) and game.attacking and game.dash.cooldown == 0,
		"Unmittelbar vor einer Mauer bleibt der bisherige Befehl gültig")
	var trip := Journey.new(1873)
	trip.explore("fen")
	game = trip.run.game
	game.hero_pos = Vector2(-2, 0)
	check.call(game.dodge(Vector2(2, 0)), "Spurt auf einen Tümpel zu")
	for i in 16:
		game.advance(STEP)
	check.call(game.hero_pos.x <= -1.38 and game.room.walkable(game.hero_pos),
		"Nicht über den Tümpel springen")


func _cancel(check: Callable) -> void:
	var game := Encounter.new()
	game.move_to(Vector2(-5, 2))
	game.dodge(Vector2(-1, 2.4))
	check.call(game.route.is_empty(), "Spurt verwirft den Laufweg")
	game.advance(STEP)
	var at: Vector2 = game.hero_pos
	game.move_to(at + Vector2.DOWN)
	game.advance(STEP)
	check.call(game.hero_pos.y > at.y and is_equal_approx(game.hero_pos.x, at.x)
		and game.dash.drive == 0.0, "Klick unterbricht, ohne die Wartezeit zu löschen")
	check.call(not game.dodge(Vector2(-1, 2.4)), "Abbruch lädt den Spurt nicht auf")
	game.setup(["hound"], Vector2(4, -4))
	check.call(game.dash.cooldown == 0.0, "Nächste Welle mit frischem Spurt")
	game.dodge(Vector2(-1, 2.4))
	game.attack()
	check.call(game.attacking and not game.dash.active(), "Direkter Wechsel zum Gegenangriff")


func _danger(check: Callable) -> void:
	var game := Encounter.new()
	game.hero_pos = Vector2(-3, 2)
	game.warden_pos = Vector2(-2, 2)
	var foe: Encounter.Enemy = game.enemies[0]
	foe.begin_attack(game.hero_pos, game.hero_pos, game.room)
	foe.advance_attack(foe.fighter.windup - STEP * 0.5, game.hero, game.hero_pos, game.room)
	game.dodge(Vector2(-6, 2))
	game.advance(STEP)
	check.call(game.hero.hp < game.hero.max_hp, "Zu spätes Ausweichen schützt nicht vor Schaden")
	game.hero.take_damage(500)
	check.call(not game.dodge(Vector2(-6, 2)), "Kein Spurt nach einer Niederlage")


func _controls(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene: Duel = preload("res://game/duel.tscn").instantiate()
	scene.store.path = "user://test-dash-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene._begin()
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_SPACE
	tree.root.push_input(key)
	check.call(not scene.game.dash.active(), "Im Dorf bleibt die Leertaste frei")
	scene.journey.explore("fen")
	scene._start()
	scene._save()
	await tree.process_frame
	var start: Vector2 = scene.game.hero_pos
	var aim := Vector2(0, -3)
	var cursor := scene.camera.unproject_position(scene._world(start + aim))
	scene._dodge(cursor)
	scene._physics_process(STEP * 6)
	var at: Vector2 = scene.game.hero_pos
	var remaining: float = scene.game.dash.cooldown
	check.call(at.distance_to(start) > 0.1 and start.direction_to(at).dot(aim.normalized()) > 0.99
		and scene.hero.sprint > 0.8, "Spurtrichtung und Körperneigung folgen dem Mausziel")
	check.call(scene.bursts.active.any(func(event): return event.kind == "dash"),
		"Der Spurt lässt eine kurze Spur zurück")
	scene._open_pause()
	scene._physics_process(3.0)
	check.call(scene.game.hero_pos == at and scene.game.dash.cooldown == remaining,
		"Pause friert den Spurt und die Abklingzeit ein")
	scene.pause_menu.close()
	scene._restart()
	check.call(not scene.game.dash.active() and scene.game.dash.cooldown == 0.0
		and scene.hero.sprint == 0.0, "Wiederholung ohne alten Schwung")
	scene.sound.levels.bright = false
	tree.root.push_input(key)
	check.call(scene.game.dash.active(), "Leertaste startet im Gewölbe den Spurt")
	scene._physics_process(STEP * 4)
	check.call(not scene.bursts.active.any(func(event): return event.kind == "dash"),
		"Bei gedämpftem Kampflicht entfällt die Leuchtspur")
	scene.free()
	await tree.process_frame


func _anchor(check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.returned = true
	trip.freed.append("frost")
	trip.study("anchor")
	trip.depart()
	var run := trip.run
	run.game = Encounter.new()
	var game := run.game
	var origin := Vector2(-3, -1)
	game.hero_pos = origin
	game.alert = true
	check.call(run.dodge(Vector2(-3, 2)) and not run.cast_spell("anchor").is_empty()
		and run.skills.mana == 100, "Kein Setzen während des Spurts")
	for i in 120:
		run.advance(STEP)
	game.hero_pos = origin
	game.warden_pos = Vector2(6, 1)
	run.cast_spell("anchor")
	game.hero_pos = Vector2(1, -1)
	check.call(not run.cast_spell("anchor").is_empty() and game.hero_pos == Vector2(1, -1),
		"Keine Rückkehr durch den Pfeiler oder um die Ecke")
	game.hero_pos = origin
	check.call(run.dodge(Vector2(-3, 2)) and not run.cast_spell("anchor").is_empty()
		and game.dash.active(), "Kein Zurückkehren während des Spurts")
	for i in 16:
		run.advance(STEP)
	var cooldown := game.dash.cooldown
	check.call(run.cast_spell("anchor").is_empty() and game.hero_pos == origin
		and game.dash.cooldown == cooldown and cooldown > 0.0, "Rückkehr erhält die Spurtwartezeit")


func _resume_chain(check: Callable) -> void:
	for ground in [false, true]:
		for release in [false, true]:
			var game := Encounter.new()
			game.hero_pos = Vector2(-4, 2)
			game.setup(["gnome", "gnome"], Vector2.ZERO, [Vector2(-4, 3), Vector2(-0.2, 2)])
			game.attack(0)
			game.hold(Vector2.DOWN)
			game.steering = ground
			game.hero.sequence = 2
			game.hero.begin_attack()
			game.dodge(Vector2(1, 2))
			game.advance(0.1)
			check.call(not game.attacking and game.enemies[0].fighter.hp == 12,
				"Beim Spurt trifft kein abgebrochener Hieb")
			if release:
				game.release()
			game.advance(0.16)
			if release:
				check.call(not game.attacking and game.hero.sequence == 0, "Loslassen verwirft den Folgeangriff")
			else:
				check.call(game.attacking and game.target_index == 1 and game.combo == 3,
					"An der Landung mit dem dritten Schlag in Spurtrichtung weiterkämpfen")
			game.advance(0.1)
			check.call(game.enemies[1].fighter.hp == 12, "Das Ausholen beginnt erst bei Landung")
	var busy := Encounter.new()
	busy.hero_pos = Vector2(-4, 2)
	busy.warden_pos = Vector2(-0.15, 2)
	busy.attack()
	busy.hold(Vector2.RIGHT)
	busy.hero.begin_attack()
	busy.hero.advance_attack(busy.hero.windup, busy.warden, true)
	busy.dodge(Vector2(1, 2))
	busy.advance(0.26)
	check.call(busy.attacking and busy.hero.phase == Encounter.Fighter.Phase.RECOVERY,
		"Die restliche Erholung begrenzt auch den Angriff nach dem Spurt")

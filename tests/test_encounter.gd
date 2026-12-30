extends RefCounted

const Encounter = preload("res://game/encounter.gd")
const Fighter = preload("res://game/fighter.gd")


func run(check: Callable) -> void:
	_test_movement(check)
	_test_chase(check)
	_test_duel(check)


func _test_movement(check: Callable) -> void:
	for fps: int in [30, 120]:
		var game := Encounter.new()
		var start := game.hero_pos
		var goal := start + Vector2(0, 3)
		check.call(not game.move_to(Vector2(50, 50)), "Unerreichbares Ziel wird abgewiesen")
		game.move_to(start + Vector2.LEFT)
		game.advance(1.0 / fps)
		check.call(game.hero_pos.x < start.x, "Erster Klick bewegt die Figur")
		var distance := game.hero_pos.distance_to(goal)
		game.move_to(goal)
		var frames := 0
		while game.hero_pos != goal and frames < fps * 2:
			game.advance(1.0 / fps)
			frames += 1
		var duration := float(frames) / fps
		check.call(game.hero_pos == goal and absf(duration - distance / game.HERO_SPEED) <= 1.0 / fps,
			"Zielwechsel und Laufzeit bei %d Hz" % fps)
		check.call(not game.alert, "Außerhalb des Erkennungsradius bleibt der Hüter stehen")


func _test_chase(check: Callable) -> void:
	var game := Encounter.new()
	game.hero_pos = Vector2(-3, -1)
	game.warden_pos = Vector2(1, -1)
	var safe := true
	for i in 300:
		game.advance(1.0 / 60)
		safe = safe and game.room.walkable(game.warden_pos)
		if game.warden.phase == Fighter.Phase.WINDUP:
			break
	check.call(safe and game.warden.phase == Fighter.Phase.WINDUP,
		"Der Hüter verfolgt die Figur um die Säule bis zum Ausholen")
	check.call(game.hero.hp == game.hero.max_hp, "Ankündigung vor dem ersten Schaden")
	game.move_to(Vector2(-7, -1))
	for i in 60:
		game.advance(1.0 / 60)
	check.call(game.warden.phase == Fighter.Phase.RECOVERY and game.hero.hp == game.hero.max_hp,
		"Rechtzeitige Flucht lässt den Hammer ins Leere gehen")


func _test_duel(check: Callable) -> void:
	var game := Encounter.new()
	game.attack()
	for i in 900:
		game.advance(1.0 / 60)
	check.call(game.finished() and game.hero.hp == 0 and game.warden.hp > 0,
		"Ohne Ausweichen verliert die Figur")
	var fallen := game.hero_pos
	game.move_to(Vector2.ZERO)
	game.attack()
	game.advance(1.0)
	check.call(game.hero_pos == fallen, "Nach dem Tod sind Spielaktionen gesperrt")

	game = Encounter.new()
	game.attack()
	for i in 1800:
		if game.finished():
			break
		if game.warden.phase == Fighter.Phase.WINDUP and game.warden.progress() > 0.45:
			var retreat := game.hero_pos.direction_to(game.warden_pos) * -2.5
			if not game.move_to(game.hero_pos + retreat):
				game.move_to(game.hero_pos + retreat.orthogonal())
		elif game.warden.phase != Fighter.Phase.WINDUP:
			game.attack()
		game.advance(1.0 / 60)
	check.call(game.finished() and game.warden.hp == 0 and game.hero.hp > 0,
		"Ein Sieg ist mit Angriff und Ausweichen erreichbar")

extends RefCounted

const Descent = preload("res://game/descent.gd")


func run(check: Callable) -> void:
	var run := Descent.new(1873)
	var game := run.game
	var wrath = game.get("wrath")
	check.call(wrath != null, "Die Horde lädt den Glockenzorn")
	if not wrath:
		return
	game.warden.take_damage(100)
	check.call(wrath.charge == 1 and not game.ring(), "Ein Abschuss reicht nicht")
	for tick in 186:
		run.advance(1.0 / 60)
	check.call(wrath.charge == 0, "Eine lange Pause beendet die Serie")
	for i in 8:
		game.warden.take_damage(100)
	game.warden_pos = game.hero_pos + Vector2.UP
	var near := game.warden
	var far
	for foe in game.enemies:
		if foe.fighter.hp > 0 and foe.fighter != near:
			far = foe.fighter
	check.call(game.ring() and not game.ring(), "Acht schnelle Siege erlauben genau einen Schlag")
	run.advance(0.13)
	check.call(near.hp == 0 and far.hp > 0 and run.guarded(), "Die Welle trifft nahe Gegner zuerst")
	run.advance(1.3)
	run.advance(0.2)
	check.call(not run.guarded() and wrath.charge == 0 and run.ground().size() == 1
		and run.skills.xp == 100, "Keine Selbstaufladung oder doppelte Prämie")
	await _scene(check)


func _scene(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene := preload("res://game/duel.tscn").instantiate()
	scene.store.path = "user://test-wrath-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene.sound.muted = true
	scene.journey.depart()
	scene._begin()
	scene._save()
	scene.game.alert = true
	for tick in 60:
		scene._physics_process(1.0 / 60)
	for i in 8:
		scene.game.warden.take_damage(100)
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_G
	scene._open_pause()
	tree.root.push_input(key)
	check.call(scene.game.wrath.charge == 8, "Pause sperrt G")
	scene.pause_menu.close()
	tree.root.push_input(key)
	scene._physics_process(0.08)
	check.call(scene.bursts.bell.visible and scene.game.wrath.charge == 0, "G funktioniert auch stumm")
	scene._restart()
	check.call(not scene.bursts.bell.visible and scene.game.wrath.charge == 0, "Neustart ohne Nachhall")
	scene.sound.stop()
	scene.queue_free()
	await tree.process_frame

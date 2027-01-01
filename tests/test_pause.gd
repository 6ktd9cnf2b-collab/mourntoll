extends RefCounted


func run(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene := preload("res://game/duel.tscn").instantiate()
	scene.store.path = "user://test-pause-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	_key(tree.root, KEY_ESCAPE)
	check.call(scene.menu.visible, "Esc lässt die Spielauswahl offen")
	scene._new_game()
	scene.get_node("HUD/Bag").grab_focus()
	var button: Button = scene.get_node_or_null("HUD/Pause")
	check.call(button != null and button.is_visible_in_tree() and "Esc" in button.text,
		"Die Pause ist ab dem Dorf mit Taste sichtbar")
	_key(tree.root, KEY_ESCAPE)
	check.call(scene._paused(), "Esc pausiert die Reise")
	if not scene._paused() or not button:
		scene.free()
		return
	var menu: Control = scene.pause_menu
	var back: Button = menu.get_node("Resume")
	check.call(menu.visible and back.has_focus() and scene.sound.score.current.stream_paused,
		"Fortsetzen erhält Fokus und Musik wartet")
	_key(tree.root, KEY_M)
	_key(tree.root, KEY_M)
	var room: AudioStreamPlayer3D = scene.sound.get_node("room")
	check.call(not room.playing or room.stream_paused, "Stumm aufheben wahrt die Pause")
	_key(tree.root, KEY_T)
	check.call(scene.mixer.visible and not menu.visible and scene._paused(), "Ton aus der Pause öffnen")
	_key(tree.root, KEY_ESCAPE)
	check.call(menu.visible and not scene.mixer.visible and back.has_focus(), "Zurück bleibt in der Pause")
	_key(tree.root, KEY_ESCAPE)
	check.call(not scene._paused() and not scene.sound.score.current.stream_paused and room.playing,
		"Esc setzt das Spiel fort")
	check.call(scene.get_node("HUD/Bag").has_focus(), "Fokus kehrt aus dem Untermenü zurück")
	_key(tree.root, KEY_I)
	_key(tree.root, KEY_ESCAPE)
	check.call(not scene._paused() and not scene.panel.visible, "Esc schließt nur das aktive Menü")

	scene.journey.skills.gain(100)
	scene.journey.depart()
	scene._start()
	var secondary: Button = scene.get_node("HUD/CastSecond")
	secondary.grab_focus()
	_key(tree.root, KEY_K)
	check.call(scene.skills.get_node("Second_banish").has_focus(), "K erklärt direkt den fokussierten zweiten Platz")
	_key(tree.root, KEY_ESCAPE)
	check.call(secondary.has_focus(), "Fokus kehrt aus den Fähigkeiten auf W zurück")
	_key(tree.root, KEY_I)
	_key(tree.root, KEY_ESCAPE)
	check.call(secondary.has_focus(), "Auch das Inventar gibt den Fokus an die zweite Aktion zurück")
	var requests := []
	secondary.pressed.connect(func(): requests.append(true))
	scene.game.hero.hp = 60
	var origin: Vector2 = scene.game.hero_pos
	_key(tree.root, KEY_SPACE)
	check.call(requests.is_empty() and scene.game.hero.hp == 100 and scene.journey.skills.mana == 82
		and scene.game.hero_pos == origin and scene.journey.inventory.tonics().size() == 2,
		"Mit Fokus auf W löst die Leertaste nur die Heilung aus")
	_key(tree.root, KEY_ENTER)
	check.call(requests.size() == 1, "Eingabe aktiviert die fokussierte Aktion genau einmal")
	scene.descent.attack()
	for i in 200:
		scene._physics_process(1.0 / 60)
		if scene._warning:
			break
	check.call(scene._warning != null, "Angriff vor der Pause angekündigt")
	var attacker = scene._warning.fighter
	var before := [scene.game.hero_pos, attacker.progress(), scene.game.hero.hp, scene.journey.skills.energy]
	button.pressed.emit()
	_key(tree.root, KEY_I)
	_key(tree.root, KEY_Q)
	for i in 100:
		scene._physics_process(1.0 / 60)
	check.call(menu.visible and not scene.panel.visible and not scene.sound.is_processing()
		and before == [scene.game.hero_pos, attacker.progress(), scene.game.hero.hp, scene.journey.skills.energy],
		"Keine Bewegung, Fähigkeit oder Treffer in der Pause")
	back.pressed.emit()
	for i in 100:
		scene._physics_process(1.0 / 60)
	check.call(not scene._paused() and scene.game.hero.hp < before[2], "Der unterbrochene Angriff läuft weiter")
	var path: String = scene.sound.levels.path
	var shake := menu.get_node_or_null("Shake")
	var light := menu.get_node_or_null("Light")
	check.call(shake != null and light != null, "Pause bietet getrennte Schalter für Beben und Licht")
	if shake and light:
		scene._impact(scene.hero.position)
		scene._update_view(0.01)
		var shaken: Vector3 = scene.camera.position
		scene._open_pause()
		shake.pressed.emit()
		light.pressed.emit()
		var supplies := menu.get_node_or_null("Supplies") as Button
		var gear := menu.get_node_or_null("Gear") as Button
		check.call(supplies and gear and supplies.text.ends_with("An") and gear.text.ends_with("Aus"),
			"Nur Tränke und Bücher automatisch als Voreinstellung")
		if supplies and gear:
			supplies.grab_focus()
			_key(tree.root, KEY_ENTER)
			gear.pressed.emit()
		scene._physics_process(1.0)
		check.call(scene.camera.position == shaken, "Pause hält auch die Kamera an")
		menu.close()
		scene._update_view(0.01)
		check.call(scene.camera.position != shaken and not scene.bursts.bright, "Effekte reduziert")
		var saved := preload("res://audio/levels.gd").new(path)
		check.call(saved.load_settings() and not saved.shake and not saved.bright, "Schalter bleiben erhalten")
		check.call(not saved.auto_supplies and saved.auto_gear,
			"Beide Sammeloptionen bleiben nach Neustart erhalten")
	scene.free()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	await tree.process_frame


func _key(root: Window, key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)

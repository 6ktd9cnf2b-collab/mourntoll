extends RefCounted

const Journey = preload("res://game/journey.gd")
const Checkpoint = preload("res://game/checkpoint.gd")
const Loot = preload("res://game/loot.gd")
const Fighter = preload("res://game/fighter.gd")
const Encounter = preload("res://game/encounter.gd")
const Pilgrim = preload("res://tests/pilgrim.gd")


func run(check: Callable) -> void:
	_progress(Journey.new(1873), check)
	_fight(check)
	_spells(check)
	await _scene(check)


func _progress(trip: Journey, check: Callable) -> void:
	var old := Checkpoint.encode(trip)
	old.version = 4
	check.call(Checkpoint.decode(old).inventory.calling == "pilgrim", "Version 4 bleibt beim Pilger")
	old.hero = "sentinel"
	check.call(Checkpoint.decode(old) == null, "Keine neuen Klassen in alten Spielständen")
	var coat := Loot.make("plate")
	trip.inventory.pickup(coat)
	trip.inventory.equip(coat)
	trip.skills.gain(200)
	check.call(not trip.choose_calling("unknown"), "Unbekannte Klasse abgelehnt")
	for id in ["sentinel", "ranger", "pilgrim"]:
		check.call(trip.choose_calling(id) and trip.skills.xp == 200 and trip.inventory.equipped.armor == coat
			and trip.inventory.gold == 30, "Wechsel ohne Verlust oder neue verkaufbare Gegenstände")
		var pack := trip.inventory
		check.call(pack.copy().calling == id and pack.max_hp() == {"sentinel": 166, "ranger": 120,
			"pilgrim": 136}[id], "Klassenwerte auch im Ausrüstungsvergleich")
		var data := Checkpoint.encode(trip)
		var loaded := Checkpoint.decode(JSON.parse_string(JSON.stringify(data)))
		check.call(loaded and loaded.inventory.calling == id and loaded.skills.active == trip.skills.active
			and loaded.skills.copy().calling == id, "Klasse und Startfähigkeit im Spielstand")
		data.active = "briar" if id != "ranger" else "bastion"
		check.call(not Checkpoint.decode(data), "Keine fremde Klassenfähigkeit beim Laden")
		data.active = "banish"
		data.hero = "unknown"
		check.call(not Checkpoint.decode(data), "Keine fremde Klasse beim Laden")
	trip.choose_calling("sentinel")
	var blade := Loot.make("bronze")
	trip.inventory.pickup(blade)
	var with_blade := trip.inventory.preview(blade)
	check.call(with_blade.weapon_id() == "bronze" and with_blade.damage() == 23
		and with_blade.preview(blade).weapon_id() == "maul" and trip.inventory.bag.has(blade),
		"Anlegen und Ablegen berücksichtigen die Grundwaffe schon in der Vorschau")
	trip.depart()
	check.call(not trip.choose_calling("ranger") and trip.run.game.hero.max_hp == 166,
		"Kein Wechsel im Gewölbe")
	var saved := Checkpoint.encode(trip)
	check.call(Checkpoint.decode(saved).run.game.hero.hp == 166, "Laden mit mehr als 100 Leben")
	saved.level.hp = 167
	check.call(not Checkpoint.decode(saved), "Leben über Klassengrenze abgelehnt")


func _fight(check: Callable) -> void:
	for id in ["sentinel", "ranger"]:
		var trip := Journey.new(1873)
		trip.choose_calling(id)
		trip.depart()
		var game := trip.run.game
		check.call(game.hero.technique == (Loot.Move.LEAP if id == "sentinel" else Loot.Move.THRUST),
			"Eigene Waffenführung ohne Beute")
		var start: Vector2 = game.hero_pos
		trip.run.move_to(start + Vector2.RIGHT)
		trip.run.advance(0.1)
		check.call((game.hero_pos.distance_to(start) > 0.53) == (id == "ranger"), "Eigenes Lauftempo")
		check.call(Pilgrim.fight(trip.run), "Die Horde ist mit " + id + " ohne Käufe schlagbar")


func _spells(check: Callable) -> void:
	for id in ["sentinel", "ranger"]:
		var trip := Journey.new(4)
		trip.choose_calling(id)
		var skills := trip.skills
		var game := Encounter.new()
		game.hero_pos = Vector2(0, 1)
		game.setup(["warden", "warden", "warden", "warden"], Vector2.ZERO, [
			Vector2(1.4, 1), Vector2(-1.5, 1), Vector2(5, 1.5), Vector2(4, -0.5)])
		# Die Formation setzt sonst das reduzierte Leben von Hordenmitgliedern.
		for foe in game.enemies:
			foe.fighter.max_hp = 100
			foe.fighter.hp = 100
			foe.fighter.begin_attack()
		game.hero.hp = 55
		check.call(skills.use(game).is_empty() and not skills.use(game).is_empty(),
			"Klassenfähigkeit hat eine Wartezeit")
		if id == "sentinel":
			check.call(game.hits == [0, 1] and game.hero.hp == 67
				and game.warden.phase == Fighter.Phase.RECOVERY, "Eisenchor trifft rundum und unterbricht")
		else:
			check.call(game.hits == [0, 2] and game.hero.hp == 55,
				"Dornenfächer trifft nur vorwärts und endet an Deckung")
		check.call(not skills.select("smash"), "Klassenfähigkeiten gehören zur gewählten Klasse")
		skills.gain(100)
		check.call(skills.select("banish"), "Gemeinsame Fähigkeiten bleiben erhalten")


func _scene(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene := preload("res://game/duel.tscn").instantiate()
	var path := "user://test-class-%d.json" % Time.get_ticks_usec()
	scene.store.path = path
	scene.sound.levels.path = path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene.menu.get_node("New").pressed.emit()
	var button: Button = scene.get_node("HUD/Calling")
	button.pressed.emit()
	check.call(scene._paused() and scene.callings.visible, "Klassenwahl pausiert das Dorf")
	scene.callings.get_node("ranger").pressed.emit()
	check.call(not scene._paused() and scene.hero.weapon_id == "pike" and scene.hero.crest != null
		and scene.store.read().skills.active == "briar", "Dornläufer mit Geweih und Pike gespeichert")
	scene.hero.equip("pike", "helm")
	check.call(not scene.hero.crest.visible, "Kein Geweih durch den angelegten Helm")
	scene._dress()
	check.call(scene.hero.crest.visible, "Geweih kehrt mit der Kapuze zurück")
	scene._toggle_skills()
	check.call(scene.skills.get_node("briar").has_focus() and not scene.skills.get_node("smash").visible,
		"Nur passende Klassenfähigkeit mit Fokus")
	scene.skills.close()
	button.pressed.emit()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = tree.root.get_final_transform() * (scene.callings.size * 0.5 - Vector2(0, 70))
	click.pressed = true
	tree.root.push_input(click)
	click.pressed = false
	tree.root.push_input(click)
	check.call(scene.hero.weapon_id == "maul" and not scene.callings.visible, "Klick auf das Modell genügt")
	button.pressed.emit()
	scene.callings.get_node("ranger").pressed.emit()
	scene.journey.depart()
	scene._start()
	scene._save()
	scene._restart()
	check.call(not button.visible and scene.game.hero.max_hp == 84 and scene.hero.weapon_id == "pike",
		"Neustart bewahrt die Klasse, Wechsel im Kampf gesperrt")
	scene.free()
	for suffix in ["", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	await tree.process_frame

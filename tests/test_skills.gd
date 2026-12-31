extends RefCounted

const Encounter = preload("res://game/encounter.gd")
const Fighter = preload("res://game/fighter.gd")
const Skills = preload("res://game/skills.gd")
const Journey = preload("res://game/journey.gd")
const SkillsPanel = preload("res://art/skills_panel.gd")


func run(check: Callable) -> void:
	_progress(check)
	_slots(check)
	_auto_banish(check)
	_counter(check)
	_harvest(check)
	_limits(check)
	_effects(check)
	_groups(check)
	_bowling(check)
	_radial(check)
	_shapes(check)
	_particles(check)
	_menu(check)


func _progress(check: Callable) -> void:
	var skills := Skills.new()
	var levels := []
	skills.leveled.connect(func(rank: int, text: String):
		if not text.is_empty():
			levels.append(rank))
	check.call(skills.level() == 1 and skills.active == "smash", "Start mit Wuchtstoß")
	check.call(skills.gain(99).is_empty() and not skills.select("banish"),
		"Vor der ersten Schwelle bleibt der Bannschlag gesperrt")
	var notice := skills.gain(201)
	check.call(levels == [2, 3, 4] and skills.level() == 4 and notice.contains("Bannschlag"),
		"Jede erreichte Stufe wird genau einmal erklärt")
	skills.gain(-1)
	skills.gain(900)
	skills.gain(1)
	check.call(levels == [2, 3, 4, 5, 6] and skills.xp == Skills.MAX_XP,
		"Keine doppelten Aufstiege oder Stufen jenseits der letzten Fähigkeit")
	check.call(Skills.valid_selection(100, "banish") and not Skills.valid_selection(99, "banish")
		and not Skills.valid_selection(-1, "smash") and not Skills.valid_selection(501, "smash")
		and not Skills.valid_selection(500, "unknown"), "Erfahrung und Auswahl passen zusammen")


func _limits(check: Callable) -> void:
	var game := Encounter.new()
	var skills := Skills.new()
	check.call(not skills.use(game).is_empty(), "Zu große Entfernung verhindert den Einsatz")
	game.hero_pos = Vector2(2.7, -2)
	game.warden_pos = Vector2(4.3, -2)
	check.call(not skills.use(game).is_empty() and skills.energy == Skills.MAX_ENERGY
		and skills.cooldown == 0 and game.warden.hp == 100, "Kein Einsatz durch die Wand")
	game.hero_pos = Vector2(0, 1)
	game.warden_pos = Vector2(2.2, 1)
	check.call(skills.use(game).is_empty() and game.warden.hp == 72 and skills.energy == 65,
		"Der Wuchtstoß trifft an der Reichweitengrenze")
	skills.gain(100)
	var other := skills.copy()
	check.call(other.select("banish") and skills.active == "smash"
		and not other.use(game).is_empty() and other.energy == 65 and other.cooldown == 3,
		"Kopieren und Wechsel setzen die Wartezeit nicht zurück")
	for i in 180:
		skills.advance(1.0 / 60)
	check.call(skills.cooldown == 0 and is_equal_approx(skills.energy, 89), "Kraft regeneriert")
	skills.energy = 0
	check.call(not skills.use(game).is_empty() and skills.energy == 0 and skills.cooldown == 0
		and game.warden.hp == 72, "Ohne Kraft bleiben Kosten und Wirkung aus")
	skills.reset()
	check.call(skills.energy == 100 and skills.level() == 2, "Neuer Kampf erhält Fortschritt")


func _effects(check: Callable) -> void:
	var game := Encounter.new()
	var skills := Skills.new()
	skills.gain(500)
	game.hero_pos = Vector2(0, 1)
	game.warden_pos = Vector2(1, 1)
	skills.select("banish")
	check.call(not skills.use(game).is_empty() and skills.energy == 100, "Kein Schlag zum Abwehren")
	game.warden.begin_attack()
	check.call(skills.use(game).is_empty() and game.warden.phase == Fighter.Phase.RECOVERY,
		"Bannschlag unterbricht das Ausholen")
	skills.reset()
	skills.select("mend")
	check.call(not skills.use(game).is_empty() and skills.energy == 100, "Kein Heilen bei vollem Leben")
	game.hero.hp = 80
	check.call(skills.use(game).is_empty() and game.hero.hp == 100, "Heilung bis zum Maximum")
	skills.reset()
	skills.select("throw")
	game.warden_pos = Vector2(5, 1)
	check.call(skills.use(game).is_empty() and game.warden.hp == 66, "Wurf durch die offene Tür")
	skills.reset()
	skills.select("drain")
	game.hero.hp = 60
	game.warden_pos = Vector2(1, 1)
	check.call(skills.use(game).is_empty() and game.hero.hp == 81 and game.warden.hp == 45,
		"Entzug überträgt Leben")
	skills.reset()
	skills.select("judgment")
	game.attack()
	check.call(skills.use(game).is_empty() and game.warden.hp == 0 and not game.attacking,
		"Urteil kann den erschöpften Gegner besiegen und beendet den Angriff")
	skills.reset()
	check.call(not skills.use(game).is_empty() and skills.energy == 100, "Kein Einsatz nach Sieg")


func _groups(check: Callable) -> void:
	for id in ["smash", "throw", "drain", "banish", "judgment"]:
		var game := Encounter.new()
		game.hero_pos = Vector2(-4, 2)
		game.setup(["gnome", "gnome", "gnome"], Vector2.ZERO,
			[Vector2(-3.5, 2), Vector2(-2.3, 2), Vector2(-4, -4)])
		game.hero.hp = 5
		for foe in game.enemies:
			foe.fighter.hp = 60
			foe.fighter.begin_attack()
			if id == "judgment":
				foe.fighter.interrupt()
		var skills := Skills.new()
		skills.gain(500)
		skills.select(id)
		var power: int = Skills.ACTIONS[id].power
		check.call(skills.use(game).is_empty() and game.enemies[0].fighter.hp == 60 - power
			and game.enemies[1].fighter.hp == 60 - power and game.enemies[2].fighter.hp == 60,
			"Zwei Treffer, ein entferntes Ziel bleibt verschont · " + id)
		if id == "smash":
			check.call(game.enemies[1].pos.x > -2.2, "Druckwelle bewegt die zweite Reihe")
		if id == "drain":
			check.call(game.hero.hp == 26, "Heilung ist pro Einsatz begrenzt")


func _radial(check: Callable) -> void:
	for id in ["bastion", "drain"]:
		var game := Encounter.new()
		var skills := Skills.new()
		skills.calling = "sentinel"
		skills.gain(500)
		skills.select(id)
		game.hero_pos = Vector2(2.7, -3)
		game.hero.hp = 50
		game.setup(["gnome", "gnome", "gnome", "gnome"], Vector2.ZERO, [
			Vector2(2.7, -6.5), Vector2(4.3, -3), Vector2(2.7, -1.2), Vector2(2.7, -4.2)])
		for selected in [0, 1]:
			game.attack(selected)
			check.call(skills.readiness(game) == Skills.State.READY and game.hits.is_empty(),
				id + " ist bei fernem oder verdecktem Ziel einsatzbereit")
		check.call(skills.use(game).is_empty() and game.hits == [2, 3] and game.target_index == 1
			and game.hero.hp == (62 if id == "bastion" else 71)
			and skills.energy == 100 - Skills.ACTIONS[id].cost, id + " trifft nur die beiden freien Wachen")
		skills.reset()
		check.call(skills.readiness(game) == Skills.State.COVER and not skills.use(game).is_empty()
			and skills.energy == 100 and skills.cooldown == 0, id + " ignoriert tote Wachen und wahrt Deckung")
		game.enemies[1].fighter.take_damage(100)
		check.call(skills.readiness(game) == Skills.State.RANGE, id + " erkennt fehlende Ziele im Radius")


func _shapes(check: Callable) -> void:
	var fx := preload("res://art/battle_effects.gd").new()
	for id in Skills.ACTIONS:
		fx.cast(id, Vector3.ZERO, Vector3.RIGHT, [Vector3.RIGHT], Skills.ACTIONS[id].reach)
		fx.advance(0.13)
		check.call(fx.mesh.get_surface_count() == 1, "Effekt sichtbar für " + id)
		if id == "drain":
			check.call(fx.mesh.get_aabb().size.x < 1.0, "Entzug zeigt einen Blutstropfen ohne Verbindungslinie")
		fx.advance(0.7)
		check.call(fx.mesh.get_surface_count() == 0, "Effekt endet für " + id)
	fx.free()


func _particles(check: Callable) -> void:
	var fx := preload("res://art/battle_effects.gd").new()
	for kind in ["vampire", "gnome", "ice", "thorn", "chips", "pollen", "scales", "leaves", "feathers"]:
		fx.add(kind, Vector3.ZERO, Vector3.FORWARD, 1.0)
	fx.advance(0.18)
	var first: PackedVector3Array = fx.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	check.call(fx.mesh.get_surface_count() == 1 and fx.active.size() == 9,
		"Geschosse, Schwarm und Splitter teilen sich eine Zeichenfläche")
	for model in ["Bat", "Wing", "Dirk", "Ice", "Thorn", "Chip", "Petal", "Scale", "Leaf", "Feather"]:
		var form = fx._forms.get(model)
		check.call(form != null and form.light.size() >= 3 and form.shade.size() >= 3
			and form.light.size() % 3 == 0 and form.shade.size() % 3 == 0,
			"Licht- und Schattenfacetten für " + model)
	fx.bright = false
	fx.advance(0.0)
	check.call(first == fx.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		and fx.material_override.albedo_color.a < 1.0,
		"Gedämpftes Licht und Pause halten die Flugbahnen an")
	fx.advance(0.06)
	check.call(first != fx.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX],
		"Nach der Pause bewegen sich die Modelle weiter")
	fx.advance(0.77)
	check.call(fx.active.is_empty() and fx.mesh.get_surface_count() == 0,
		"Alle Geschosse verschwinden beim Ablauf ihrer Zeit")
	for kind in ["ice", "thorn"]:
		fx.add(kind, Vector3.ZERO, Vector3.RIGHT, 1.0)
		fx.advance(0.5)
		var tip := Vector3.ZERO
		for point: Vector3 in fx.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if point.y > tip.y:
				tip = point
		var rise := sin(PI * pow(0.5, 0.64))
		var reach := 0.25 if kind == "ice" else 0.45
		check.call(tip.distance_to(Vector3(reach, 0.72, 0) * rise) < 0.003,
			"Modellspitze folgt der angekündigten Richtung für " + kind)
		fx.reset()
	fx.free()


func _menu(check: Callable) -> void:
	var skills := Skills.new()
	var panel := SkillsPanel.new()
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(panel)
	panel.open(skills)
	panel.close()
	skills.gain(100)
	panel.open(skills)
	check.call(panel.get_node("mend").disabled, "Spätere Fähigkeiten sind gesperrt")
	var choice: Button = panel.get_node("banish")
	check.call(panel.get_node("smash").find_next_valid_focus() == choice,
		"Die neue Fähigkeit ist auch mit Tab erreichbar")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = tree.root.get_final_transform() * choice.get_global_rect().get_center()
	click.pressed = true
	tree.root.push_input(click)
	click.pressed = false
	tree.root.push_input(click)
	check.call(skills.active == "banish" and skills.summary().contains("Bannschlag"),
		"Eine neue aktive Fähigkeit erscheint in der Übersicht")
	panel.close()
	check.call(not panel.visible, "Fähigkeiten lassen sich schließen")
	panel.free()


func _slots(check: Callable) -> void:
	var skills := Skills.new()
	check.call(skills.secondary == "", "Auf Stufe eins bleibt W leer")
	skills.gain(100)
	check.call(skills.secondary == "banish", "Erste Freischaltung belegt W")
	skills.select("banish")
	check.call(skills.active == "banish" and skills.secondary == "smash", "Wahl tauscht Q und W")
	check.call(not skills.select("mend", true) and skills.select("banish", true)
		and skills.secondary == "banish" and skills.active == "smash", "Auch W tauscht nur gelernte Fähigkeiten")
	var trip := Journey.new(42)
	trip.skills = skills
	check.call(not trip.specialize("unknown") and not trip.specialize("harvest")
		and not trip.specialize("counter"), "Erst beide Fähigkeiten lernen")
	skills.gain(300)
	check.call(trip.specialize("harvest") and not trip.specialize("counter")
		and skills.active == "throw" and skills.secondary == "drain", "Blutzeichen ab Stufe fünf belegt beide Plätze")
	check.call(trip.specialize("") and skills.secondary == "drain", "Ohne Spezialisierung bleibt die Belegung")
	skills.gain(100)
	trip.choose_calling("sentinel")
	check.call(skills.active == "bastion" and skills.secondary == "drain", "Allgemeine zweite Fähigkeit bleibt erhalten")
	skills.select("bastion", true)
	trip.choose_calling("ranger")
	check.call(skills.active == "briar" and skills.secondary == "banish", "Keine fremde Klassenfähigkeit auf W")
	trip.depart()
	check.call(not trip.specialize("counter") and trip.portal().is_empty() and not trip.specialize("counter"),
		"Keine Spezialisierung im Gewölbe oder bei offenem Tor")


func _counter(check: Callable) -> void:
	var trip := Journey.new(1873)
	var skills := trip.skills
	skills.gain(500)
	trip.specialize("counter")
	var game := Encounter.new()
	game.hero_pos = Vector2(-4, 1)
	game.warden_pos = Vector2(-1, 1)
	check.call(skills.use(game) != "" and not skills.marked and skills.energy == 100,
		"Ohne Angriff bleibt der Bannschlag wirkungslos")
	game.warden.begin_attack()
	check.call(skills.use(game).is_empty() and skills.mark_time() > 0.0 and skills.energy == 70,
		"Nur erfolgreiche Unterbrechung öffnet den Konter")
	check.call(skills.readiness(game, true) == Skills.State.RANGE and skills.use(game, true) != ""
		and skills.energy == 70 and skills.cooldown == 3, "Urteil verlangt trotz Unterbrechung Nähe")
	game.hero_pos.x = -3
	skills.select("judgment")
	check.call(skills.cooldown == 3 and skills.readiness(game, true) == Skills.State.COOLDOWN
		and skills.use(game).is_empty() and skills.energy == 5 and game.warden.hp == 40
		and not skills.marked, "Auch nach Platztausch nur ein Urteil für volle Kraftkosten")
	check.call(skills.use(game) != "" and skills.cooldown == 3 and skills.energy == 5,
		"Kein erneutes Urteil ohne Wartezeit")
	skills.reset()
	game.warden.advance_attack(3.0, game.hero, false)
	game.warden.begin_attack()
	skills.use(game, true)
	game.warden.advance_attack(game.warden.recovery, game.hero, false)
	check.call(skills.mark_time() == 0 and skills.use(game) != "" and skills.energy == 70,
		"Nach der Erholung ist die Gelegenheit vorbei")
	skills.reset()
	game.setup(["boss", "warden"], Vector2.ZERO, [Vector2(-1, 1), Vector2(-2, 1)], true)
	for foe in game.enemies:
		foe.fighter.begin_attack()
	check.call(skills.use(game, true).is_empty() and skills.mark_time() == 1.2 and game.hits == [0, 1],
		"Zwei unterbrochene Angreifer öffnen ein einziges Zeitfenster")
	game.attack(1)
	check.call(skills.readiness(game) == Skills.State.READY and skills.marked == game.enemies[0].fighter,
		"Urteil bleibt nach dem Zielwechsel an den unterbrochenen Angreifer gebunden")
	game.attack(0)
	skills.advance(1.2)
	check.call(not skills.marked and skills.readiness(game) == Skills.State.COOLDOWN,
		"Auch bei langer Erholung endet Nachsetzen nach 1,2 Sekunden")


func _harvest(check: Callable) -> void:
	var trip := Journey.new(1873)
	var skills := trip.skills
	skills.gain(500)
	trip.specialize("harvest")
	var game := Encounter.new()
	game.hero_pos = Vector2(-4, 1)
	game.hero.hp = 5
	game.setup(["warden", "warden"], Vector2.ZERO, [Vector2(-1, 1), Vector2(-2.5, 1)], true)
	var marked := game.warden
	var other := game.enemies[1].fighter
	check.call(skills.use(game).is_empty() and skills.marked == marked and game.hits == [0, 1]
		and skills.mark_time() == 2.5, "Nur das Hauptziel trägt das Blutzeichen")
	game.attack(1)
	check.call(skills.use(game, true) != "" and skills.energy == 65 and game.hero.hp == 5,
		"Ein anderer Nahkämpfer allein löst keinen sofortigen Entzug aus")
	game.hero_pos.x = -2.6
	skills.energy = 54
	check.call(skills.readiness(game, true) == Skills.State.ENERGY and not skills.use(game, true).is_empty()
		and skills.marked == marked and skills.energy == 54, "Der verstärkte Entzug braucht weiterhin 55 Kraft")
	skills.energy = 55
	check.call(skills.use(game, true).is_empty() and marked.hp == 45 and other.hp == 59
		and game.hero.hp == 40 and skills.energy == 0 and not skills.marked,
		"Entzug trifft die Marke stärker und heilt auch in Gruppen höchstens 35")
	skills.reset()
	skills.use(game)
	skills.advance(2.5)
	check.call(not skills.marked and skills.readiness(game, true) == Skills.State.COOLDOWN,
		"Ein verpasstes Blutzeichen lässt die letzte halbe Sekunde Wartezeit stehen")
	skills.advance(0.5)
	var before := game.hero.hp
	check.call(skills.use(game, true).is_empty() and game.hero.hp == before + 21, "Später gilt der normale Entzug")
	skills.reset()
	game.attack(0)
	marked.hp = 10
	skills.use(game)
	check.call(not skills.marked and game.target_index == 1, "Tödlicher Wurf markiert kein Ersatzziel")


func _bowling(check: Callable) -> void:
	var game := Encounter.new()
	game.hero_pos = Vector2(-5, 2)
	game.setup(["skeleton_sword", "gnome", "hound", "gnome"], Vector2.ZERO,
		[Vector2(-3.5, 2), Vector2(-2.2, 2), Vector2(-1, 2), Vector2(-1, 3.2)])
	game.enemies[1].fighter.begin_attack()
	Skills.new().use(game)
	check.call(game.enemies[0].fighter.hp == 0 and game.wrath.charge == 1
		and game.enemies[1].fighter.hp == 4 and game.enemies[1].fighter.interrupted
		and game.enemies[2].fighter.hp == 4 and game.enemies[3].fighter.hp == 12,
		"Tödlicher Wuchtstoß reißt zwei weitere Wachen mit und schont die Flanke")
	check.call(game.hits == [0, 1, 2], "Jeden Aufprall genau einmal zeigen")
	for kind in ["skeleton_sword", "skeleton_pike", "skeleton_axe"]:
		game.setup([kind], Vector2.ZERO)
		game.hero_pos = Vector2(-4, -1)
		game.warden_pos = Vector2(-3, -1)
		var hp := game.warden.hp
		Skills.new().use(game)
		check.call(game.warden.hp == hp - 40 and game.room.walkable(game.warden_pos)
			and game.warden_pos.x < -2.12, "Säule stoppt und verletzt " + kind)
	game.setup(["skeleton_sword", "troll", "gnome"], Vector2.ZERO,
		[Vector2(-3, 2), Vector2(-1.5, 2), Vector2(0, 2)])
	game.hero_pos = Vector2(-4, 2)
	game.enemies[1].fighter.begin_attack()
	Skills.new().use(game)
	check.call(game.enemies[1].pos == Vector2(-1.5, 2) and game.enemies[1].fighter.hp == 12
		and game.enemies[1].fighter.phase == Fighter.Phase.WINDUP
		and game.enemies[2].fighter.hp == 12, "Ein Troll hält die Kette auf")
	var hall := Encounter.Room.Hall.new(Vector2(16, 14), Vector2.INF, 0, false, 0, "fen")
	hall.gaps = [Rect2(-2, 1, 1, 2)]
	hall.piers.clear()
	game = Encounter.new(Encounter.Room.new(0, [], 0, hall))
	game.setup(["skeleton_pike"], Vector2.ZERO)
	game.hero_pos = Vector2(-4, 2)
	game.warden_pos = Vector2(-3, 2)
	Skills.new().use(game)
	check.call(game.warden.hp == 72 - 28 and game.room.walkable(game.warden_pos),
		"Vor der Kluft endet der Flug ohne Wandschaden")


func _auto_banish(check: Callable) -> void:
	var trip := Journey.new(1873)
	var skills := trip.skills
	skills.gain(500)
	trip.specialize("counter")
	var game := Encounter.new()
	game.hero_pos = Vector2(2.7, -3)
	game.setup(["gnome", "lancer", "archer", "gnome"], Vector2.ZERO,
		[Vector2(2.7, 1.5), Vector2(2.7, -6.2), Vector2(2.7, -1), Vector2(4.3, -3)])
	game.hero.weapon_affix = "resolve"
	for foe in game.enemies:
		foe.fighter.hp = 80
	check.call(skills.readiness(game) == Skills.State.WINDUP, "Kein Ausholen trotz fernem Hauptziel")
	game.enemies[3].fighter.begin_attack()
	check.call(skills.readiness(game) == Skills.State.COVER, "Nur ein verdeckter Angreifer")
	for i in [1, 2]:
		game.enemies[i].fighter.begin_attack()
	check.call(skills.use(game).is_empty() and skills.energy == 90 and game.hits == [1, 2]
		and skills.marked == game.enemies[2].fighter and game.target_index == 0,
		"Bannschlag trifft bis 3,2 m, erstattet einmal Kraft und markiert die nächste Wache")
	check.call(skills.use(game, true).is_empty() and game.target_index == 0
		and game.enemies[2].fighter.hp == 20 and game.enemies[1].fighter.hp == 66
		and game.enemies[3].fighter.hp == 80, "Urteil braucht keinen Zielwechsel")
	skills.reset()
	game.enemies[3].fighter.cancel_attack()
	game.enemies[0].fighter.begin_attack()
	check.call(skills.readiness(game) == Skills.State.RANGE, "Nur die ferne Wache holt aus")
	game.enemies[0].pos = Vector2(2.7, -4.5)
	game.enemies[0].fighter.hp = 5
	game.enemies[2].fighter.advance_attack(4.0, game.hero, false)
	game.enemies[2].fighter.begin_attack()
	check.call(skills.use(game).is_empty() and not skills.marked and skills.energy == 90,
		"Tödlicher Bannschlag überträgt die Markierung nicht auf den zweiten Angreifer")

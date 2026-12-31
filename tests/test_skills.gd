extends RefCounted

const Encounter = preload("res://game/encounter.gd")
const Fighter = preload("res://game/fighter.gd")
const Skills = preload("res://game/skills.gd")
const SkillsPanel = preload("res://art/skills_panel.gd")


func run(check: Callable) -> void:
	_progress(check)
	_limits(check)
	_effects(check)
	_groups(check)
	_radial(check)
	_shapes(check)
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

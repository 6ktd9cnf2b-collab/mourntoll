extends RefCounted

const Duel = preload("res://game/duel.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Shop = preload("res://game/shop.gd")
const Pilgrim = preload("res://tests/pilgrim.gd")
const Spells = preload("res://game/spells.gd")
const Village = preload("res://art/village.gd")


func run(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var path := "user://test-magic-%d.json" % Time.get_ticks_usec()
	var scene := _launch(tree, path)
	scene._new_game()
	var hud := scene.get_node("HUD")
	var heal := hud.get_node("Spell_heal") as Button
	var portal := hud.get_node("Spell_portal") as Button
	var ball := hud.get_node("Spell_fireball") as Button
	check.call(heal.visible and "18 Mana" in heal.accessibility_name and "Gesperrt" in ball.tooltip_text,
		"Heilung und Tor stehen neben gesperrten Büchern")
	scene.journey.depart()
	scene._start()
	scene._save()
	_press(tree.root, KEY_I)
	_press(tree.root, KEY_P)
	check.call(portal.disabled and not scene.in_village() and scene.journey.skills.mana == 100,
		"Keine Zauber hinter dem Inventar")
	_press(tree.root, KEY_I)
	_click(ball)
	check.call(scene.journey.skills.mana == 100 and not scene.game.alert and "Zauberbuch" in hud._message,
		"Gesperrter Platz erklärt den Fundort")
	scene.game.hero.hp = 70
	_click(heal)
	check.call(scene.game.hero.hp == 100 and scene.journey.skills.mana == 82, "Heilung per Klick bis zum Maximum")
	scene.journey.skills.mana = 15
	scene.game.hero_pos += Vector2.LEFT * 0.3
	var origin := scene.game.hero_pos
	_press(tree.root, KEY_P)
	check.call(scene.in_village() and scene.journey.visiting and "0 Mana" in portal.accessibility_name,
		"Tor bringt die Figur ins Dorf und schaltet die kostenlose Rückkehr frei")
	check.call("Zu wenig Mana" in heal.accessibility_name and "40 Leben" in heal.tooltip_text
		and "Zu wenig Mana" not in portal.accessibility_name,
		"Heilung erklärt fehlendes Mana, das kostenlose Tor bleibt nutzbar")
	scene.shop.open(scene.journey.inventory, Shop.GROCER)
	_click(scene.shop.get_node("Offer1"))
	check.call("10 Gold" in scene.shop.get_node("Trade").text, "Preis des Manatranks")
	_click(scene.shop.get_node("Trade"))
	scene.shop.close()
	check.call(scene.journey.inventory.gold == 20 and scene.journey.inventory.tonics("mana").size() == 1
		and "× 1" in hud.get_node("Quick6").accessibility_name, "Kauf aktualisiert Manatrankplatz")
	scene.sound.stop()
	scene.free()
	await tree.process_frame
	scene = _launch(tree, path)
	scene._continue()
	hud = scene.get_node("HUD")
	await _draw(tree, hud)
	check.call(scene.in_village() and scene.journey.visiting and scene.journey.skills.mana == 0
		and scene.journey.inventory.gold == 20, "Einkauf und Tor nach Spielneustart")
	_click_at(tree.root, hud._targets[Village.STAIRS].get_center())
	for tick in 360:
		scene._physics_process(Pilgrim.STEP)
		if not scene.in_village():
			break
	check.call(not scene.in_village() and scene.game.hero_pos.is_equal_approx(origin)
		and scene.journey.skills.mana == 0 and not scene.store.read().visiting, "Rückweg durch das Tor am Brunnen")
	if not scene.in_village():
		_drink(scene, check)
		await _read(scene, check)
		_cast(scene, check)
	scene.sound.stop()
	scene.free()
	await tree.process_frame
	for suffix in ["", ".bak", ".audio"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)


func _launch(tree: SceneTree, path: String) -> Duel:
	var scene: Duel = preload("res://game/duel.tscn").instantiate()
	scene.store.path = path
	scene.sound.levels.path = path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene.sound.muted = true
	return scene


func _drink(scene: Duel, check: Callable) -> void:
	var root := scene.get_window()
	_press(root, KEY_6)
	var pack := scene.journey.inventory
	check.call(scene.journey.skills.mana == 45 and pack.tonics("mana").is_empty()
		and pack.tonics().size() == 2, "Taste 6 verbraucht nur den blauen Trank")
	pack.pickup(Duel.Loot.make("mana"))
	_press(root, KEY_I)
	scene.panel._select(pack.tonics("mana")[0])
	_click(scene.panel.get_node("Equip"))
	check.call(scene.journey.skills.mana == 90 and pack.tonics("mana").is_empty(),
		"Manatrank funktioniert auch mit Verwenden im Rucksack")
	_press(root, KEY_I)


func _read(scene: Duel, check: Callable) -> void:
	scene.descent.restore(Dungeon.EXIT, [Dungeon.ENTRY, Dungeon.HUB], true, 100)
	var hud := scene.get_node("HUD")
	for kind in ["skeleton", "mage"]:
		var foe := scene.game.enemies[0]
		check.call(foe.kind.begins_with(kind),
			"Skelettwache vor Magier")
		foe.fighter.hp = 1
		foe.pos = scene.game.hero_pos + Vector2.UP
		scene._cast()
		for i in 65:
			scene._physics_process(Pilgrim.STEP)
	await _draw(scene.get_tree(), hud)
	var book: Duel.Loot = scene.descent.ground().keys().filter(func(item): return item.slot == "book")[0]
	check.call(hud._targets.has(book) and book.spell == "fireball", "Das Buch ist ein anklickbarer Fund")
	_click_at(scene.get_window(), hud._targets[book].get_center())
	for tick in 360:
		scene._physics_process(Pilgrim.STEP)
		if not scene.descent.ground().has(book):
			break
	var button := hud.get_node("Spell_fireball") as Button
	check.call("fireball" in scene.store.read().skills.spells and "Gesperrt" not in button.tooltip_text
		and not scene.panel.visible, "Aufheben lernt und speichert Feuerball und gibt Taste 7 frei")


func _cast(scene: Duel, check: Callable) -> void:
	for id in Spells.BOOKS:
		scene.journey.skills.learn(id)
	for key in [7, 8, 9, 0]:
		scene.descent.restore(Dungeon.ENTRY, [], true, 100)
		scene.journey.skills.mana = 100
		scene.game.warden_pos = scene.game.hero_pos + Vector2.RIGHT
		_press(scene.get_window(), KEY_0 + key)
		var spell: String = Spells.KEYS[key]
		var magic := scene.descent.magic
		check.call(magic.active.size() == 1 and magic.active[0].id == spell
			and scene.journey.skills.mana == 100 - Spells.COST[spell], "Richtiger Platz und Kosten für " + spell)
		_press(scene.get_window(), KEY_ESCAPE)
		scene._physics_process(0.1)
		check.call(magic.active[0].age == 0, "In der Pause ruht " + spell)
		_press(scene.get_window(), KEY_ESCAPE)
		scene._physics_process(0.1)
		check.call(not magic.hits and scene.bursts.mesh.get_surface_count() == 1,
			"Treffer und sichtbare Wirkung von " + spell + " verarbeitet")
		_press(scene.get_window(), KEY_P)
		check.call(not scene.in_village(), "Kein Tor im Kampf mit " + spell)


func _draw(tree: SceneTree, hud: Node) -> void:
	hud.queue_redraw()
	await tree.process_frame
	await tree.process_frame


func _click(button: Button) -> void:
	_click_at(button.get_window(), button.get_global_rect().get_center())


func _click_at(window: Window, point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.position = window.get_final_transform() * point
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	window.push_input(event)
	event.pressed = false
	window.push_input(event)


func _press(root: Window, key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)

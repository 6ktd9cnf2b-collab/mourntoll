extends RefCounted

const Checkpoint = preload("res://game/checkpoint.gd")
const Fighter = preload("res://game/fighter.gd")
const Inventory = preload("res://game/inventory.gd")
const Journey = preload("res://game/journey.gd")
const Loot = preload("res://game/loot.gd")
const Shop = preload("res://game/shop.gd")


func run(check: Callable) -> void:
	await _eleven_flasks(check)
	_spells(check)
	_save(check)
	await _item_views(check)
	await _play(check)
	await _grip_switch(check)


func _eleven_flasks(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene := preload("res://game/duel.tscn").instantiate()
	var path := "user://test-flasks-%d.json" % Time.get_ticks_usec()
	scene.store.path = path
	scene.sound.levels.path = path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene._new_game()
	var pack: Inventory = scene.journey.inventory
	for i in 9:
		pack.pickup(Loot.make("tonic"))
	pack.pickup(Loot.make("mana"))
	_key(tree.root, KEY_I)
	scene.panel._select(pack.tonics()[0])
	_key(tree.root, KEY_3)
	_key(tree.root, KEY_I)
	scene.journey.depart()
	scene._start()
	var slot: Button = scene.get_node("HUD/Quick3")
	_key(tree.root, KEY_3)
	check.call(pack.tonics().size() == 11 and "× 11" in slot.accessibility_name,
		"Platz 3 zählt bei vollem Leben alle elf Flaschen")
	for remaining in range(10, -1, -1):
		scene.game.hero.hp = 50
		_key(tree.root, KEY_3)
		check.call(scene.game.hero.hp == 74 and pack.tonics().size() == remaining
			and ("× %d" % remaining) in slot.accessibility_name, "Genau ein Heiltrank, Rest %d" % remaining)
	_key(tree.root, KEY_3)
	check.call(scene.game.hero.hp == 74 and pack.tonics("mana").size() == 1,
		"Zwölfter Tastendruck heilt nicht und verbraucht keinen Manatrank")
	pack.pickup(Loot.make("tonic"))
	_key(tree.root, KEY_3)
	check.call(scene.game.hero.hp == 98 and pack.tonics().is_empty() and slot.selected,
		"Nachschub ohne erneutes Belegen und mit sichtbarer Auswahl")
	_key(tree.root, KEY_I)
	scene.panel._select(pack.tonics("mana")[0])
	_key(tree.root, KEY_0)
	_key(tree.root, KEY_I)
	_key(tree.root, KEY_0)
	check.call(pack.tonics("mana").size() == 1 and not slot.selected, "Volles Mana erhält den Trank auf 0")
	scene.journey.skills.mana = 30
	_key(tree.root, KEY_0)
	check.call(scene.journey.skills.mana == 75 and pack.tonics("mana").is_empty(), "Platz 0 nutzt den Manatrank")
	scene.sound.stop()
	scene.free()
	await tree.process_frame
	for suffix in ["", ".bak", ".audio"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)


func _spells(check: Callable) -> void:
	var trip := Journey.new(1873)
	var pack := trip.inventory
	check.call(not trip.assign_spell(7, "fireball") and trip.assign_spell(8, "heal"),
		"Nur bekannte Zauber lassen sich belegen")
	trip.skills.learn("wall")
	check.call(pack.action_at(9) == "wall" and trip.assign_spell(8, "wall")
		and pack.action_at(9) == "heal", "Flammenwand mit Heilung tauschen")
	trip.skills.learn("ring")
	check.call(pack.action_at(7) == "ring" and pack.action_at(8) == "wall",
		"Bei besetztem Stammplatz kommt das Buch auf den ersten freien Zauberplatz")
	var blade := Loot.make("dirk")
	var bottle := Loot.make("tonic")
	pack.pickup(blade)
	pack.pickup(bottle)
	for key: int in Inventory.KEYS:
		check.call(pack.assign_quick(key, blade) and pack.shortcuts[key] == blade
			and pack.assign_quick(key, bottle) and pack.action_at(key) == "tonic"
			and trip.assign_spell(key, "portal") and pack.action_at(key) == "portal"
			and pack.clear_quick(key) and pack.empty_key(key),
			"Waffe, Trank und Tor auf [%d] belegen, tauschen und leeren" % key)
	check.call(pack.bag.size() == 2 and trip.skills.spells.size() == 4,
		"Leeren entfernt weder Gegenstände noch Zauber")
	pack.assign_quick(0, blade)
	trip.assign_spell(3, "portal")
	trip.assign_spell(0, "portal")
	check.call(pack.shortcuts[3] == blade and pack.action_at(0) == "portal",
		"Der Zauber tauscht mit der Waffe auf Platz 0")
	trip.choose_calling("ranger")
	trip.depart()
	check.call(trip.portal().is_empty() and trip.assign_spell(5, "wall"),
		"Zauber bleiben auch während eines Torbesuchs frei belegbar")
	var loaded := Checkpoint.decode(Checkpoint.encode(trip))
	check.call(loaded and loaded.visiting and loaded.portal().is_empty()
		and loaded.inventory.actions == pack.actions, "Rückkehr nach dem Laden behält die Zauberplätze")


func _save(check: Callable) -> void:
	var trip := Journey.new(42)
	var pack := trip.inventory
	var blade := Loot.make("dirk")
	var twin := Loot.make("dirk")
	var cap := Loot.make("cap")
	for item in [blade, twin, cap, Loot.make("pike"), Loot.make("tonic")]:
		pack.pickup(item)
	pack.equip(blade)
	var data := Checkpoint.encode(trip)
	check.call(data.get("mana") == 100 and data.version == Checkpoint.VERSION, "Eigener Manavorrat im aktuellen Spielstand")
	var old := data.duplicate(true)
	old.version = 8
	old.erase("mana")
	for row in old.items:
		row.erase("quick")
	var migrated := Checkpoint.decode(old)
	var updated := Checkpoint.encode(migrated)
	check.call(updated.get("mana") == 100 and updated.items[0].get("quick") == 2
		and updated.items[1].get("quick") == 3 and updated.items[2].get("quick") == 4
		and not updated.items[3].has("quick") and migrated.inventory.bag.size() == 4,
		"Alte Spielstände erhalten Mana und drei Plätze ohne zusätzliche Beute")
	for change in [-1, 0.1, "5", true, null, 101]:
		var broken := data.duplicate(true)
		broken.mana = change
		check.call(not Checkpoint.decode(broken), "Ungültiges Mana verworfen")
	for change in [-1, 1, 2, 3.5, 5, 10, "3", null]:
		var broken := data.duplicate(true)
		broken.items[1].quick = change
		check.call(not Checkpoint.decode(broken), "Ungültiger oder doppelter Schnellplatz verworfen")
	var bad := data.duplicate(true)
	bad.items[2].erase("quick")
	bad.items.back().quick = 4
	check.call(not Checkpoint.decode(bad), "Tränke belegen keinen Ausrüstungsplatz")
	check.call(pack.assign_quick(2, twin) and pack.shortcuts[3] == blade
		and pack.shortcuts[2] == twin, "Gleiche Waffen tauschen Plätze nach Instanz")
	check.call(not pack.assign_quick(-1, twin) and not pack.assign_quick(4, Loot.make("dirk"))
		and not pack.assign_quick(10, cap), "Ungültige Tasten und fremde Gegenstände sind geschützt")
	var copy := pack.copy()
	check.call(copy.drop(blade) and not copy.shortcuts.has(3) and pack.shortcuts[3] == blade,
		"Abwurf bereinigt nur die eigene Leiste")
	check.call(Shop.new(Shop.SMITH).sell(pack, cap) and not pack.shortcuts.has(7),
		"Verkauf räumt den zugehörigen Platz")
	pack.assign_quick(0, twin)
	trip.skills.mana = 17
	trip.depart()
	data = Checkpoint.encode(trip)
	var loaded := Checkpoint.decode(JSON.parse_string(JSON.stringify(data)))
	check.call(loaded and loaded.skills.copy().mana == 17 and loaded.inventory.shortcuts.size() == 3
		and loaded.inventory.shortcuts[3] == loaded.inventory.equipped[Loot.WEAPON]
		and loaded.inventory.bag.has(loaded.inventory.shortcuts[0]) and Checkpoint.encode(loaded) == data,
		"Mana und genaue Zuordnung überstehen Abstieg und Laden mit leerem Platz")
	var ground := data.level.floors[0].ground as Array
	ground[0].quick = 4
	check.call(not Checkpoint.decode(data), "Ein Bodenfund darf keine Taste belegen")


func _item_views(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var panel := preload("res://art/inventory_panel.gd").new()
	tree.root.add_child(panel)
	var pack := Inventory.new()
	for id: String in [""] + Loot.TEMPLATES.keys():
		var item := Loot.make(id)
		if item:
			pack.pickup(item)
		panel.open(pack, item)
		if item:
			check.call(not panel._show_model, "Die Auswahl beginnt mit dem Detailbild von " + id)
			panel.get_node("SwitchView").pressed.emit()
		await tree.process_frame
		await tree.process_frame
		var weapon := not item or item.slot == Loot.WEAPON
		var path := ("Weapon_" if weapon else "Item_") + id
		var view := panel.get_node_or_null(NodePath(path)) as SubViewport
		check.call(view and view.own_world_3d and view.transparent_bg and view.size.y >= (1024 if weapon else 256)
			and view.render_target_update_mode != SubViewport.UPDATE_ALWAYS,
			"Einmalige hochauflösende 3D-Aufnahme für " + id)
		if view:
			var model := view.get_child(0) as MeshInstance3D
			var camera := view.get_camera_3d()
			var frame := Rect2(Vector2.ZERO, Vector2(view.size))
			var fits := model and camera and model.mesh.get_faces().size() > 0
			if fits:
				var vertices := model.mesh.get_faces()
				if id == "firewhip":
					var index := model.find_blend_shape_by_name("Serpent")
					vertices = model.mesh.surface_get_blend_shape_arrays(0)[index][Mesh.ARRAY_VERTEX]
					fits = is_equal_approx(model.get_blend_shape_value(index), 1.0)
				for vertex in vertices:
					if not frame.has_point(camera.unproject_position(model.global_transform * vertex)):
						fits = false
						break
			check.call(fits, "Das Modell bleibt vollständig im Bild für " + id)
		if item:
			panel.get_node("SwitchView").pressed.emit()
			panel.get_node("SwitchView").pressed.emit()
			check.call(panel._picture == view and panel._show_model, "Detailansicht teilt die Aufnahme")
			pack.drop(item)
	panel.free()


func _play(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene := preload("res://game/duel.tscn").instantiate()
	var path := "user://test-bar-%d.json" % Time.get_ticks_usec()
	scene.store.path = path
	scene.sound.levels.path = path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene._new_game()
	var pack: Inventory = scene.journey.inventory
	var hud: Control = scene.get_node("HUD")
	var heal := hud.get_node_or_null("Quick5") as Button
	check.call(heal and heal.is_visible_in_tree() and pack.bag.size() == 2 and pack.gold == 30,
		"Im Dorf stehen zwei Heiltränke und 30 Gold zur Verfügung")
	if heal:
		await _dialogs(scene, heal, check)
		scene.shop.open(pack, Shop.SMITH)
		_click(scene.shop.get_node("Magnify"))
		check.call(scene.shop._detail.visible and scene.shop._detail.has_focus(), "Großansicht beim Händler")
		_key(tree.root, KEY_ESCAPE)
		check.call(scene.shop.visible and scene.shop.get_node("Magnify").has_focus() and pack.gold == 30,
			"Esc kehrt ohne Einkauf zur Lupe zurück")
		check.call("14 Gold" in scene.shop.get_node("Trade").text, "Der Dolch kostet 14 Gold")
		_click(scene.shop.get_node("Trade"))
		scene.shop.close()
		_key(tree.root, KEY_2)
		check.call(pack.gold == 16 and scene.hero.weapon_id == "dirk" and scene.game.hero.damage == 18,
			"Der gekaufte Dolch ist sofort über Taste 2 verfügbar")
		_click(hud.get_node("Quick1"))
		check.call(scene.hero.weapon_id == "" and scene.game.route.is_empty(), "Klick wechselt zur Grundwaffe")
		_key(tree.root, KEY_I)
		_click(scene.panel.get_node("Clear"))
		_click(hud.get_node("Quick1"))
		check.call(pack.empty_key(1) and pack.selected < 0 and not hud.get_node("Quick1").selected
			and scene.store.read().inventory.empty_key(1), "Leeren entfernt die Auswahl dauerhaft")
		_click(scene.panel.get_node("Base"))
		_key(tree.root, KEY_1)
		check.call(pack.action_at(1) == Inventory.BASE, "Grundwaffe lässt sich wieder belegen")
		_click(scene.panel.get_node("Cell20"))
		_click(scene.panel.get_node("Magnify"))
		_key(tree.root, KEY_6)
		check.call(scene.panel._detail.visible and pack.action_at(6) == "mana",
			"Großansicht schützt die Belegung vor Zifferntasten")
		_click(hud.get_node("Quick3"))
		check.call(not scene.panel._detail.visible and pack.shortcuts.has(2) and not pack.shortcuts.has(3),
			"Klick im Bereich der Leiste schließt nur das Bild")
		_click(hud.get_node("Quick3"))
		check.call(pack.shortcuts.has(3) and not pack.shortcuts.has(2) and scene.hero.weapon_id == "",
			"Klick auf die Leiste im Inventar belegt die Taste ohne Anlegen")
		_key(tree.root, KEY_4)
		check.call(scene.panel.visible and heal.focus_mode == Control.FOCUS_NONE
			and scene.store.read().inventory.shortcuts[4].id == "dirk",
			"Inventar belegt die Taste dauerhaft und behält den Fokus")
		_key(tree.root, KEY_I)
		scene.journey.depart()
		scene._start()
		scene._save()
		scene.descent.attack()
		_click(hud.get_node("Quick4"))
		check.call(scene.hero.weapon_id == "dirk" and not scene._paused(), "Waffenwechsel im Kampf per Maus")
		_key(tree.root, KEY_5)
		check.call(pack.bag.size() == 2, "Bei vollem Leben bleiben die Tränke erhalten")
		scene.game.hero.hp = 51
		_key(tree.root, KEY_ESCAPE)
		_key(tree.root, KEY_5)
		_key(tree.root, KEY_1)
		check.call(scene.game.hero.hp == 51 and scene.hero.weapon_id == "dirk", "Pause blockiert Schnellzugriffe")
		_key(tree.root, KEY_ESCAPE)
		_key(tree.root, KEY_5)
		_key(tree.root, KEY_5, true)
		check.call(scene.game.hero.hp == 75 and pack.bag.size() == 1, "Gedrückthalten verbraucht nur einen Trank")
		_click(heal)
		_key(tree.root, KEY_5)
		check.call(scene.game.hero.hp == 99 and pack.bag.is_empty() and "0" in heal.accessibility_name,
			"Der letzte Trank heilt einmal und der Zähler fällt auf null")
		scene._restart()
		check.call(scene.journey.inventory.bag.size() == 3 and scene.hero.weapon_id == ""
			and heal.focus_mode == Control.FOCUS_ALL and not heal.disabled,
			"Ein Neustart erhält die Tränke und Ausrüstung von vor dem Kampf")
	scene.sound.stop()
	scene.free()
	await tree.process_frame
	for suffix in ["", ".bak"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)


func _dialogs(scene: Node, heal: Button, check: Callable) -> void:
	var window_size := scene.get_window().size
	scene.get_window().size = Vector2i(1280, 800)
	await scene.get_tree().process_frame
	scene.menu.talk(false, false, true)
	var top := heal.get_global_rect().position.y
	check.call(scene.menu._story_box().end.y < top and heal.disabled,
		"Odos Gespräch lässt die gesperrte Leiste frei")
	scene.menu.close()
	var gear: Button = heal.get_parent().get_node("Quick2")
	var spell: Button = heal.get_parent().get_node("Quick7")
	for window in [scene.callings, scene.panel, scene.skills]:
		match window:
			scene.callings: scene._toggle_callings()
			scene.panel: scene._toggle_bag()
			scene.skills: scene._toggle_skills()
		top = heal.get_global_rect().position.y
		check.call(window._origin().y + window.FRAME.y < top and heal.is_visible_in_tree()
			and heal.disabled == (window != scene.panel), "Freie Sicht auf die Leiste unter " + str(window.get_script().resource_path))
		check.call((gear.modulate == Color.WHITE) == (window == scene.panel)
			and gear.modulate == spell.modulate, "Nur beim Belegen im Inventar bleibt die Leiste hell")
		window.close()
		check.call(gear.modulate == Color.WHITE and spell.modulate == Color.WHITE,
			"Nach dem Schließen ist die Leiste wieder hell")
	scene.get_window().size = window_size
	await scene.get_tree().process_frame


func _click(button: Button) -> void:
	var event := InputEventMouseButton.new()
	var window := button.get_window()
	event.position = window.get_final_transform() * button.get_global_rect().get_center()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	window.push_input(event)
	event.pressed = false
	window.push_input(event)


func _key(root: Window, key: Key, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	event.echo = echo
	root.push_input(event)
	event.pressed = false
	root.push_input(event)


func _grip_switch(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene := preload("res://game/duel.tscn").instantiate()
	var path := "user://test-grips-%d.json" % Time.get_ticks_usec()
	scene.store.path = path
	scene.sound.levels.path = path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene.sound.muted = true
	scene._new_game()
	scene.journey.returned = true
	var pack: Inventory = scene.journey.inventory
	for i in 3:
		pack.pickup(Loot.make("cleaver"))
	var smith := Shop.new(Shop.SMITH, true)
	smith.adjust(pack, pack.shortcuts[2], "long")
	smith.adjust(pack, pack.shortcuts[3], "short")
	_key(tree.root, KEY_I)
	for item in pack.bag:
		if item.id == "cleaver":
			scene.panel._select(item)
			_click(scene.panel.get_node("SwitchView"))
	check.call(scene.panel.has_node("Weapon_cleaver_long") and scene.panel.has_node("Weapon_cleaver_short")
		and scene.panel.has_node("Weapon_cleaver"), "Drei verschiedene Aufnahmen für drei gleichartige Spalter")
	_key(tree.root, KEY_I)
	scene.journey.depart()
	scene._start()
	_key(tree.root, KEY_2)
	var hero: Fighter = scene.game.hero
	check.call(scene.hero.weapon_grip == "long" and is_equal_approx(hero.reach, 1.70)
		and hero.begin_attack(), "Taste 2 legt den langen Spalter an")
	hero.advance_attack(0.25, scene.game.warden, false)
	_key(tree.root, KEY_3)
	hero.advance_attack(0.55, scene.game.warden, false)
	check.call(scene.hero.weapon_grip == "short" and is_equal_approx(hero.recovery, 0.4675)
		and hero.phase == Fighter.Phase.RECOVERY, "Der schnelle Spalter kürzt keine laufende Erholung")
	_key(tree.root, KEY_7)
	hero.advance_attack(0.0825, scene.game.warden, false)
	check.call(scene.hero.weapon_grip == "base" and is_equal_approx(hero.reach, 1.45)
		and hero.phase == Fighter.Phase.IDLE, "Mit Taste 7 endet die Erholung weiterhin nach 0,6325 Sekunden")
	_key(tree.root, KEY_1)
	check.call(scene.hero.weapon_id == "" and is_equal_approx(hero.reach, Fighter.HERO.reach),
		"Die Grundwaffe behält ihre eigene Reichweite")
	scene.sound.stop()
	scene.free()
	await tree.process_frame
	for suffix in ["", ".bak"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)

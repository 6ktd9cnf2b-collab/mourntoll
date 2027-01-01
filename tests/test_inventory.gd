extends RefCounted

const Fighter := preload("res://game/fighter.gd")
const Inventory := preload("res://game/inventory.gd")
const InventoryPanel := preload("res://art/inventory_panel.gd")
const Loot := preload("res://game/loot.gd")


func run(check: Callable) -> void:
	_test_grid(check)
	_test_full_bag(check)
	_passing(check)
	_test_stats(check)
	_test_weapons(check)
	_test_ground_shapes(check)
	_test_panel(check)
	_test_double_click(check)
	_test_visible_swap(check)


func _test_weapons(check: Callable) -> void:
	var pack := Inventory.new()
	var hero := Fighter.new(Fighter.HERO)
	var profiles := {}
	for id: String in Loot.TEMPLATES:
		var item := Loot.make(id)
		if item.slot != Loot.WEAPON:
			continue
		pack.pickup(item)
		var preview := pack.preview(item)
		pack.equip(item)
		pack.apply_to(hero)
		check.call(hero.damage == preview.damage() and hero.reach == preview.reach()
			and is_equal_approx(hero.windup + hero.recovery, preview.attack_time()),
			"Vorschau und ausgerüstete Waffe stimmen überein für " + id)
		profiles[id] = [hero.damage, hero.reach, preview.attack_time()]
		pack.unequip(item)
		pack.apply_to(hero)
		check.call(hero.reach == Fighter.HERO.reach and hero.windup == Fighter.HERO.windup
			and hero.recovery == Fighter.HERO.recovery, "Grundwerte nach Ablegen von " + id)
		pack.drop(item)
	check.call(profiles.size() == 35 and profiles.dirk[2] < profiles.pike[2]
		and profiles.pike[2] < profiles.maul[2] and profiles.pike[1] > profiles.maul[1]
		and profiles.maul[1] > profiles.dirk[1] and profiles.maul[0] > profiles.pike[0]
		and profiles.pike[0] > profiles.dirk[0], "Dolch, Pike und Hammer haben verschiedene Stärken")


func _test_grid(check: Callable) -> void:
	var pack := Inventory.new()
	var blade := Loot.make("bronze")
	var mail := Loot.make("mail")
	check.call(pack.pickup(blade) and pack.pickup(mail), "Zwei Funde passen ins Raster")
	check.call(not pack.pickup(blade), "Ein Fund wird nur einmal aufgenommen")
	check.call(not pack.move_item(mail, Vector2i.ZERO) and not pack.move_item(mail, Vector2i(5, 3)),
		"Überlappung und Überstand blockieren den Zug")
	check.call(pack.move_item(mail, Vector2i(4, 1)) and pack.bag[mail] == Vector2i(4, 1),
		"Rüstung lässt sich an eine freie Stelle verschieben")
	check.call(not pack.equip(mail, Loot.WEAPON) and pack.bag.size() == 2, "Falscher Platz bleibt leer")
	var copy := pack.copy()
	check.call(pack.drop(blade) and not pack.drop(blade) and copy.bag.size() == 2,
		"Einmaliges Fallenlassen verändert den vorigen Abstieg nicht")


func _test_full_bag(check: Callable) -> void:
	var pack := Inventory.new()
	var sword := Loot.make("greatsword")
	pack.pickup(sword)
	pack.equip(sword)
	var blade := Loot.make("bronze")
	pack.pickup(blade)
	for i in 11:
		pack.pickup(Loot.make("bronze"))
	check.call(not pack.pickup(Loot.make("bronze")) and pack.bag.size() == 12,
		"Ein volles Raster nimmt nichts mehr auf")
	check.call(not pack.unequip(sword), "Volles Raster hält die Waffe am Körper")
	check.call(pack.preview(blade) == null, "Die Vorschau warnt schon vor einem unmöglichen Tausch")
	check.call(not pack.equip(blade) and pack.equipped[Loot.WEAPON] == sword
		and pack.bag.has(blade) and pack.bag.size() == 12, "Gescheiterter Tausch bleibt verlustfrei")
	pack.drop(sword)
	pack.equip(blade)
	var other := Loot.make("bronze", "sharp", 3)
	pack.pickup(other)
	var preview := pack.preview(other)
	check.call(preview.damage() == pack.damage() + 3 and preview.free_cells() == 0
		and pack.equipped[Loot.WEAPON] == blade, "Die Vorschau zeigt den Unterschied ohne Tausch")
	check.call(pack.equip(other) and pack.bag.has(blade) and pack.bag.size() == 12,
		"Beim Tausch darf die alte Waffe den frei werdenden Platz nutzen")


func _test_stats(check: Callable) -> void:
	var pack := Inventory.new()
	var hero := Fighter.new(Fighter.HERO)
	hero.hp = 63
	for item in [Loot.make("bronze"), Loot.make("mail")]:
		pack.pickup(item)
		for i in 3:
			pack.equip(item)
			pack.apply_to(hero)
			pack.apply_to(hero)
			check.call(hero.damage == Fighter.HERO.damage + item.damage and hero.hp == 63
				and hero.max_hp == Fighter.HERO.max_hp + item.life, "Bonus wirkt einmal ohne Heilung")
			pack.unequip(item)
			pack.apply_to(hero)
			check.call(hero.damage == Fighter.HERO.damage and hero.max_hp == Fighter.HERO.max_hp
				and hero.hp == 63 and pack.bag.has(item), "Ablegen stellt Grundwerte wieder her")


func _test_panel(check: Callable) -> void:
	var pack := Inventory.new()
	var blade := Loot.make("bronze")
	pack.pickup(blade)
	var panel := InventoryPanel.new()
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(panel)
	panel.open(pack, blade)
	_click(panel.get_node("Close"))
	check.call(not panel.visible and pack.bag.has(blade), "Abbruch der Vorschau verändert nichts")
	panel.open(pack, blade)
	_click(panel.get_node("Cell31"))
	check.call(pack.bag[blade] == Vector2i(3, 1), "Ein freies Feld wird zur neuen linken oberen Ecke")
	_click(panel.get_node("Equip"))
	check.call(pack.equipped.get(Loot.WEAPON) == blade, "Ein Klick legt den Fund an")
	var ground := []
	panel.dropped.connect(func(item): ground.append(item))
	_click(panel.get_node("Drop"))
	check.call(ground == [blade] and pack.equipped.is_empty() and pack.bag.is_empty(),
		"Abgelegter Gegenstand erscheint einmal am Boden")
	panel.free()


func _test_double_click(check: Callable) -> void:
	var pack := Inventory.new()
	var hero := Fighter.new(Fighter.HERO)
	hero.hp = 5
	var sword := Loot.make("greatsword")
	var mail := Loot.make("mail")
	var tonic := Loot.make("tonic")
	for item in [sword, mail, tonic]:
		pack.pickup(item)
	var panel := InventoryPanel.new()
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(panel)
	var changes := []
	panel.changed.connect(func(): changes.append(true))
	panel.open(pack, null, hero)
	_click(panel.get_node("Cell02"))
	check.call(panel._selected == sword and changes.is_empty(), "Einzelklick zeigt nur die Vorschau")
	_click(panel.get_node("Cell02"), true)
	check.call(pack.equipped.get(Loot.WEAPON) == sword and changes.size() == 1,
		"Doppelklick auf das unterste Feld legt die Waffe genau einmal an")
	panel.open(pack, mail, hero)
	_click(panel.get_node("Cell21"))
	_click(panel.get_node("Cell21"), true)
	check.call(pack.equipped.get(Loot.ARMOR) == mail and changes.size() == 2,
		"Auch eine schon zur Vorschau geöffnete Rüstung lässt sich doppelklicken")
	_click(panel.get_node("Cell30"))
	_click(panel.get_node("Cell30"), true)
	check.call(pack.bag.has(tonic) and hero.hp == 5 and changes.size() == 2,
		"Doppelklick zum Ausrüsten verbraucht keinen Trank")
	panel.free()


func _test_visible_swap(check: Callable) -> void:
	var duel := preload("res://game/duel.tscn").instantiate()
	var tree: SceneTree = Engine.get_main_loop()
	duel.store.path = "user://test-swap-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	duel.sound.levels.path = duel.store.path + ".audio"
	tree.root.add_child(duel)
	duel.sound.muted = true
	duel.journey.depart()
	duel._begin()
	duel.descent.attack()
	var pack: Inventory = duel.journey.inventory
	var panel: InventoryPanel = duel.panel
	var pike := Loot.make("pike")
	pack.pickup(pike)
	panel.open(pack, pike, duel.game.hero)
	_click(panel.get_node("Equip"))
	var lance: int = duel.hero._weapon.get_instance_id()
	check.call(duel.hero.weapon_id == "pike" and duel.hero._weapon.is_visible_in_tree(),
		"Die angelegte Pike ist bereits während der Inventarpause sichtbar")
	# Die Klinge gibt nur zwei der drei für die Pike benötigten Felder frei.
	for i in 12:
		pack.pickup(Loot.make("bronze"))
	_click(panel.get_node("Cell00"))
	var compare: String = panel.get_node("Equip").accessibility_description
	check.call(compare.contains("kürzer") and compare.contains("schneller") and compare.contains("Platz"),
		"Auch bei voller Tasche sind Vor- und Nachteil der kürzeren Klinge benannt")
	_click(panel.get_node("Cell00"), true)
	check.call(panel.get_node("Equip").disabled and pack.equipped[Loot.WEAPON] == pike
		and duel.hero._weapon.get_instance_id() == lance, "Doppelklick respektiert das volle Raster")
	_click(panel.get_node("weapon"))
	check.call(panel.get_node("Equip").disabled and pack.equipped[Loot.WEAPON] == pike
		and duel.hero.weapon_id == "pike" and duel.hero._weapon.get_instance_id() == lance,
		"Ein abgelehnter Tausch am Waffenplatz lässt die Pike in der Hand")
	_click(panel.get_node("Cell02"))
	_click(panel.get_node("Drop"))
	_click(panel.get_node("Cell00"))
	_click(panel.get_node("Equip"))
	check.call(pack.bag.has(pike) and duel.hero.weapon_id == "bronze"
		and duel.hero._weapon.get_instance_id() != lance and duel.hero._weapon.is_visible_in_tree(),
		"Nach Freigabe der unteren Felder wechselt die sichtbare Waffe zur Bronzeklinge")
	_click(panel.get_node("Drop"))
	check.call(pack.equipped.is_empty() and duel.hero.weapon_id == "" and duel.hero._weapon.is_visible_in_tree(),
		"Beim Abwerfen der angelegten Klinge erscheint die Startwaffe")
	duel.sound.stop()
	duel.free()


func _click(button: Button, double_click := false) -> void:
	var window := button.get_window()
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.double_click = double_click
	event.position = window.get_final_transform() * button.get_global_rect().get_center()
	event.pressed = true
	window.push_input(event)
	event.pressed = false
	window.push_input(event)


func _test_ground_shapes(check: Callable) -> void:
	var pouch := preload("res://art/pouch.gd")
	var shapes := {}
	for item in [Loot.make("maul", "verdict"), Loot.make("plate"), Loot.make("tonic"), Loot.make("mana")]:
		var form := pouch.new(item)
		check.call(form.has_node(item.slot) and form.has_node("Crown") == item.rare,
			"Fund mit eigener Silhouette und Krone nur bei seltenen Funden · " + item.title)
		form.free()

	for id in ["", "book_ring"] + Loot.TEMPLATES.keys():
		var item := Loot.make(id) if id else null
		var drop := pouch.new(item)
		var twin := pouch.new(item)
		var model := drop.get_child(0) as MeshInstance3D
		if item and item.slot in [Loot.ARMOR, Loot.CONSUMABLE]:
			check.call(not shapes.has(model.mesh), "Eigenes Bodenmodell für " + id)
			shapes[model.mesh] = true
			if item.slot == Loot.CONSUMABLE:
				var size := model.mesh.get_aabb().size
				check.call((size.x / size.y < 0.5) == (id in ["tonic", "mana"]),
					"Nur kleine Portionen sind schmale Phiolen · " + id)
		check.call(model != null and model.mesh is ArrayMesh
			and model.mesh == twin.get_child(0).mesh
			and absf((model.transform * model.mesh.get_aabb()).position.y) < 0.002,
			"Geteiltes Blender-Modell auf Bodenhöhe für " + id)
		drop.free()
		twin.free()


func _passing(check: Callable) -> void:
	var run := preload("res://game/descent.gd").new(1873)
	run.auto_gear = true
	while run.inventory.free_cells() > 1:
		run.inventory.pickup(Loot.make("tonic"))
	var big := Loot.make("maul")
	var cap := Loot.make("cap")
	var bottle := Loot.make("tonic")
	for item in [big, cap, bottle]:
		run.ground()[item] = run.game.hero_pos + Vector2.RIGHT * 0.6
	var notices := []
	run.bag_full.connect(func(): notices.append(1))
	run.move_to(run.game.hero_pos + Vector2.RIGHT)
	for tick in 30:
		run.advance(1.0 / 60)
	check.call(run.ground().keys() == [big, bottle] and cap in run.inventory.bag
		and run.inventory.equipped.is_empty() and notices.size() == 1,
		"Das letzte Feld passt nur für die Kappe. Ein Hinweis genügt.")

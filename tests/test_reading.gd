extends RefCounted

const Journey = preload("res://game/journey.gd")
const Dungeon = Journey.Dungeon
const Village = preload("res://art/village.gd")


func run(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene := preload("res://game/duel.tscn").instantiate()
	var path := "user://test-reading-%d.json" % Time.get_ticks_usec()
	scene.store.path = path
	scene.sound.levels.path = path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene.sound.muted = true
	scene._begin()
	var read := scene.get_node("HUD/Read") as Button
	check.call(read.visible, "Auf dem Platz kann man freiwillig am Brunnen lesen")
	_village(scene, read, check)
	_items(scene, check)
	await _world_targets(scene, check)
	await _plates(scene, read, check)
	_pages(scene.reader, check)
	scene.sound.stop()
	scene.queue_free()
	await tree.process_frame
	for ending in ["", ".bak", ".audio"]:
		if FileAccess.file_exists(path + ending):
			DirAccess.remove_absolute(path + ending)


func _key(scene: Node, code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	scene._input(event)


func _village(scene, read: Button, check: Callable) -> void:
	var trip: Journey = scene.journey
	read.grab_focus()
	_key(scene, KEY_L)
	check.call(scene.reader.visible and scene._paused() and "Bronzestaub" in scene.reader.accessibility_description,
		"L öffnet die Brunnenansicht mit vorlesbarer Beobachtung")
	_key(scene, KEY_I)
	check.call(not scene.panel.visible and scene.reader.visible, "Unter der Lektüre bleibt der Rucksack zu")
	_key(scene, KEY_ESCAPE)
	check.call(read.has_focus() and not scene._paused(), "Esc gibt den Fokus an den Brunnen zurück")
	scene._target = Village.RESIDENT
	scene._town_step(0.0)
	check.call("Zähl" in scene.menu.accessibility_description, "Odo gibt den Hinweis auf die beiden Lichter")
	scene.menu.close()
	scene._target = Village.WEST_LAMP
	scene._town_step(0.0)
	scene.reader.close()
	scene._target = Village.RESIDENT
	scene._town_step(0.0)
	check.call("Zähl" not in scene.menu.accessibility_description and "Leiter" in scene.menu.accessibility_description,
		"Beim zweiten Gespräch verrät Odo mehr, statt uns erneut zum Zählen zu schicken")
	scene.menu.close()
	trip.completed = true
	trip.returned = true
	trip.freed.assign(Dungeon.Expedition.IDS)
	scene._show_village()
	check.call(read.visible and read.text.begins_with("Lesen") and trip.inscriptions.is_empty(),
		"Die Lesetaste bleibt auch ohne gelesene Platten verfügbar")
	read.pressed.emit()
	check.call("Ketil" in scene.reader.accessibility_description and "Mara" in scene.reader.accessibility_description,
		"Die erste Seite nennt den Gießer und die Vermissten")
	_key(scene, KEY_RIGHT)
	check.call("Klarapfel" in scene.reader.accessibility_description, "Pfeiltasten blättern auf den Apfelzettel")
	_key(scene, KEY_ESCAPE)
	for target: Vector2 in [Village.MILLER, Village.SEXTON, Village.RESIDENT, Village.SMITH, Village.MERCHANT]:
		scene._target = target
		scene._town_step(0.0)
		var shop := target in [Village.SMITH, Village.MERCHANT]
		var parent: Control = scene.shop if shop else scene.menu
		var button := parent.get_node("Conversation" if shop else "Stories") as Button
		button.grab_focus()
		if shop:
			button.pressed.emit()
		else:
			_key(scene, KEY_L)
		check.call(scene.reader.visible and parent.visible, "Geschichte über dem Gespräch · %s" % target)
		_key(scene, KEY_ESCAPE)
		check.call(button.has_focus() and parent.visible and not scene.reader.visible, "Zurück zur Gesprächswahl")
		_key(scene, KEY_ESCAPE)
		check.call(not scene._paused(), "Erst das zweite Esc beendet das Gespräch")
	scene._target = Village.STAIRS
	scene._town_step(0.0)
	check.call(scene.contracts.visible and not scene.reader.visible, "Die Treppe führt direkt zu den Aufträgen")
	scene.contracts.close()


func _items(scene, check: Callable) -> void:
	var trip: Journey = scene.journey
	var unique := Journey.Descent.Loot.make("dirk", "echo")
	trip.inventory.pickup(unique)
	scene.panel.open(trip.inventory, unique)
	var origin := scene.panel.get_node("Origin") as Button
	origin.grab_focus()
	origin.pressed.emit()
	check.call(scene.reader._heading == scene.reader.INSCRIPTION
		and scene.reader._body.get_theme_font("font") == scene.reader.BODY,
		"Die Herkunft setzt nur den Namen des Einzelstücks in Nachtdorn")
	_key(scene, KEY_1)
	check.call(scene.reader.visible and scene.get_node("HUD")._quick[0].disabled,
		"Beim Lesen ist auch die Schnellauswahl gesperrt")
	_key(scene, KEY_ESCAPE)
	check.call(origin.has_focus() and scene.panel.visible, "Vergleich bleibt mit derselben Auswahl geöffnet")
	scene.panel.close()
	trip.skills.learn("fireball", trip.freed)
	scene.skills.open(trip.skills, trip)
	scene.skills.open_book("fireball")
	var notes := scene.skills.book.get_node("Notes") as Button
	notes.grab_focus()
	var keys := trip.inventory.actions.duplicate()
	notes.pressed.emit()
	check.call(scene.reader._heading == scene.reader.BODY, "Die nächste Leseseite verwendet wieder Glockenguss")
	_key(scene, KEY_8)
	check.call("Schornstein" in scene.reader.accessibility_description and keys == trip.inventory.actions,
		"Randnotizen verändern auch beim Belegen keine Zauberplätze")
	_key(scene, KEY_ESCAPE)
	check.call(notes.has_focus() and scene.skills.book.visible, "Zurück zur Zauberauswahl")
	scene.skills.close()
	scene.skills.close()


func _plates(scene, read: Button, check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	scene.journey = Journey.new(1873)
	scene.journey.completed = true
	scene.journey.returned = true
	scene.journey.depart(Dungeon.LARGE_ROOMS)
	var run: Journey.Descent = scene.descent
	for depth in 2:
		run.floors[depth].visited.assign([Dungeon.ENTRY, Dungeon.HUB, Dungeon.EXIT])
	run.depth = 2
	run.restore(Dungeon.HUB, [Dungeon.ENTRY, Dungeon.HUB], false, 100)
	scene._begin()
	var key := InputEventKey.new()
	key.keycode = KEY_E
	key.pressed = true
	scene._unhandled_input(key)
	for i in 12:
		if scene.reader.visible:
			break
		scene._physics_process(0.4)
	check.call(scene.reader.visible and "Arnt" in scene.reader.accessibility_description
		and "Schuh" in scene.reader.accessibility_description, "E zeigt Jons Spur auch nach dem Sieg zuerst")
	var saved: Journey = scene.store.read()
	check.call(saved and saved.completed and saved.inscriptions == ["chain"], "Eine späte Spur bleibt gespeichert")
	_key(scene, KEY_ESCAPE)
	await tree.process_frame
	await tree.process_frame
	var hud := scene.get_node("HUD") as Control
	check.call(not scene._paused() and hud.target_at(hud._screen(run.inscription_point(), 0.34)) == "chain",
		"Nach der Rückkehr zur Platte bleibt sie anklickbar")
	scene.journey = Journey.new(1873)
	scene.journey.depart(9)
	scene._begin()
	check.call(scene.descent.inscription().is_empty() and not read.visible,
		"Keine Platten und keine Leseansicht im alten Eingangskampf")


func _pages(reader, check: Callable) -> void:
	const Lore = preload("res://art/lore.gd")
	const ItemLore = preload("res://art/item_lore.gd")
	var trip := Journey.new(1874)
	var books := [Lore.bridge(false), Lore.well(trip)]
	trip.freed.assign(Dungeon.Expedition.IDS)
	trip.keepsakes.assign([Dungeon.TombStory.NICHE, Dungeon.TombStory.RILL])
	trip.inscriptions.assign(Journey.Descent.INSCRIPTIONS)
	for done in [false, true]:
		trip.completed = done
		for who in ["Odo", "Jara", "Ivo", "Raban", "Enna"]:
			books.append(Lore.resident(who, trip))
	books.append(Lore.well(trip))
	for floor in Lore.TRACES:
		books.append_array(floor.values())
	for id: String in Journey.Descent.INSCRIPTIONS:
		books.append(Lore.inscription(id))
	for id: String in Journey.Descent.Loot.TEMPLATES:
		books.append(ItemLore.origin(Journey.Descent.Loot.make(id)))
	for item in [Journey.Descent.Loot.make("hatchet", "bloodcast"), Journey.Descent.Loot.make("dirk", "echo"),
			Journey.Descent.Loot.make("shroud", "lined", 6), Journey.Descent.Loot.make("fork", "sharp", 4)]:
		books.append(ItemLore.origin(item))
	var spells: Array[String] = []
	spells.assign(ItemLore.NOTES.keys())
	books.append(ItemLore.notes(spells, ""))
	for pages: Dictionary in books:
		reader.open("Lesen", pages)
		for heading: String in pages:
			var body: Label = reader.get_node("Text")
			var page: Rect2 = reader._paper
			page.position += reader._frame.position
			check.call(Rect2(Vector2.ZERO, reader.size).encloses(reader._frame)
				and page.grow(-20).encloses(body.get_rect()) and body.text == pages[heading],
				"Genug Rand auf der Seite „%s“" % heading)
			check.call(reader.accessibility_description == body.text and reader.is_ancestor_of(
				reader.get_viewport().gui_get_focus_owner()), "Text und Fokus bleiben in der Leseansicht")
			reader.turn(1)
		reader.close()


func _world_targets(scene, check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var hud := scene.get_node("HUD") as Control
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	await tree.process_frame
	await tree.process_frame
	var well := Village.landmark(Village.STAIRS)
	var front := well + Village.Paths.FRONT * Village.PLAQUE.z
	click.position = hud._screen(front, Village.PLAQUE.y)
	var plaque: Variant = hud.target_at(click.position)
	check.call(plaque is String and plaque == "tablet"
		and not hud._targets.arena.grow(20).has_point(click.position),
		"Die Namenstafel am Brunnen bleibt ein eigenes sichtbares Ziel")
	if plaque is String and plaque == "tablet":
		scene._unhandled_input(click)
		check.call(scene.reader.visible and not scene.contracts.visible, "Klick auf die Namen öffnet nur die Tafel")
		scene.reader.close()
	check.call(hud.target_at(hud._screen(Village.STAIRS)) == Village.STAIRS
		and hud.target_at(hud._targets[Village.STAIRS].get_center()) == Village.STAIRS,
		"Treppenstufen und Treppenmitte bleiben frei")
	for side in [-1, 1]:
		scene.game.hero_pos = Village.MILLER if side < 0 else Village.SEXTON
		scene._update_view(0.0)
		await tree.process_frame
		await tree.process_frame
		click.position = hud._targets.tablet.get_center()
		scene._unhandled_input(click)
		check.call(scene.reader.visible and "Ketil" in scene.reader.accessibility_description,
			"Die Namenstafel öffnet auch in Rufweite von Jara und Ivo den Brunnenbericht")
		scene.reader.close()
		var stairs: Rect2 = hud._targets[Village.STAIRS]
		check.call(not stairs.intersects(Rect2(hud.size.x - 406, 0, 388, 118))
			and not stairs.intersects(hud.get_node("Read").get_rect()),
			"Vor Mühle und Gräbern bleiben die Folgen und die Lesetaste frei · %d" % side)
	scene.game.hero_pos = Village.START
	scene._update_view(0.0)
	await tree.process_frame
	await tree.process_frame
	click.position = hud._screen(Village.landmark(Village.WEST_LAMP), 1.18)
	check.call(hud.target_at(click.position) == Village.WEST_LAMP,
		"Schon vom Dorfplatz aus lässt sich das sichtbare Glas anklicken")
	scene.game.hero_pos = Village.MILLER
	scene._update_view(0.0)
	await tree.process_frame
	await tree.process_frame
	click.position = hud._screen(Village.landmark(Village.WEST_LAMP), 1.18)
	check.call(hud.target_at(click.position) == Village.WEST_LAMP and hud._targets.has(Village.WEST_LAMP)
		and hud.target_at(hud._targets[Village.WEST_LAMP].get_center()) == Village.WEST_LAMP,
		"Glas und Pfosten führen zum selben Ort")
	scene._unhandled_input(click)
	for i in 25:
		if scene.reader.visible:
			break
		scene._physics_process(0.2)
	check.call(scene.reader.visible and "zwei Lichter" in scene.reader.accessibility_description
		and scene.game.hero_pos.distance_to(Village.WEST_LAMP) < 0.1, "Beobachtung direkt an der Westlaterne")
	scene.reader.close()

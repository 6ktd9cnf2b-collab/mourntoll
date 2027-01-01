extends RefCounted

const Duel = preload("res://game/duel.gd")
const Magic = Duel.Magic
const Dungeon = Duel.Dungeon


func run(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene: Duel = preload("res://game/duel.tscn").instantiate()
	scene.sound.levels.path = "user://lichtprobe-%d.audio" % Time.get_ticks_usec()
	scene.store.path = scene.sound.levels.path + ".json"
	tree.root.add_child(scene)
	scene.sound.muted = true
	scene.set_physics_process(false)
	var sky: Environment = scene.get_node("Environment").environment
	var moon: DirectionalLight3D = scene.get_node("Moon")
	var daylight := Vector2(sky.ambient_light_energy, moon.light_energy)
	scene.journey.depart()
	scene._begin()
	check.call(sky.ambient_light_energy < daylight.x * 0.3 and moon.light_energy < daylight.y * 0.3,
		"In der Krypta lassen die Feuerstellen dunkle Zwischenräume")
	var lamp := scene.get_node("Crypt/Lantern") as SpotLight3D
	check.call(lamp.light_color.b > lamp.light_color.r, "Kühles Pilgerlicht hebt sich vom Feuer ab")
	var night := moon.light_energy
	scene._overview = 1.0
	scene._resize()
	check.call(moon.light_energy > night, "Die Hallenübersicht zeigt entfernte Wege")
	scene._overview = 0.0
	scene._resize()
	check.call(is_equal_approx(moon.light_energy, night), "Nahansicht stellt die Dunkelheit wieder her")
	await _instruments(scene, check)
	_spells(scene, check)
	_chamber(scene, check)
	scene.journey = Duel.Journey.new(1873)
	scene._begin()
	check.call(Vector2(sky.ambient_light_energy, moon.light_energy).is_equal_approx(daylight),
		"Die Heimkehr stellt das Licht im Dorf wieder her")
	scene.sound.stop()
	scene.free()
	_mantle(check)
	await tree.process_frame


func _instruments(scene: Duel, check: Callable) -> void:
	var hud := scene.get_node("HUD")
	scene.game.hero.hp = 41
	scene.journey.skills.mana = 25
	scene._update_view(0.0)
	await scene.get_tree().process_frame
	await scene.get_tree().process_frame
	var life := hud.get_node_or_null("Life") as ColorRect
	var mana := hud.get_node_or_null("Mana") as ColorRect
	check.call(life != null and mana != null, "Die beiden Glaskugeln flankieren die Bedienleiste")
	if life and mana:
		for orb in [life, mana]:
			check.call(orb.mouse_filter == Control.MOUSE_FILTER_IGNORE and not orb.accessibility_name.is_empty(),
				"Glas lässt Klicks durch und benennt die Ressource")
		check.call(is_equal_approx(life.material.get_shader_parameter("level"), 0.41)
			and is_equal_approx(mana.material.get_shader_parameter("level"), 0.25),
			"Leben und Mana haben unabhängige Füllstände")
		check.call(not life.get_rect().intersects(hud.get_node("Bag").get_rect())
			and not mana.get_rect().intersects(hud.get_node("Pause").get_rect()),
			"Keine Taste liegt unter einer Kugel")
	for id in ["Bag", "Skills", "Cast", "Sound", "Pause"]:
		var button := hud.get_node(id) as Button
		check.call(button.position.y >= hud.get_node("Quick1").get_rect().end.y
			and button.size.y >= 44 and not button.accessibility_name.is_empty(),
			"Eigene Aktionszeile unter der Schnellauswahl für " + id)
	var plate := Duel.Loot.make("plate")
	scene.journey.inventory.pickup(plate)
	scene.panel.open(scene.journey.inventory)
	scene.panel._select(plate)
	var view := scene.panel.get_node_or_null("Fitting") as SubViewport
	check.call(view != null, "Die Rüstung lässt sich an der Figur vergleichen")
	if view:
		var model := view.get_child(0) as Duel.Figure
		check.call(model.armor_id == "plate" and scene.hero.armor_id.is_empty(),
			"Die Anprobe lässt die Spielfigur unverändert")
		scene.panel._select(null)
		check.call(model.armor_id.is_empty(), "Die Anprobe kehrt zur angelegten Rüstung zurück")
		var camera := view.get_camera_3d()
		var initial := camera.size
		var pike := Duel.Loot.make("pike")
		var shield := Duel.Loot.make("kite")
		var inventory := scene.journey.inventory
		inventory.pickup(pike)
		inventory.equip(pike)
		inventory.pickup(shield)
		scene.panel._select(shield)
		check.call(camera.size > initial and model.basis.z.z > 0 and model.armor_id == "kite",
			"Mit der langen Pike zeigt die Anprobe den Schild auf dem Rücken")
		inventory.drop(pike)
		scene.panel._select(plate)
		check.call(is_equal_approx(camera.size, initial) and model.basis.z.z < 0,
			"Mit einer kurzen Waffe ist die Vorderseite wieder groß im Fenster")
	scene.panel.close()


func _spells(scene: Duel, check: Callable) -> void:
	var fx := scene.bursts
	var spell := Magic.Effect.new()
	spell.id = "fireball"
	spell.duration = 1.0
	spell.center = scene.game.hero_pos
	spell.axis = Vector2.RIGHT
	scene.descent.magic.active.append(spell)
	scene._update_view(0.0)
	var lights := fx.find_children("*", "SpotLight3D", true, false)
	check.call(lights.size() > 0 and lights.size() <= 3, "Zauber teilen sich höchstens drei Lichtkegel")
	if not lights.is_empty():
		var lamp := lights[0] as SpotLight3D
		var point := lamp.position
		var energy := lamp.light_energy
		check.call(lamp.visible and energy > 0 and lamp.light_color.r > lamp.light_color.b,
			"Feuerball wirft warmes Licht")
		scene.sound.levels.bright = false
		fx.bright = false
		spell.center += Vector2.RIGHT
		scene._update_view(0.0)
		check.call(lamp.position.is_equal_approx(point + Vector3.RIGHT) and lamp.light_energy < energy,
			"Gedämpftes Licht folgt dem Geschoss")
		spell.id = "frost"
		scene._update_view(0.0)
		check.call(lamp.light_color.b > lamp.light_color.r, "Frost wirft kaltes Licht")
		spell.age = 0.4
		for i in Magic.RAYS:
			var path := PackedVector2Array()
			for j in 10:
				path.append(spell.center + Vector2.from_angle(i * TAU / Magic.RAYS) * j * 0.4)
			spell.paths.append(path)
		scene._update_view(0.0)
		var pair := lights.filter(func(light): return light.visible and light != lamp)
		check.call(pair.size() == 2 and pair[0].position.distance_to(pair[1].position) > 6.0,
			"Bei Frost wandert das Licht an gegenüberliegenden Spitzen mit")
		var ball := Magic.Effect.new()
		ball.id = "fireball"
		ball.duration = 1.0
		ball.center = scene.game.hero_pos
		scene.descent.magic.active.append(ball)
		scene._update_view(0.0)
		check.call(lamp.light_color.r > lamp.light_color.b and lights.any(
			func(light): return light.visible and light.light_color.b > light.light_color.r),
			"Ein neuer Feuerball und der auslaufende Frost teilen sich das Licht")
		scene.descent.magic.active.clear()
		scene._update_view(0.0)
		check.call(lights.all(func(light): return not light.visible), "Nach dem Zauber verlischt der Schein")
	scene.sound.levels.bright = true
	fx.bright = true


func _chamber(scene: Duel, check: Callable) -> void:
	scene.journey = Duel.Journey.new(13)
	scene.journey.depart()
	scene.descent.depth = 2
	scene.descent.restore(Dungeon.CHAMBER, [], true, 100)
	scene._start()
	var crypt := scene.get_node("Crypt")
	var light := crypt.get_node_or_null("BellLight") as SpotLight3D
	check.call(light != null, "Licht aus dem Glockenjoch zeichnet den Erzgießer")
	if light:
		var initial := light.light_energy
		crypt._process(0.85)
		check.call(light.light_energy > initial, "Beim Eintreten wird der Erzgießer sichtbar")
		var steady := light.light_energy
		scene.game.warden.take_damage(106)
		crypt._process(0.1)
		check.call(light.light_energy > steady, "Der Schlag beleuchtet die Glockenkammer")
		crypt.bright = false
		crypt._process(0.1)
		check.call(is_equal_approx(light.light_energy, steady), "Gedämpftes Kampflicht bleibt beim Schlag konstant")
		crypt.bright = true
		crypt.silence()
		crypt._process(0.1)
		check.call(is_equal_approx(light.light_energy, steady), "Nach dem Sieg endet der Lichtstoß")


func _mantle(check: Callable) -> void:
	var hero := Duel.Figure.new(false)
	var cloak := hero._wardrobe.cloak
	hero.pose(0.0, false, -1, -1, false)
	var rest := cloak.get_blend_shape_value(0)
	hero.hit(Vector3.RIGHT, &"heavy")
	hero.pose(0.08, false, -1, -1, false)
	check.call(cloak.get_blend_shape_value(0) > rest + 0.1, "Ein schwerer Treffer versetzt den Mantel in Bewegung")
	hero.reset()
	hero.pose(0.0, false, -1, -1, false)
	check.call(is_equal_approx(cloak.get_blend_shape_value(0), rest), "Kein Nachschwingen nach einem Neustart")
	hero.free()

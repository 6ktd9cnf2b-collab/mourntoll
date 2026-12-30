extends RefCounted


func run(check: Callable) -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	check.call(ResourceLoader.exists(path), "Eine Startszene ist vorhanden")
	if not ResourceLoader.exists(path):
		return
	var scene: PackedScene = load(path)
	var duel := scene.instantiate()
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(duel)
	await tree.process_frame
	var camera := tree.root.get_camera_3d()
	check.call(camera != null and camera.projection == Camera3D.PROJECTION_ORTHOGONAL,
		"Die Kamera ist orthografisch")
	check.call(duel.has_node("Hero") and duel.has_node("Warden"), "Beide Figuren sind im Raum")
	duel.set_physics_process(false)
	_click(tree.root, duel.get_node("HUD/Bag").get_global_rect().get_center())
	check.call(duel.panel.visible and not duel.sound.is_processing(),
		"Die Glocke wartet während der Inventarpause")
	_click(tree.root, Vector2(30, 210))
	_click(tree.root, duel.panel.get_node("Close").get_global_rect().get_center())
	check.call(not duel.panel.visible and duel.sound.is_processing() and duel.game.route.is_empty(),
		"Kein Laufbefehl aus dem Inventar, Glocke wieder aktiv")
	for resolution in [Vector2i(1280, 800), Vector2i(720, 1080), Vector2i(960, 540)]:
		tree.root.size = resolution
		await tree.process_frame
		duel._physics_process(1.0 / 60)
		var enemy := camera.unproject_position(duel.warden.position + Vector3.UP)
		check.call(tree.root.get_visible_rect().has_point(enemy), "Hüter im Bild bei %s" % resolution)
		_click(tree.root, camera.unproject_position(Vector3(-3.4, 0, -3.4)))
		duel._physics_process(1.0 / 60)
		check.call(duel.goal.visible and not duel.get_node("Crypt")._obstacles[0].visible,
			"Zielmarke hinter der Säule sichtbar bei %s" % resolution)
		var goal := Vector3(-5, 0, 3)
		_click(tree.root, camera.unproject_position(goal))
		duel._physics_process(1.0 / 60)
		# Auf der Treppe steht die Markierung über dem Boden.
		var flat := Vector3(duel.goal.position.x, 0, duel.goal.position.z)
		check.call(flat.distance_to(goal) < 0.03 and duel.goal.position.y > 0.04,
			"Klick wechselt zum richtigen Bodenziel bei %s" % resolution)
		duel._restart()
	for i in 3:
		_click(tree.root, camera.unproject_position(duel.warden.position + Vector3.UP))
		check.call(duel.game.attacking, "Derselbe Mausklick greift den Gegner an")
		for tick in 500:
			duel._physics_process(1.0 / 60)
			if duel.game.finished():
				break
		check.call(duel.game.hero.hp == 0, "Duell endet mit Niederlage")
		check.call(duel.sound.get_node("hit").playing and not duel.sound.get_node("room").playing,
			"Der letzte Treffer ist hörbar und die Raumkulisse endet")
		var key := InputEventKey.new()
		key.keycode = KEY_R
		key.pressed = true
		tree.root.push_input(key)
		check.call(not duel.sound.get_node("hit").playing, "Keine alten Treffer nach dem Neustart")
		check.call(duel.game.hero.hp == duel.game.hero.max_hp and not duel.game.alert
			and duel.hero._recoil == 0.0 and duel.find_children("Warden*", "", false, false).size() == 1,
			"R startet ohne alte Trefferreaktion oder doppelten Gegner neu")
	duel.sound.stop()
	duel.queue_free()
	# Der Audiothread gibt gestoppte Wiedergaben beim nächsten Mischvorgang frei.
	await tree.create_timer(0.1).timeout


func _click(window: Window, point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = window.get_final_transform() * point
	event.pressed = true
	window.push_input(event)
	event.pressed = false
	window.push_input(event)

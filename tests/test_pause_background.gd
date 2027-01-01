extends RefCounted

const Duel = preload("res://game/duel.gd")


func run(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var previous := tree.root.disable_3d
	var stage := SubViewport.new()
	stage.size = Vector2i(1280, 800)
	stage.msaa_3d = Viewport.MSAA_4X
	stage.own_world_3d = true
	tree.root.add_child(stage)
	var scene: Duel = preload("res://game/duel.tscn").instantiate()
	scene.store.path = "user://test-pause-view-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	stage.add_child(scene)
	scene.sound.muted = true
	await tree.process_frame
	check.call(not stage.disable_3d, "Das Dorf im Titelbild bleibt animiert")
	scene._begin()
	scene._toggle_bag()
	await tree.process_frame
	check.call(not stage.disable_3d, "Im Inventar bleiben Ausrüstungswechsel sichtbar")
	scene.panel.close()
	scene._open_mixer()
	await tree.process_frame
	check.call(not stage.disable_3d, "Das direkt geöffnete Tonmenü löst keine Esc-Pause aus")
	scene.mixer.close()
	scene._open_pause()
	scene.pause_menu.close()
	await tree.process_frame
	check.call(not stage.disable_3d, "Sofortiges Fortsetzen hinterlässt kein Pausenbild")
	scene._open_pause()
	await tree.process_frame
	var backdrop := scene.get_node_or_null("PauseBackground") as TextureRect
	check.call(stage.disable_3d and backdrop and backdrop.visible and backdrop.texture
		and backdrop.mouse_filter == Control.MOUSE_FILTER_IGNORE and tree.root.disable_3d == previous,
		"Esc hält nur den eigenen 3D-Hintergrund an und lässt die Oberfläche bedienbar")
	if backdrop and backdrop.texture:
		await _capture(scene, stage, backdrop, check)
	scene.sound.stop()
	scene.free()
	check.call(not stage.disable_3d and tree.root.disable_3d == previous,
		"Beim Verlassen der pausierten Szene wird die 3D-Ausgabe wieder freigegeben")
	stage.free()
	await tree.process_frame


func _capture(scene: Duel, stage: SubViewport, backdrop: TextureRect, check: Callable) -> void:
	var frame := backdrop.get_child(0) as SubViewport
	var tree := stage.get_tree()
	var rise := scene.village._rise
	check.call(not scene.village.can_process() and not scene.get_node("Crypt").can_process()
		and scene.pause_menu.can_process(), "Esc hält nur die Bewegung der Kulisse an")
	check.call(frame.size == stage.size and frame.msaa_3d == stage.msaa_3d
		and frame.get_camera_3d().projection == scene.camera.projection
		and is_equal_approx(frame.get_camera_3d().fov, scene.camera.fov)
		and frame.find_world_3d() == stage.find_world_3d()
		and frame.get_camera_3d().global_transform.is_equal_approx(scene.camera.get_camera_transform())
		and frame.render_target_update_mode in [SubViewport.UPDATE_ONCE, SubViewport.UPDATE_DISABLED],
		"Ein Einzelbild bewahrt Welt, Kamerablick, Pixelzahl und Kantenglättung")
	scene._open_mixer()
	await tree.process_frame
	scene.mixer.close()
	await tree.process_frame
	check.call(stage.disable_3d and backdrop.texture == frame.get_texture() and scene.village._rise == rise,
		"Der Weg ins Tonmenü und zurück behält dasselbe Pausenbild")
	stage.size = Vector2i(960, 720)
	await tree.process_frame
	check.call(frame.size == stage.size and frame.get_camera_3d().size == scene.camera.size,
		"Nach einer Größenänderung entspricht die Aufnahme dem neuen Bildausschnitt")
	scene.pause_menu.close()
	await tree.process_frame
	check.call(scene.village.can_process() and scene.get_node("Crypt").can_process()
		and not scene.get_node("Crypt").is_processing(), "Der verborgene Raum bleibt nach der Pause inaktiv")
	check.call(not stage.disable_3d and not backdrop.visible and not backdrop.texture,
		"Fortsetzen gibt das Bild frei und zeigt die aktuelle Spielwelt")
	stage.disable_3d = true
	scene._open_pause()
	await tree.process_frame
	scene.pause_menu.close()
	await tree.process_frame
	check.call(stage.disable_3d and not backdrop.visible,
		"Eine zuvor ausgeschaltete 3D-Ansicht bleibt ausgeschaltet")
	stage.disable_3d = false
	scene._open_pause()
	await tree.process_frame

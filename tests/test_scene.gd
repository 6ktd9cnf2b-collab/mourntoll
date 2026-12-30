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
	duel.queue_free()

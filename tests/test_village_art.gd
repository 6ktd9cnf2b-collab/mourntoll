extends RefCounted

const Village = preload("res://art/village.gd")


func run(check: Callable) -> void:
	var village := Village.new()
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(village)
	var yard := village.get_node("November") as MeshInstance3D
	var ground := yard.mesh.material as ShaderMaterial
	var picture: Texture2D = ground.get_shader_parameter("village")
	var span: Vector2 = ground.get_shader_parameter("span")
	check.call(picture.get_width() >= 1500 and absf(picture.get_size().aspect()
		- span.aspect() / Village.CAMERA_OFFSET.normalized().y) < 0.01,
		"Der Kamerawinkel erhält das Seitenverhältnis der Vorlage")
	for marker in ["Mill/StagProw", "Churchyard/OwlProw"]:
		var figure := village.get_node(marker) as MeshInstance3D
		var point := figure.global_transform * figure.get_aabb().get_center()
		var target := Village.FEN if marker.begins_with("Mill") else Village.FROST
		check.call(Vector2(point.x, point.z).is_equal_approx(Village.landmark(target)),
			"Geschnitztes Zeichen am richtigen Pfad " + marker)
	var mist := village.get_node("Mist") as MultiMeshInstance3D
	check.call(mist.multimesh.instance_count >= 3 and mist.multimesh.use_custom_data
		and mist.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		"Gestaffelte Nebelbänke in einem Zeichenaufruf ohne Schatten")
	var wheel := village.get_node("Mill/Waterwheel") as Node3D
	var before := wheel.basis
	await tree.process_frame
	await tree.process_frame
	var time: float = mist.material_override.get_shader_parameter("elapsed")
	check.call(time > 0 and wheel.basis != before, "Mühlrad und Nebel bewegen sich im Dorf")
	before = wheel.basis
	village.hide()
	await tree.process_frame
	await tree.process_frame
	check.call(time == mist.material_override.get_shader_parameter("elapsed") and wheel.basis == before,
		"Nebel und Rad ruhen im Gewölbe")
	village.free()

extends RefCounted

const Village = preload("res://art/village.gd")


func run(check: Callable) -> void:
	var village := Village.new()
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(village)
	var yard := village.get_node("November")
	check.call(yard.has_node("Mud") and not yard is MeshInstance3D, "Erdboden ohne projizierte Kulisse")
	var field := yard.get_node("Mud") as MeshInstance3D
	check.call(field.mesh is ArrayMesh and field.mesh.get_surface_count() == 4
		and field.mesh.get_aabb().size.y > 0.045, "Versenkte Fahrspuren und offene Treppengrube")
	var wheel_size := village.get_node("Mill/Waterwheel/Rotor") as MeshInstance3D
	var diameter := (wheel_size.global_transform * wheel_size.get_aabb()).size.y
	check.call(diameter > 3.0 and diameter < 3.8, "Das Mühlrad überragt die Müllerin")
	for part in ["Church", "Huts", "Stairwell"]:
		var group := yard.get_node_or_null(part)
		var blocks := group.get_node("Blocks") as MultiMeshInstance3D
		check.call(blocks.multimesh.instance_count > 30 and blocks.custom_aabb.size.z > 2.0,
			"Räumliche Bauteile für " + part)
	for part in ["Hearth", "Anvil", "Market"]:
		check.call(yard.get_node_or_null(part) is MeshInstance3D, "Werkstattmodell " + part)
	var market := yard.get_node("Market") as MeshInstance3D
	check.call(market.get_aabb().end.y > 2.25 and Village.November.Ruins.DOOR > 2.0
		and Village.November.Ruins.EAVES > Village.November.Ruins.DOOR,
		"Figuren haben Platz unter Türsturz und Vordach")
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

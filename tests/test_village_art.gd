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
		and field.mesh.get_aabb().size.y > 0.09, "Tiefe Fahrspuren und offene Treppengrube")
	var ruts := 0
	var trough := false
	for i in range(-60, 61):
		var low := Village.November.elevation(i * 0.05, 7.6) < -0.057
		if low and not trough:
			ruts += 1
		trough = low
	check.call(ruts == 2, "Am Dorfeingang hinterlassen die beiden Wagenräder getrennte Spuren")
	var wheel_size := village.get_node("Mill/Waterwheel/Rotor") as MeshInstance3D
	var diameter := (wheel_size.global_transform * wheel_size.get_aabb()).size.y
	check.call(diameter > 3.0 and diameter < 3.8, "Das Mühlrad überragt die Müllerin")
	for part in ["Church", "Huts", "Stairwell"]:
		var group := yard.get_node_or_null(part)
		var blocks := group.get_node("Blocks") as MultiMeshInstance3D
		check.call(blocks.multimesh.instance_count > 30 and blocks.custom_aabb.size.z > 2.0,
			"Räumliche Bauteile für " + part)
	var stair := yard.get_node("Stairwell")
	var arch := stair.get_node_or_null("CryptArch") as MeshInstance3D
	check.call(arch != null and arch.get_aabb().end.y > 2.7 and arch.get_aabb().size.x > 3.0
		and stair.get_node("Blocks").custom_aabb.position.y < -1.35,
		"Monumentaler Torbogen über einer mehr als mannshohen Grube")
	check.call(stair.has_node("Breath") and stair.has_node("Ossuary_07"),
		"Steinmaske und dunkle Schwaden über dem Abstieg")
	for part in ["Hearth", "Anvil", "Market"]:
		check.call(yard.get_node_or_null(part) is MeshInstance3D, "Werkstattmodell " + part)
	var market := yard.get_node("Market") as MeshInstance3D
	check.call(market.get_aabb().end.y < 1.5, "Verkaufstisch mit Waren ohne Stangen und Markise")
	check.call(Village.November.Ruins.DOOR > 2.0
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
	var race := village.get_node_or_null("Mill/Millrace") as MeshInstance3D
	check.call(race != null and village.has_node("Mill/Inlet") and village.has_node("Mill/Culvert"),
		"Mühlgraben mit Zulauf und gemauertem Ablauf")
	for id in ["ShroudedWest", "ShroudedEast"]:
		var person := yard.get_node_or_null("Gallows/" + id) as MeshInstance3D
		check.call(person != null and (person.transform * person.get_aabb()).position.y > 0.6
			and person.get_aabb().size.y > 1.6, "Verhüllte Gestalt über den Bohlen " + id)
	if race:
		var bottom := wheel.position - Vector3.UP * diameter * 0.5
		var surface := race.transform * race.get_aabb()
		check.call(bottom.y < race.position.y and race.position.y < bottom.y + 0.45
			and surface.position.x < bottom.x and surface.end.x > bottom.x
			and surface.position.z < bottom.z and surface.end.z > bottom.z,
			"Die unteren Schaufeln tauchen ins Wasser ein")
		race.hide()
		var stopped := wheel.basis
		await tree.process_frame
		await tree.process_frame
		check.call(wheel.basis == stopped, "Ohne Wasser bleibt das Rad stehen")
		race.show()
	village.show_shaft(true, 10)
	var before := wheel.basis
	await tree.process_frame
	await tree.process_frame
	var time: float = mist.material_override.get_shader_parameter("elapsed")
	check.call(time > 0 and wheel.rotation.z < 0 and wheel.basis != before,
		"Mühlrad dreht unten mit der Strömung nach links und der Nebel zieht")
	var drive := village.get_node("HouseMarks/Drive") as Node3D
	check.call(is_equal_approx(wheel.rotation.z, drive.rotation.z), "Der Abtrieb folgt der Mühlradachse")
	before = wheel.basis
	village.hide()
	await tree.process_frame
	await tree.process_frame
	check.call(time == mist.material_override.get_shader_parameter("elapsed") and wheel.basis == before,
		"Nebel und Rad ruhen im Gewölbe")
	village.free()

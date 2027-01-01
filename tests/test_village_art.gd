extends RefCounted

const Village = preload("res://art/village.gd")


func run(check: Callable) -> void:
	var village := Village.new()
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(village)
	_square(village, check)
	_paving(village, check)
	_river(village, check)
	for area in [village, village.get_node("Mill"), village.get_node("Churchyard")]:
		_lighting(area, check)
	village.free()


func _part(parent: Node3D, key: String, check: Callable) -> MeshInstance3D:
	var part := parent.get_node_or_null(key) as MeshInstance3D
	check.call(part and part.mesh and part.mesh.get_surface_count() == 1
		and part.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR] != null,
		"Ein farbiges Blender-Netz für " + key)
	return part


func _square(village: Village, check: Callable) -> void:
	var roof := _part(village, "WellRoof", check)
	var plate := village.get_node("Memorial/Plaque") as MeshInstance3D
	if roof:
		check.call(roof.transform == village.get_node("BrokenWell").transform
			and roof.get_aabb().position.y > plate.position.y + plate.get_aabb().end.y,
			"Das Brunnendach sitzt über der Namenstafel")
	var smith := _part(village, "SmithSign", check)
	var herbs := _part(village, "HerbSign", check)
	if smith and herbs:
		check.call(smith.mesh != herbs.mesh and smith.position.x < 0 and herbs.position.z < 0,
			"Unterschiedliche Zunftzeichen links bei Raban und rechts bei Enna")
	for item in [smith, herbs, _part(village, "Market", check), _part(village, "SwordRack", check)]:
		if item:
			check.call(_outside_path(item), "Freier Weg vor " + item.name)
	var glass := village.get_node("CottageGlass") as MeshInstance3D
	check.call(glass.get_aabb().size.z > 1.0, "Auch die dem Steg zugewandten Seiten haben Fenster")
	var forge := village.get_node_or_null("ForgeFire") as MultiMeshInstance3D
	check.call(forge and forge.multimesh.instance_count > 1
		and forge.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		"Die Flammen der Esse teilen sich einen Zeichenaufruf und werfen keinen Schatten")


func _outside_path(item: MeshInstance3D) -> bool:
	for vertex: Vector3 in item.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var point := item.global_transform * vertex
		if point.y < 1.8 and Village.walkable(Vector2(point.x, point.z)):
			return false
	return true


func _lighting(area: Node3D, check: Callable) -> void:
	for key in ["Contacts", "Halos"]:
		var group := area.get_node_or_null(key) as MultiMeshInstance3D
		check.call(group and group.multimesh.instance_count > 1
			and group.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
			"Gebündelte Licht- und Schattenflächen für " + area.name + "/" + key)


func _paving(village: Village, check: Callable) -> void:
	var seen: Array[Mesh] = []
	for key in ["BellSeal", "Mill/Paddles", "Churchyard/Rosette"]:
		var part := _part(village, key, check)
		if not part:
			continue
		var bounds := part.transform * part.get_aabb()
		check.call(bounds.end.y < 0.02 and bounds.end.y > 0.0 and part.mesh not in seen,
			"Eigenes Intarsienmotiv unter dem Fußring für " + key)
		seen.append(part.mesh)
		if key == "BellSeal":
			# Die rechte Hälfte des Bügels überdeckt den oberen Glockenrand.
			var layers := _heights(part.mesh.get_faces(), Vector3(0.048, 0.1, -0.722))
			check.call(layers.size() == 2 and layers[1] - layers[0] > 0.001,
				"Öse und Glocke liegen im Überlappungsbereich auf verschiedenen Höhen")
		var paving := part.get_parent().get_node_or_null("Pavement") as MultiMeshInstance3D
		check.call(paving and paving.multimesh.instance_count > 100
			and paving.material_override.get_shader_parameter("grain") == Village.Ashlar.grain(),
			"Das Pflaster nutzt die vorhandene Körnung im ganzen Viertel von " + key)


func _river(village: Village, check: Callable) -> void:
	var cart := _part(village, "Mill/GrainCart", check)
	if cart:
		var bounds := cart.transform * cart.get_aabb()
		check.call(bounds.end.z < -2.6 and bounds.end.x < -18.0,
			"Der Kornwagen steht neben Jara und außerhalb des Wegs")
	var lights := _part(village, "Churchyard/VotiveLights", check)
	if lights:
		check.call(lights.transform == village.get_node("Churchyard/Chapel").transform,
			"Die Flammen sitzen auf den Kerzen am Portal")
	for side in [-1, 1]:
		var bank := village.get_node("Mill" if side < 0 else "Churchyard") as Node3D
		var ferry := bank.get_node("Ferry") as Node3D
		var prow := _part(ferry, "StagProw" if side < 0 else "OwlProw", check)
		if prow:
			var bounds := prow.transform * prow.get_aabb()
			check.call(side * bounds.get_center().x > Village.District.BOAT_LAMP
				and bounds.position.y > 0.0, "Der geschnitzte Bug bleibt am äußeren Ende der Fähre")
			_waterline(bank, ferry, prow, check)
		var ferns := bank.get_node_or_null("Fern") as MultiMeshInstance3D
		check.call(ferns and ferns.multimesh.instance_count > 1, "Farne am Ufer von " + bank.name)
		var bridge := bank.get_node("Bridge") as MeshInstance3D
		var clear := true
		for p: Vector3 in bridge.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if absf(p.z) < 0.82 and p.y > 0.02:
				clear = false
				break
		check.call(clear, "Auf dem Steg bleibt die Spur des Pilgers frei")


func _heights(faces: PackedVector3Array, origin: Vector3) -> Array[float]:
	var heights: Array[float] = []
	for i in range(0, faces.size(), 3):
		var hit = Geometry3D.ray_intersects_triangle(origin, Vector3.DOWN,
			faces[i], faces[i + 1], faces[i + 2])
		if hit != null:
			heights.append(hit.y)
	heights.sort()
	return heights


func _waterline(bank: Node3D, ferry: Node3D, prow: MeshInstance3D, check: Callable) -> void:
	var hull := ferry.get_node("Hull") as MeshInstance3D
	var faces := hull.mesh.get_faces()
	var floor_points: PackedVector3Array = []
	# Senkrecht in die offenen Fächer zwischen Bänken, Riemen und Tau peilen.
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.22, 0.22]:
			var layers := _heights(faces, Vector3(x, 0.32, z))
			if not layers.is_empty():
				floor_points.append(Vector3(x, layers.back(), z))
	var river := bank.get_node("River") as Node3D
	var dry := floor_points.size() == 4
	var start := prow.global_transform
	for tick in 60:
		bank.call("_process", 0.1)
		for point in floor_points:
			if (ferry.transform * point).y <= river.position.y:
				dry = false
	check.call(dry, "Beim Schaukeln bleibt der Innenboden über der Wasserlinie von " + bank.name)
	check.call(prow.global_transform != start and prow.global_transform == hull.global_transform,
		"Die Galionsfigur folgt dem Rumpf von " + bank.name)

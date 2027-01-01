extends RefCounted

const Village = preload("res://art/village.gd")


func run(check: Callable) -> void:
	var village := Village.new()
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(village)
	var meshes := []
	for role: Vector2 in [Village.SMITH, Village.MERCHANT, Village.RESIDENT]:
		var place := Village.landmark(role)
		var person: MeshInstance3D
		for node in village.get_children():
			if node is MeshInstance3D and node.position.is_equal_approx(Vector3(place.x, 0, place.y)):
				person = node
		check.call(person != null, "Die Person steht am Gesprächsort %s" % place)
		if not person:
			continue
		var facing := Vector2(person.basis.z.x, person.basis.z.z).normalized()
		check.call(facing.dot(place.direction_to(role)) > 0.95, "Blick zum Gesprächspartner")
		var shape := person.transform * person.mesh.get_aabb()
		var neck := person.get_node("Neck") as Node3D
		for model: MeshInstance3D in neck.get_children():
			shape = shape.merge(person.transform * neck.transform * model.transform * model.get_aabb())
		check.call(absf(shape.position.y) < 0.015 and shape.end.y > 1.65 and shape.end.y < 2,
			"Die Person steht auf dem Weg und passt durch die Hüttentür")
		check.call(person.mesh not in meshes, "Jede Rolle trägt eine eigene Silhouette")
		meshes.append(person.mesh)
	var hammer := village.get_node_or_null("SMITH/HandHammer") as MeshInstance3D
	var scale := village.get_node_or_null("BirdScale") as MeshInstance3D
	check.call(hammer and hammer.position == preload("res://art/resident.gd").GRIP
		and hammer.get_aabb().has_point(Vector3.ZERO) and hammer.basis.y.y > 0.9,
		"Rabans Hammer sitzt am Griffpunkt und zeigt nach oben")
	check.call(scale and scale.get_aabb().end.y > 1.0 and scale.position.dot(Vector3(1, 0, -1)) < 0,
		"Die Waage steht neben Raban")
	const Models = preload("res://art/models.gd")
	const Fixtures = preload("res://art/fixtures.glb")
	for id in ["Cage", "Glass"]:
		var part := Models.mesh(Fixtures, id)
		check.call(village.get_children().any(func(node):
			return node is MeshInstance3D and node.mesh == part and node.position.is_equal_approx(village._lamp_spot)),
			"Odos Stab trägt die Laterne am Flugziel des Nachtpfaues · " + id)
	_portraits(tree, village, check)
	village.free()


func _portraits(tree: SceneTree, village: Village, check: Callable) -> void:
	var menu := preload("res://art/entry_panel.gd").new()
	var shop := preload("res://art/shop_panel.gd").new()
	var pack := preload("res://game/inventory.gd").new()
	tree.root.add_child(menu)
	tree.root.add_child(shop)
	const Portrait = preload("res://art/portrait.gd")
	var faces: Array[Mesh] = []
	var regions: Array[Rect2] = []
	var roles := {"Elder": "Odo", "Miller": "Jara", "Sexton": "Ivo", "Smith": "Raban", "Merchant": "Enna"}
	for id: String in roles:
		var place: String = {"Miller": "Mill/", "Sexton": "Churchyard/"}.get(id, "")
		var person := village.get_node(NodePath(place + id.to_upper())) as MeshInstance3D
		var face := person.get_node(NodePath("Neck/" + id + "Face")) as MeshInstance3D
		check.call(person.mesh == Portrait.Models.mesh(preload("res://art/residents.glb"), id + "Body")
			and face.mesh not in faces, "Eigenes 3D-Modell mit Gesicht für " + id)
		faces.append(face.mesh)
		var speaker: String = roles[id]
		if speaker == "Odo":
			menu.talk(true, false, true)
			_lines(menu, check)
			check.call(menu._speaker == speaker and Portrait.ODO.get_width() >= 900, "Odo im Laternenlicht")
			menu.close()
			continue
		var region: Rect2 = Portrait.REGIONS[speaker]
		check.call(Rect2(Vector2.ZERO, Portrait.PEOPLE.get_size()).encloses(region)
			and not regions.any(func(other: Rect2): return other.intersects(region)),
			"Eigenes freigestelltes Porträt für " + speaker)
		regions.append(region)
		if id in ["Smith", "Merchant"]:
			shop.open(pack, 0 if id == "Smith" else 1)
			check.call(speaker in shop.NAMES[shop._merchant], "Handel mit " + speaker)
			shop.close()
		else:
			menu.visit(id == "Miller", false, true, "lure", id == "Miller")
			_lines(menu, check)
			check.call(menu._speaker == speaker, "Gespräch mit " + speaker)
			menu.close()
	menu.free()
	shop.free()


func _lines(menu: Control, check: Callable) -> void:
	var height: int = menu._line_height()
	for line in menu._lines:
		var width: float = menu.BODY.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x
		check.call(height >= 27 and width <= 944, "Links vom Rand und rechts vom Porträt lesbar · " + line)

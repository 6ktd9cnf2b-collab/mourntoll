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
			"Die Person steht auf dem Pflaster und passt unter die Markise")
		check.call(person.mesh not in meshes, "Jede Rolle trägt eine eigene Silhouette")
		meshes.append(person.mesh)
	var hammer := village.get_node_or_null("SMITH/HandHammer") as MeshInstance3D
	var anvil := village.get_node_or_null("Anvil") as MeshInstance3D
	check.call(hammer and hammer.position == preload("res://art/resident.gd").GRIP
		and hammer.get_aabb().has_point(Vector3.ZERO) and hammer.basis.y.y > 0.9,
		"Rabans Hammer sitzt am Griffpunkt und zeigt nach oben")
	check.call(anvil and anvil.get_aabb().end.y > 1.0 and village.has_node("Hearth"),
		"Amboss und Esse bleiben neben Raban sichtbar")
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
	var faces: Array[Mesh] = []
	for id in ["Elder", "Miller", "Sexton", "Smith", "Merchant"]:
		var panel: Control = shop if id in ["Smith", "Merchant"] else menu
		var path := NodePath("Portrait" + id)
		check.call(not panel.has_node(path), "Das Porträt entsteht erst beim Ansprechen")
		match id:
			"Elder": menu.talk(true, false, true)
			"Miller", "Sexton": menu.visit(id == "Miller", false)
			"Smith", "Merchant": shop.open(pack, 0 if id == "Smith" else 1)
		var place: String = {"Miller": "Mill/", "Sexton": "Churchyard/"}.get(id, "")
		var person := village.get_node_or_null(NodePath(place + id.to_upper()))
		var view := panel.get_node_or_null(path) as SubViewport
		check.call(person != null and view != null, "Dorfrolle und Porträt für " + id)
		if person and view:
			const Models = preload("res://art/models.gd")
			const RESIDENTS = preload("res://art/residents.glb")
			var body := view.get_node(NodePath(id.to_upper())) as MeshInstance3D
			check.call(person.mesh == body.mesh and person.mesh == Models.mesh(RESIDENTS, id + "Body"),
				"Dorf und Gespräch teilen den Blender-Körper für " + id)
			var face := NodePath("Neck/" + id + "Face")
			var model := person.get_node(face) as MeshInstance3D
			var copy := view.get_node(NodePath(id.to_upper() + "/" + String(face))) as MeshInstance3D
			check.call(model.mesh == copy.mesh and model.mesh not in faces,
				"Eigenes Gesicht in Dorf und Gespräch")
			faces.append(model.mesh)
			check.call(view.own_world_3d and view.render_target_update_mode != SubViewport.UPDATE_ALWAYS
				and not copy.get_parent().can_process(), "Eine Aufnahme genügt")
			if panel == menu:
				for line in menu._lines:
					var width := ThemeDB.fallback_font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
					check.call(width <= 780, "Nach dem Porträt bleibt Platz für " + line)
		if panel == shop:
			shop.close()
		else:
			menu.close()
	menu.talk(true, true, true, true)
	check.call(menu.find_children("Portrait*", "SubViewport", false, false).size() == 3,
		"Odo nutzt auch nach dem Sieg sein vorhandenes Bild")
	menu.free()
	shop.free()
